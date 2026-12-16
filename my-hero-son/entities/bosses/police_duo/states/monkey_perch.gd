extends BossNinjaMonkeyState

## Pendurado na viga, parado e sem gravidade, olhando para o herói. Com
## `auto_attack`, escolhe o que fazer depois de `idle_time`; senão espera
## alguém mandar (`start_attack`, `swing_to`).

const MAX_REPEATS: int = 2
## O que ele faz sozinho ("swing" = troca de viga).
const ACTIONS: Array[StringName] = [&"kunai", &"kunai", &"dive", &"swing"]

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
	var action: StringName = boss.pick_attack(ACTIONS, MAX_REPEATS)
	if action == &"swing":
		boss.swing_to(boss.get_other_perch())
	else:
		boss.start_attack(action)
