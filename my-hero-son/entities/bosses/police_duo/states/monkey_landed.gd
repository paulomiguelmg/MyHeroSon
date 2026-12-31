extends BossNinjaMonkeyState

## No chão depois da voadora: parado `landed_time` (a janela: de pé,
## qualquer tiro pega) e depois salta de volta para a viga do outro lado do herói.

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity.x = 0.0
	_timer = boss.landed_time


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	var elapsed := boss.landed_time - _timer
	boss.lean(0.14 * exp(-elapsed * 9.0) - 0.10 * (1.0 - smoothstep(0, 0.15, _timer)))
	if _timer <= 0.0:
		boss.swing_to(boss.flank_perch())


func exit() -> void:
	boss.lean(0.0)
	boss.stop_katana()
