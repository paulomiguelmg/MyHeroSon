extends BossGiraffeState

## Poleiro: trota até perto do poleiro mais longe do herói, salta para cima
## dele e atira várias vezes lá do alto (estado Snipe). Depois desce
## (estado Descend). Lá em cima, o herói só a acerta subindo nos degraus.

enum Phase { APPROACH, LEAP }

var _phase: Phase = Phase.APPROACH
var _perch: Vector2 = Vector2.ZERO
var _takeoff_x: float = 0.0
var _leap_speed: float = 0.0
var _left_floor: bool = false
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_perch = boss.get_far_perch()
	# pega impulso do lado de dentro da arena (o poleiro fica na parede)
	var inward: float = signf(boss.get_perch_center_x() - _perch.x)
	_takeoff_x = _perch.x + inward * boss.perch_takeoff_distance
	_phase = Phase.APPROACH
	_left_floor = false
	_timer = boss.trot_max_time
	boss.set_pose(BossGiraffe.POSE_TROT)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.APPROACH:
			var to_takeoff: float = _takeoff_x - boss.global_position.x
			if absf(to_takeoff) < 6.0 or _timer <= 0.0 or boss.is_on_wall():
				boss.set_facing(int(signf(_perch.x - boss.global_position.x)))
				_leap_speed = boss.start_leap_to(_perch)
				_phase = Phase.LEAP
				_timer = boss.leap_max_time
				boss.set_pose(BossGiraffe.POSE_LEAP)
				return
			boss.set_facing(int(signf(to_takeoff)))
			boss.velocity.x = signf(to_takeoff) * boss.trot_speed * boss.get_speed_multiplier()
		Phase.LEAP:
			boss.velocity.x = _leap_speed
			if not boss.is_on_floor():
				_left_floor = true
			elif _left_floor or _timer <= 0.0:
				boss.velocity.x = 0.0
				boss.ground_impact()
				boss.face_target()
				var shots: int = boss.enraged_perch_shots if boss.is_enraged() else boss.perch_shots
				change_state(SNIPE, {&"shots": shots, &"aim_time": boss.perch_aim_time, &"next": DESCEND})


func exit() -> void:
	boss.set_pose(BossGiraffe.POSE_IDLE)

