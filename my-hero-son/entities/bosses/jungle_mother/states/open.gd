extends BossMotherState

## Cansada depois do ataque: abre o bulbo (quadro do meio), o núcleo fica
## exposto e brilhando por `open_time` (é quando ela leva dano), depois
## fecha (quadro do meio de novo) e volta ao Idle.

enum Step { OPENING, OPEN, CLOSING }

var _step: Step = Step.OPENING
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_step = Step.OPENING
	_timer = boss.half_open_time
	boss.set_pose(BossJungleMother.Pose.ATTACK)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	match _step:
		Step.OPENING:
			_step = Step.OPEN
			_timer = boss.open_time
			boss.set_pose(BossJungleMother.Pose.OPEN)
			boss.set_exposed(true)
		Step.OPEN:
			_step = Step.CLOSING
			_timer = boss.half_open_time
			boss.set_exposed(false)
			boss.set_pose(BossJungleMother.Pose.ATTACK)
		Step.CLOSING:
			change_state(IDLE)


func exit() -> void:
	boss.set_exposed(false)
