extends BossGiraffeState

## Trote: corre para longe do herói para voltar a mirar de longe.
## Se estiver encurralada na parede, cruza a arena passando por cima do
## herói (as patas são compridas: dá para ficar embaixo da barriga, mas
## pular no corpo machuca). Para ao chegar na parede.

var _direction: int = 1
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_direction = -_side_of_target()
	if boss.distance_to_wall(_direction, boss.cornered_distance) < boss.cornered_distance:
		_direction = -_direction
	boss.set_facing(_direction)
	boss.set_pose(BossGiraffe.POSE_TROT)
	_timer = boss.trot_max_time


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	boss.velocity.x = _direction * boss.trot_speed * boss.get_speed_multiplier()
	if boss.is_on_wall() or _timer <= 0.0:
		change_state(IDLE)


func exit() -> void:
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_IDLE)


## 1 se o herói está à direita, -1 à esquerda.
func _side_of_target() -> int:
	if boss.target == null:
		return boss.facing
	var side: int = int(signf(boss.target.global_position.x - boss.global_position.x))
	return side if side != 0 else boss.facing
