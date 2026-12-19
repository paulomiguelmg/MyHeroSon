extends BossRhinoState

## Pedras do teto:
## 1. Abaixa e crava a broca no chão (aviso, broca tremendo e faíscas).
## 2. As pedras começam a avisar onde vão cair (sombra e poeira do teto),
##    a primeira em cima do herói. Furioso: mais pedras.
## 3. Segura a broca cravada um tempo e levanta (janela para o herói bater).

enum Phase { TELEGRAPH, HOLD, RECOVER }

## Uma leva de faíscas da broca a cada tantos segundos.
const SPARK_INTERVAL: float = 0.12

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _spark_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.drill_telegraph_time
	_spark_timer = 0.0
	boss.set_telegraph(true)
	boss.play_pose(BossRhino.POSE_CROUCH, BossRhino.POSE_DRILL, boss.drill_telegraph_time * 0.3)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _phase != Phase.RECOVER:
		_spark_timer -= delta
		if _spark_timer <= 0.0 and boss.get_pose() == BossRhino.POSE_DRILL:
			_spark_timer = SPARK_INTERVAL
			boss.drill_sparks()
			boss.shake(1.0, SPARK_INTERVAL)
	if _timer > 0.0:
		return
	match _phase:
		Phase.TELEGRAPH:
			_phase = Phase.HOLD
			_timer = boss.drill_hold_time
			boss.set_telegraph(false)
			boss.request_screen_shake(2.0, boss.drill_hold_time)
			boss.drop_rocks(boss.enraged_rock_count if boss.is_enraged() else boss.rock_count)
		Phase.HOLD:
			_phase = Phase.RECOVER
			_timer = boss.drill_recover_time
			boss.play_pose(BossRhino.POSE_CROUCH, BossRhino.POSE_RISE, boss.drill_recover_time * 0.4)
		Phase.RECOVER:
			change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
