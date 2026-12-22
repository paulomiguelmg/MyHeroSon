extends BossBatState

## Paira ao lado do herói e escolhe o próximo ataque.
## Voa com peso (acelera e freia aos poucos), deriva de leve, inclina o corpo
## na direção do voo e só vira quando o herói passa um pouco para o outro lado.
## Ondas sonoras e rasantes; furioso, às vezes solta o enxame
## (nunca duas vezes seguidas e só se houver espaço para mais morceguinhos).

const MAX_REPEATS: int = 2
const ATTACKS: Array[StringName] = [&"Sonic", &"Dive"]
const ENRAGED_ATTACKS: Array[StringName] = [&"Sonic", &"Dive", &"Dive", &"Swarm"]

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.set_moving_contact(true)
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time


func exit() -> void:
	boss.set_moving_contact(false)


func physics_update(delta: float) -> void:
	boss.steer_toward(boss.get_hover_point(delta), boss.hover_speed * boss.get_speed_multiplier(), delta)
	boss.face_target_lazy()
	boss.update_flight_pose()
	_timer -= delta
	if _timer <= 0.0 and boss.target != null:
		change_state(_choose_attack())


func _choose_attack() -> StringName:
	if not boss.is_enraged():
		return boss.pick_attack(ATTACKS, MAX_REPEATS)
	var options: Array[StringName] = ENRAGED_ATTACKS
	if boss.last_attack == SWARM or boss.count_minions() >= boss.max_minions:
		options = ATTACKS
	return boss.pick_attack(options, MAX_REPEATS)
