extends BossTigerState

## Garras: aviso rápido, um bote curto com a área de dano ligada e
## uma pausa de recuperação.

enum Phase { TELEGRAPH, SWING, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.claw_telegraph_time
	boss.set_telegraph(true)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				_phase = Phase.SWING
				_timer = boss.claw_active_time
				boss.set_telegraph(false)
				boss.set_claw_active(true)
		Phase.SWING:
			boss.velocity.x = boss.facing * boss.claw_lunge_speed
			if _timer <= 0.0:
				_phase = Phase.RECOVER
				_timer = boss.claw_recover_time
				boss.set_claw_active(false)
		Phase.RECOVER:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_claw_active(false)
