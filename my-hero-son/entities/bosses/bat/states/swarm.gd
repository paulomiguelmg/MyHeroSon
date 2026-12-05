extends BossBatState

## Enxame (só furioso): para no ar batendo as asas rápido e solta
## morceguinhos que perseguem o herói.

var _timer: float = 0.0
var _spawned: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.swarm_telegraph_time
	_spawned = false
	boss.velocity = Vector2.ZERO
	boss.set_fast_flap(true)
	boss.set_telegraph(true)


func physics_update(delta: float) -> void:
	boss.velocity = Vector2.ZERO
	_timer -= delta
	if _timer > 0.0:
		return
	if not _spawned:
		_spawned = true
		boss.set_telegraph(false)
		boss.spawn_swarm()
		_timer = boss.wave_recover_time
	else:
		change_state(HOVER)


func exit() -> void:
	boss.set_fast_flap(false)
	boss.set_telegraph(false)
