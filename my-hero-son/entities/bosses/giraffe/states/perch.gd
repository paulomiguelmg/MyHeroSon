extends BossGiraffeState

## Poleiro: trota até perto do poleiro mais longe do herói, freia, agacha
## (antecipação), salta para cima dele, assenta o pouso e atira várias vezes
## lá do alto (estado Snipe). Depois desce (estado Descend). Lá em cima, o
## herói só a acerta subindo nos degraus.

enum Phase { APPROACH, CROUCH, LEAP, LAND }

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
			if absf(to_takeoff) < _brake_distance() or _timer <= 0.0 or boss.is_on_wall():
				# freia até parar (a poeira sai dos cascos da frente) e agacha
				_phase = Phase.CROUCH
				_timer = boss.leap_anticipation_time
				boss.spawn_dust(true)
				boss.set_pose(BossGiraffe.POSE_CROUCH)
				return
			boss.set_facing(int(signf(to_takeoff)))
			boss.accelerate_to(signf(to_takeoff) * boss.get_trot_speed(), delta)
		Phase.CROUCH:
			boss.accelerate_to(0.0, delta)
			if _timer <= 0.0 and absf(boss.velocity.x) <= boss.trot_stop_speed:
				boss.set_facing(int(signf(_perch.x - boss.global_position.x)))
				_leap_speed = boss.start_leap_to(_perch)
				_phase = Phase.LEAP
				_timer = boss.leap_max_time
				boss.set_pose(BossGiraffe.POSE_LEAP)
		Phase.LEAP:
			boss.velocity.x = _leap_speed
			if not boss.is_on_floor():
				_left_floor = true
			elif _left_floor or _timer <= 0.0:
				boss.velocity.x = 0.0
				boss.ground_impact()
				boss.face_target()
				_phase = Phase.LAND
				_timer = boss.land_recover_time
		Phase.LAND:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				var shots: int = boss.enraged_perch_shots if boss.is_enraged() else boss.perch_shots
				change_state(SNIPE, {&"shots": shots, &"aim_time": boss.perch_aim_time, &"next": DESCEND})


func exit() -> void:
	boss.set_pose(BossGiraffe.POSE_IDLE)


## Distância (px) que ela anda freando a partir da velocidade atual:
## começa a frear antes do ponto de impulso para parar em cima dele.
func _brake_distance() -> float:
	var speed: float = absf(boss.velocity.x)
	return maxf(speed * speed / (2.0 * boss.trot_brake_deceleration), 6.0)
