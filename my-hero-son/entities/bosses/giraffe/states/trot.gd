extends BossGiraffeState

## Trote: corre para longe do herói para voltar a mirar de longe.
## Se estiver encurralada na parede, salta por cima do herói para o outro
## lado da arena (fique embaixo e não pule no corpo dela).
## Termina ao chegar na parede (trote) ou ao pousar (salto).

var _direction: int = 1
var _timer: float = 0.0
var _leaping: bool = false
var _left_floor: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_direction = -_side_of_target()
	_leaping = boss.distance_to_wall(_direction, boss.cornered_distance) < boss.cornered_distance
	_left_floor = false
	if _leaping:
		_direction = -_direction
		boss.velocity.y = -boss.leap_velocity
	boss.set_facing(_direction)
	boss.set_pose(BossGiraffe.POSE_TROT)
	_timer = boss.trot_max_time


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	if _leaping:
		_leap_update()
		return
	boss.velocity.x = _direction * boss.trot_speed * boss.get_speed_multiplier()
	if boss.is_on_wall() or _timer <= 0.0:
		change_state(IDLE)


func exit() -> void:
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_IDLE)


func _leap_update() -> void:
	# tempo no ar = 2 * velocidade do salto / gravidade
	var air_time: float = 2.0 * boss.leap_velocity / boss.gravity
	boss.velocity.x = _direction * boss.leap_distance / air_time
	if not boss.is_on_floor():
		_left_floor = true
	elif _left_floor or _timer <= 0.0:
		change_state(IDLE)


## 1 se o herói está à direita, -1 à esquerda.
func _side_of_target() -> int:
	if boss.target == null:
		return boss.facing
	var side: int = int(signf(boss.target.global_position.x - boss.global_position.x))
	return side if side != 0 else boss.facing
