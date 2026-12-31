extends BossNinjaMonkeyState

## Trava o ponto de impacto antes de cair. O marcador fica no chão, mesmo
## quando Miguel está na passarela. Dá para saltar ou sair da zona marcada.
const LOCK_TIME := 0.25
var _timer := 0.0
var _fall_frames := 0
var _goal := Vector2.ZERO
var _fall_time := 0.0
var _falling := false
var _mark: Line2D


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity = Vector2.ZERO
	_falling = false
	_timer = boss.dive_warn_time
	boss.set_telegraph(true)
	boss.face_target()
	boss.eye_glint()
	_mark = Line2D.new()
	_mark.width = 3
	_mark.default_color = Color("ffae54")
	_mark.points = PackedVector2Array([Vector2(-26, -10), Vector2(-20, -3),
		Vector2(20, -3), Vector2(26, -10)])
	_mark.z_index = 2
	boss.add_child(_mark)
	_mark.top_level = true
	_aim()


func _aim() -> void:
	var start := boss.global_position + Vector2.DOWN * boss.body_length
	var x := boss.get_target_point().x
	var floor_y := boss.find_floor_y(x, start.y)
	_fall_time = sqrt(2.0 * maxf(floor_y - start.y, 1.0) / boss.gravity)
	_goal = Vector2(move_toward(start.x, x, boss.dive_max_horizontal_speed * _fall_time), floor_y)
	_mark.global_position = _goal
	boss.face_target()


func physics_update(delta: float) -> void:
	_timer -= delta
	if not _falling:
		if _timer > LOCK_TIME:
			_aim()
		else:
			_mark.default_color = Color("ff4740")
		if _timer <= 0.0:
			_drop()
		return
	# Chega à coluna do alvo antes de atravessar a plataforma de baixo.
	# Freia na horizontal em vez de atravessar o ponto marcado.
	var dx := _goal.x - boss.global_position.x
	var time_left := maxf(delta, _fall_time * 0.73 - _fall_frames * delta)
	boss.velocity.x = clampf(dx / time_left, -boss.dive_max_horizontal_speed, boss.dive_max_horizontal_speed)
	boss.apply_gravity(delta)
	_fall_frames += 1
	var progress := minf(_fall_frames * delta / _fall_time, 1.0)
	boss.roll_body(-PI * (1.0 - smoothstep(0.0, 0.94, progress)))
	if (_fall_frames > 1 and boss.is_on_floor()) or _timer <= 0.0:
		boss.velocity = Vector2.ZERO
		boss.set_body_attack(0)
		boss.land_impact()
		change_state(LANDED)


func exit() -> void:
	_mark.queue_free()
	boss.roll_body(0.0)
	boss.set_eye_lit(false)
	boss.set_telegraph(false)
	boss.set_body_attack(0)


func _drop() -> void:
	_falling = true
	_timer = boss.dive_max_time
	_fall_frames = 0
	boss.set_eye_lit(false)
	boss.set_telegraph(false)
	boss.drop_from_perch()
	boss.set_facing(int(signf(_goal.x - boss.global_position.x)))
	boss.roll_body(-PI)
	boss.velocity = Vector2.ZERO
	boss.set_body_attack(boss.dive_damage)
