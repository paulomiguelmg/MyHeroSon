extends BossSamuraiPigState

## Janela depois de cada ataque: parado, de guarda aberta, por
## `guard_open_time`. Depois volta à guarda.

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity.x = 0.0
	boss.set_guard_stance(false)
	boss.set_telegraph(false)
	_timer = boss.guard_open_time


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _timer <= 0.0:
		change_state(GUARD)
