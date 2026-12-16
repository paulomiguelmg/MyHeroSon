extends BossNinjaMonkeyState

## Leque de kunais:
## 1. Aviso: o olho acende (brilho) e fica avermelhado (`kunai_warn_time`).
## 2. Atira o leque mirado no peito do herói (a mira trava no arremesso).
## 3. Fica parado `kunai_recover_time` e volta à viga.

enum Phase { WARN, RECOVER }

var _phase: Phase = Phase.WARN
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	boss.velocity = Vector2.ZERO
	_phase = Phase.WARN
	_timer = boss.kunai_warn_time
	boss.set_telegraph(true)
	boss.eye_glint()


func physics_update(delta: float) -> void:
	boss.velocity = Vector2.ZERO
	_timer -= delta
	match _phase:
		Phase.WARN:
			boss.face_target()
			if _timer <= 0.0:
				boss.throw_kunais()
				boss.set_eye_lit(false)
				boss.set_telegraph(false)
				_phase = Phase.RECOVER
				_timer = boss.kunai_recover_time
		Phase.RECOVER:
			if _timer <= 0.0:
				change_state(PERCH)


func exit() -> void:
	boss.set_eye_lit(false)
	boss.set_telegraph(false)
