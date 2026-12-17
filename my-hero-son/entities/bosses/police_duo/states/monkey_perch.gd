extends BossNinjaMonkeyState

## Pendurado na viga, parado e sem gravidade, olhando para o herói. Com
## `auto_attack`, escolhe o que fazer depois de `idle_time`; senão espera
## alguém mandar (`start_attack`, `swing_to`).

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity = Vector2.ZERO
	boss.flying = false
	if not boss.hanging:
		boss.set_hanging(true)
	var wait: float = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	_timer = wait / (boss.katana_speed_multiplier if boss.has_katana else 1.0)


func physics_update(delta: float) -> void:
	boss.velocity = Vector2.ZERO
	boss.face_target()
	_timer -= delta
	if not boss.auto_attack or _timer > 0.0 or boss.target == null:
		return
	boss.start_action(boss.pick_attack(BossNinjaMonkey.ACTION_CHOICES, BossNinjaMonkey.MAX_REPEATS))
