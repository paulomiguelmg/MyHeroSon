extends BossBatState

## Pousado no chão depois de um rasante: fica parado, ofegante e fácil de
## acertar. No fim pisca vermelho e levanta voo.

const WARN_TIME: float = 0.3
## Gravidade enquanto pousado (para encostar no chão).
const LANDED_FALL_SPEED: float = 300.0

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.landed_time
	boss.velocity = Vector2.ZERO
	boss.play_pose(BossBat.POSE_LANDED)


func physics_update(delta: float) -> void:
	boss.velocity = Vector2(0.0, LANDED_FALL_SPEED)
	_timer -= delta
	boss.set_telegraph(_timer < WARN_TIME)
	if _timer <= 0.0:
		change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	boss.play_pose(BossBat.POSE_HOVER)
