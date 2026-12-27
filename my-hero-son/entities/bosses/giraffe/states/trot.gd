extends BossGiraffeState

## Trote: corre para longe do herói para voltar a mirar de longe.
## Sai acelerando e, ao chegar na parede ou no fim do tempo, freia com
## poeira nos cascos. A animação anda no ritmo da velocidade (BossGiraffe),
## então os cascos não patinam.
## Se estiver encurralada na parede, agacha (antecipação) e salta por cima
## do herói para o outro lado da arena (fique embaixo e não pule no corpo dela).
## Termina depois de frear (trote) ou de assentar o pouso (salto).

enum Phase { RUN, BRAKE, CROUCH, LEAP, LAND }

var _phase: Phase = Phase.RUN
var _direction: int = 1
var _timer: float = 0.0
var _left_floor: bool = false
var _leap_speed: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_direction = -_side_of_target()
	var cornered: bool = boss.distance_to_wall(_direction, boss.cornered_distance) < boss.cornered_distance
	_left_floor = false
	if cornered:
		_direction = -_direction
		_phase = Phase.CROUCH
		_timer = boss.leap_anticipation_time
		boss.set_pose(BossGiraffe.POSE_CROUCH)
	else:
		boss.set_moving_contact(true)
		_phase = Phase.RUN
		_timer = boss.trot_max_time
		boss.set_pose(BossGiraffe.POSE_TROT)
	boss.set_facing(_direction)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.RUN:
			boss.accelerate_to(_direction * boss.get_trot_speed(), delta)
			if boss.is_on_wall() or _timer <= 0.0 or _needs_clearance():
				_phase = Phase.BRAKE
				boss.spawn_dust(true)
		Phase.BRAKE:
			boss.accelerate_to(0.0, delta)
			if boss.is_on_wall() or absf(boss.velocity.x) <= boss.trot_stop_speed:
				boss.velocity.x = 0.0
				change_state(IDLE)
		Phase.CROUCH:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				var landing: Vector2 = boss.global_position + Vector2(_direction * boss.leap_distance, 0.0)
				_leap_speed = boss.start_leap_to(landing, boss.leap_over_apex_margin)
				boss.set_pose(BossGiraffe.POSE_LEAP)
				_phase = Phase.LEAP
				_timer = boss.leap_max_time
		Phase.LEAP:
			boss.velocity.x = _leap_speed
			if not boss.is_on_floor():
				_left_floor = true
			elif _left_floor or _timer <= 0.0:
				boss.velocity.x = 0.0
				boss.ground_impact()
				_phase = Phase.LAND
				_timer = boss.land_recover_time
		Phase.LAND:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				change_state(IDLE)


func _needs_clearance() -> bool:
	if boss.trot_clearance <= 0.0:
		return false
	var braking := boss.velocity.x ** 2 / (2.0 * boss.trot_brake_deceleration)
	return is_finite(boss.distance_to_wall(_direction, boss.trot_clearance + braking))


func exit() -> void:
	boss.set_moving_contact(false)
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_IDLE)


## 1 se o herói está à direita, -1 à esquerda.
func _side_of_target() -> int:
	if boss.target == null:
		return boss.facing
	var side: int = int(signf(boss.target.global_position.x - boss.global_position.x))
	return side if side != 0 else boss.facing
