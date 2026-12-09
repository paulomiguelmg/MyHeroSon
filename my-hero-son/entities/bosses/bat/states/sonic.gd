extends BossBatState

## Onda sonora em três tempos:
##   1. antecipação: freia no ar, puxa as asas e abre bem (pose do grito
##      chegando aos poucos), a boca brilha (aviso);
##   2. grito: solta o leque de ondas na direção do herói, com um coice
##      para trás e tremor;
##   3. recuperação: segura a pose um instante e fecha as asas voltando a
##      pairar.

enum Phase { TELEGRAPH, HOLD, RECOVER }

## Parte da recuperação (fração) segurando a pose do grito antes de fechar.
const HOLD_RATIO: float = 0.4

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.TELEGRAPH
	_timer = boss.wave_telegraph_time
	boss.face_target()
	boss.set_telegraph(true)
	boss.play_pose(BossBat.POSE_SCREAM_WINDUP, boss.wave_telegraph_time)
	boss.spawn_glint(boss.mouth_point, BossBat.GLINT_COLOR)


func physics_update(delta: float) -> void:
	boss.brake(delta)
	_timer -= delta
	if _timer > 0.0:
		return
	match _phase:
		Phase.TELEGRAPH:
			boss.set_telegraph(false)
			boss.play_pose(BossBat.POSE_SCREAM)
			boss.emit_sonic_waves()
			boss.shake(1.5, 0.15)
			# Coice: o grito empurra o corpo para longe do herói.
			var away: Vector2 = (boss.global_position - boss.get_target_point()).normalized()
			boss.velocity = away * boss.wave_recoil_speed
			_phase = Phase.HOLD
			_timer = boss.wave_recover_time * HOLD_RATIO
		Phase.HOLD:
			_phase = Phase.RECOVER
			_timer = boss.wave_recover_time * (1.0 - HOLD_RATIO)
			boss.play_pose(BossBat.POSE_SCREAM_RECOVER, _timer)
		Phase.RECOVER:
			change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	boss.play_pose(BossBat.POSE_HOVER)
