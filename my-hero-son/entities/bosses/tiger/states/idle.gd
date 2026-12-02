extends BossTigerState

## Pausa curta olhando para o herói e escolhe o próximo ataque.
## Nunca usa o mesmo ataque mais de duas vezes seguidas.

const MAX_REPEATS: int = 2

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	boss.velocity.x = 0.0
	boss.face_target()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _timer <= 0.0 and boss.is_on_floor() and boss.target != null:
		change_state(_choose_attack())


func _choose_attack() -> StringName:
	var options: Array[StringName] = [DASH, POUNCE]
	if boss.distance_to_target() < boss.claw_range:
		options = [CLAW, CLAW, POUNCE]
	var choice: StringName = options.pick_random()
	if choice == boss.last_attack and boss.repeat_count >= MAX_REPEATS:
		choice = POUNCE if choice != POUNCE else DASH
	if choice == boss.last_attack:
		boss.repeat_count += 1
	else:
		boss.last_attack = choice
		boss.repeat_count = 1
	return choice
