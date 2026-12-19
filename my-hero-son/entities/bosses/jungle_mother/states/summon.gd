extends BossMotherState

## Furiosa: treme e ruge (tremor de tela) e faz brotar cuspidoras pequenas
## do chão na frente dela, até o limite de vivas. Depois abre.

var _timer: float = 0.0
var _done: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.scaled_time(boss.summon_warn_time)
	_done = false
	boss.telegraph(_timer)
	boss.request_screen_shake(boss.attack_shake_strength, _timer)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	if not _done:
		_done = true
		boss.summon_spitters()
		_timer = boss.sweep_recover_time
		return
	change_state(OPEN)
