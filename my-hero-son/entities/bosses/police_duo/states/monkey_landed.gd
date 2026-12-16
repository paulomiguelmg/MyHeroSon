extends BossNinjaMonkeyState

## No chão depois da voadora: parado `landed_time` (a janela: de pé,
## qualquer tiro pega) e depois salta de volta para a viga mais perto.

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity.x = 0.0
	_timer = boss.landed_time


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _timer <= 0.0:
		boss.swing_to(boss.get_nearest_perch(boss.global_position))


func exit() -> void:
	boss.stop_katana()
