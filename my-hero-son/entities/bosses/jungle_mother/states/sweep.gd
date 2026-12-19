extends BossMotherState

## Cipó rasteiro: treme com brilho no núcleo (aviso) e solta um cipó que
## varre o chão para a frente. A ponta espinhosa machuca; pule por cima.
## Quando o cipó termina, ela abre.

var _timer: float = 0.0
var _sweep: MotherVineSweep
var _spawned: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.scaled_time(boss.sweep_warn_time)
	_sweep = null
	_spawned = false
	boss.telegraph(_timer)
	boss.spawn_glint(boss.sweep_origin + Vector2(0.0, -6.0), BossJungleMother.GLINT_COLOR)


func physics_update(delta: float) -> void:
	if not _spawned:
		_timer -= delta
		if _timer <= 0.0:
			_sweep = boss.spawn_vine_sweep()
			_spawned = true
			_timer = boss.sweep_recover_time
			boss.request_screen_shake(boss.attack_shake_strength, 0.2)
		return
	if is_instance_valid(_sweep) and not _sweep.is_finished():
		return
	_timer -= delta
	if _timer <= 0.0:
		change_state(OPEN)
