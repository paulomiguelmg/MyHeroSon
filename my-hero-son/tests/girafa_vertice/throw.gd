extends BossGiraffeState

## A escolha do pilar é travada no início. Ao disparar, a Girafa
## salta em recuo ou troca de lado quando está encurralada.
signal launch(index: int)

enum Phase { BRACE, JUMP, SETTLE }

var _phase: Phase
var _time: float
var _index: int
var _speed: float
var _airborne: bool


func enter(_previous: StringName, _data: Dictionary) -> void:
	_phase = Phase.BRACE
	_time = 0.48
	_airborne = false
	boss.velocity = Vector2.ZERO
	_index = boss.next_support()
	if _index >= 0:
		boss.set_facing(int(signf(boss.supports[_index].x - boss.global_position.x)))
	boss.set_pose(BossGiraffe.POSE_CROUCH)


func physics_update(delta: float) -> void:
	_time -= delta
	boss.apply_gravity(delta)
	match _phase:
		Phase.BRACE:
			if _time > 0.0:
				return
			if _index < 0:
				change_state(IDLE)
				return
			launch.emit(_index)
			var step := -boss.facing * 128.0
			if is_finite(boss.distance_to_wall(-boss.facing, 212.0)):
				# Pare antes do pavio. O corpo não pode bloquear o tiro de desarme.
				var distance := absf(boss.supports[_index].x - boss.global_position.x)
				step = boss.facing * clampf(distance - 106.0, 0.0, 168.0)
			var goal := boss.global_position + Vector2(step, 0)
			_speed = boss.start_leap_to(goal, boss.leap_over_apex_margin)
			boss.set_pose(BossGiraffe.POSE_LEAP)
			_phase = Phase.JUMP
			_time = boss.leap_max_time
		Phase.JUMP:
			boss.velocity.x = _speed
			if not boss.is_on_floor():
				_airborne = true
			elif _airborne or _time <= 0:
				boss.velocity.x = 0
				boss.ground_impact()
				boss.face_target()
				_time = 0.34
				_phase = Phase.SETTLE
		Phase.SETTLE:
			if _time <= 0:
				change_state(IDLE)


func exit() -> void:
	boss.velocity.x = 0
	boss.set_pose(BossGiraffe.POSE_IDLE)
