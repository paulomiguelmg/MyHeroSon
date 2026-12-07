extends BossTigerState

## Salto: agacha, pula em arco mirando onde o herói está e cai.
## Furioso, a queda solta duas ondas de choque pelo chão.

var _telegraph_timer: float = 0.0
var _airborne: bool = false
var _jumped: bool = false
var _air_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_telegraph_timer = boss.pounce_telegraph_time
	_airborne = false
	_jumped = false
	_air_timer = boss.pounce_max_time
	boss.set_pose(BossTiger.POSE_CROUCH)
	boss.set_telegraph(true)


func physics_update(delta: float) -> void:
	if not _jumped:
		boss.velocity.x = 0.0
		boss.apply_gravity(delta)
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_jump()
		return
	_air_timer -= delta
	if not boss.is_on_floor():
		_airborne = true
		if _air_timer <= 0.0:
			# segurança: preso no ar (não deve acontecer); cai reto
			boss.velocity.x = 0.0
	elif _airborne or _air_timer <= 0.0:
		boss.velocity.x = 0.0
		boss.land_impact()
		if boss.is_enraged():
			boss.spawn_shockwaves()
		change_state(IDLE)
		return
	boss.apply_gravity(delta)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_pose(BossTiger.POSE_IDLE)


func _jump() -> void:
	_jumped = true
	boss.set_telegraph(false)
	boss.set_pose(BossTiger.POSE_IDLE)
	boss.face_target()
	# Tempo no ar de um salto que sobe e desce até a mesma altura.
	var flight_time: float = 2.0 * boss.pounce_jump_velocity / boss.gravity
	var target_x: float = boss.target.global_position.x if boss.target else boss.global_position.x
	var max_speed: float = boss.pounce_max_horizontal_speed * boss.get_speed_multiplier()
	boss.velocity = Vector2(
		clampf((target_x - boss.global_position.x) / flight_time, -max_speed, max_speed),
		-boss.pounce_jump_velocity
	)
