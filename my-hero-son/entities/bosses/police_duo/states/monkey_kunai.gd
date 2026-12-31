extends BossNinjaMonkeyState

## Leque de kunais:
## 1. Aviso: o olho acende (brilho) e fica avermelhado (`kunai_warn_time`).
## 2. Atira o leque mirado no peito do herói (a mira trava no arremesso).
## 3. Fica parado `kunai_recover_time` e volta à viga.

enum Phase { WARN, RECOVER }

var _crossfire := false
var _phase: Phase = Phase.WARN
var _timer: float = 0.0


func enter(_previous_state: StringName, data: Dictionary) -> void:
	_crossfire = data.get("crossfire", false) and boss.perches.size() > 1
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
			var t := clampf(1.0 - _timer / boss.kunai_warn_time, 0.0, 1.0)
			boss.lean(-0.18 * sin(PI * t))
			if _timer <= 0.0:
				boss.throw_kunais()
				boss.set_eye_lit(false)
				boss.set_telegraph(false)
				_phase = Phase.RECOVER
				_timer = 0.10 if _crossfire else boss.kunai_recover_time
		Phase.RECOVER:
			var recovery := 0.10 if _crossfire else boss.kunai_recover_time
			boss.lean(0.12 * sin(PI * clampf(_timer / recovery, 0.0, 1.0)))
			if _timer <= 0.0:
				if _crossfire:
					change_state(SWING, {"to": boss.flank_perch(), "crossing": true})
				else:
					change_state(PERCH)


func exit() -> void:
	boss.lean(0.0)
	boss.set_eye_lit(false)
	boss.set_telegraph(false)
