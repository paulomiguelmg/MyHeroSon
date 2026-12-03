extends BossTigerState

## Pausa curta em pé, olhando para o herói, e escolhe o próximo ataque.
## Nunca repete um ataque mais de duas vezes seguidas; a investida
## de 4 patas é rara e nunca vem duas vezes seguidas.

const MAX_REPEATS: int = 2
## De longe: canhão e salto são comuns; a investida, rara (1 em 5).
const FAR_ATTACKS: Array[StringName] = [&"Cannon", &"Cannon", &"Pounce", &"Pounce", &"Dash"]
const NEAR_ATTACKS: Array[StringName] = [&"Claw", &"Claw", &"Pounce"]

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	boss.velocity.x = 0.0
	boss.set_on_all_fours(false)
	boss.face_target()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _timer <= 0.0 and boss.is_on_floor() and boss.target != null:
		change_state(_choose_attack())


func _choose_attack() -> StringName:
	var options: Array[StringName] = NEAR_ATTACKS if boss.distance_to_target() < boss.claw_range else FAR_ATTACKS
	var choice: StringName = options.pick_random()
	var limit: int = 1 if choice == DASH else MAX_REPEATS
	if choice == boss.last_attack and boss.repeat_count >= limit:
		var others: Array[StringName] = options.filter(func(o: StringName) -> bool: return o != choice)
		choice = others.pick_random()
	if choice == boss.last_attack:
		boss.repeat_count += 1
	else:
		boss.last_attack = choice
		boss.repeat_count = 1
	return choice
