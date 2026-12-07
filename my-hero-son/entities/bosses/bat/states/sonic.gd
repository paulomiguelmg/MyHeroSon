extends BossBatState

## Onda sonora: para no ar, abre bem as asas (pose do grito), a boca brilha
## (aviso), solta o leque de ondas na direção do herói e se recupera.

enum Phase { TELEGRAPH, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.TELEGRAPH
	_timer = boss.wave_telegraph_time
	boss.velocity = Vector2.ZERO
	boss.face_target()
	boss.set_telegraph(true)
	boss.play_pose(BossBat.POSE_SCREAM)
	boss.spawn_glint(boss.mouth_point, BossBat.GLINT_COLOR)


func physics_update(delta: float) -> void:
	boss.velocity = Vector2.ZERO
	_timer -= delta
	if _timer > 0.0:
		return
	if _phase == Phase.TELEGRAPH:
		boss.set_telegraph(false)
		boss.emit_sonic_waves()
		boss.shake(1.5, 0.15)
		_phase = Phase.RECOVER
		_timer = boss.wave_recover_time
	else:
		change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	boss.play_pose(BossBat.POSE_HOVER)
