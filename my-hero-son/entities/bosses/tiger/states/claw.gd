extends BossTigerState

## Garras:
## 1. Antecipação: abre os braços, gira o tronco e puxa a garra pela lateral.
## 2. Ação: fecha o arco num bote curto (área de dano + risco âmbar).
## 3. Recuperação: recolhe a garra e volta à pose parada (janela do herói).

enum Phase { TELEGRAPH, SWING, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.claw_telegraph_time
	boss.set_telegraph(true)
	boss.play_pose(BossTiger.POSE_CLAW_WINDUP, &"", boss.claw_telegraph_time * 0.8)
	boss.warn_claw()


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			boss.armor.anticipation = .4 * (1. - smoothstep(0., .11, _timer))
			if _timer <= 0.0:
				_phase = Phase.SWING
				_timer = boss.claw_active_time
				boss.set_telegraph(false)
				boss.play_pose(BossTiger.POSE_CLAW_STRIKE, &"", boss.claw_active_time)
				boss.set_claw_active(true)
		Phase.SWING:
			boss.velocity.x = boss.facing * boss.claw_lunge_speed
			if _timer <= 0.0:
				_phase = Phase.RECOVER
				_timer = boss.claw_recover_time
				boss.set_claw_active(false)
				boss.play_pose(BossTiger.POSE_CLAW_RECOVER, BossTiger.POSE_IDLE, boss.claw_recover_time)
		Phase.RECOVER:
			# o bote perde o embalo em vez de parar seco
			boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.claw_lunge_speed / maxf(boss.claw_recover_time * 0.5, 0.01) * delta)
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.armor.anticipation = 0.
	boss.set_telegraph(false)
	boss.set_claw_active(false)
