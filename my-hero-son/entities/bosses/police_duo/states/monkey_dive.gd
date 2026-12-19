extends BossNinjaMonkeyState

## Voadora:
## 1. Aviso: avermelhado com o olho aceso (`dive_warn_time`).
## 2. Solta da viga e despenca em cima do herói (a mira trava ao soltar; a
##    velocidade de lado é calculada para cair onde ele estava). O corpo
##    machuca na queda (`dive_damage`).
## 3. Ao tocar o chão vai para Landed (com a katana, vira para o herói e o
##    pouso é um corte).

enum Phase { WARN, FALL }

var _phase: Phase = Phase.WARN
var _timer: float = 0.0
var _fall_frames: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	boss.velocity = Vector2.ZERO
	_phase = Phase.WARN
	_timer = boss.dive_warn_time
	boss.set_telegraph(true)
	boss.eye_glint()


func physics_update(delta: float) -> void:
	_timer -= delta
	match _phase:
		Phase.WARN:
			boss.velocity = Vector2.ZERO
			boss.face_target()
			if _timer <= 0.0:
				_drop()
		Phase.FALL:
			boss.apply_gravity(delta)
			_fall_frames += 1
			if (_fall_frames > 1 and boss.is_on_floor()) or _timer <= 0.0:
				boss.velocity = Vector2.ZERO
				boss.set_body_attack(0)
				boss.land_impact()
				change_state(LANDED)


func exit() -> void:
	boss.set_eye_lit(false)
	boss.set_telegraph(false)
	boss.set_body_attack(0)


func _drop() -> void:
	_phase = Phase.FALL
	_timer = boss.dive_max_time
	_fall_frames = 0
	boss.set_eye_lit(false)
	boss.set_telegraph(false)
	boss.drop_from_perch()
	var goal: Vector2 = boss.target.global_position if boss.target else boss.global_position
	# tempo de queda até o chão embaixo do herói (ele atravessa os degraus
	# finos), sem velocidade inicial
	var floor_y: float = boss.find_floor_y(goal.x, boss.global_position.y)
	var height: float = maxf(floor_y - boss.global_position.y, 1.0)
	var fall_time: float = sqrt(2.0 * height / boss.gravity)
	var limit: float = boss.dive_max_horizontal_speed
	boss.velocity = Vector2(clampf((goal.x - boss.global_position.x) / fall_time, -limit, limit), 0.0)
	boss.set_facing(int(signf(goal.x - boss.global_position.x)))
	boss.set_body_attack(boss.dive_damage)
