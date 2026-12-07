extends BossTigerState

## Pausa curta em pé, respirando e olhando para o herói, e escolhe o
## próximo ataque. Se estava sobre as 4 patas, levanta primeiro (transição).
## Se o herói passa para o outro lado, reage depois de `turn_delay` e vira
## com uma pose de virada (abaixa o corpo), em vez de espelhar seco.
## Nunca repete um ataque mais de duas vezes seguidas; a investida
## de 4 patas é rara e nunca vem duas vezes seguidas.

const MAX_REPEATS: int = 2
## De longe: pisão e salto são comuns; a investida, rara (1 em 5).
const FAR_ATTACKS: Array[StringName] = [&"Stomp", &"Stomp", &"Pounce", &"Pounce", &"Dash"]
const NEAR_ATTACKS: Array[StringName] = [&"Claw", &"Claw", &"Pounce"]

var _timer: float = 0.0
## Quanto tempo (s) o herói está do outro lado.
var _behind_timer: float = 0.0
## Tempo (s) que falta da pose de virada.
var _turn_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	_behind_timer = 0.0
	_turn_timer = 0.0
	boss.velocity.x = 0.0
	if boss.is_on_all_fours():
		boss.set_on_all_fours(false)
		boss.face_target()
		boss.play_pose(BossTiger.POSE_STAND_UP, BossTiger.POSE_IDLE)
	elif _is_target_behind():
		_turn()
	elif boss.get_pose() != BossTiger.POSE_IDLE and boss.get_pose() != BossTiger.POSE_RECOVER \
			and boss.get_pose() != BossTiger.POSE_CLAW_RECOVER and boss.get_pose() != BossTiger.POSE_STAND_UP:
		boss.set_pose(BossTiger.POSE_IDLE)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _turn_timer > 0.0:
		_turn_timer -= delta
		return
	if _is_target_behind():
		_behind_timer += delta
		if _behind_timer >= boss.turn_delay:
			_turn()
		return
	_behind_timer = 0.0
	if _timer <= 0.0 and boss.is_on_floor() and boss.target != null:
		change_state(_choose_attack())


func _is_target_behind() -> bool:
	if boss.target == null:
		return false
	var side: float = signf(boss.target.global_position.x - boss.global_position.x)
	return side != 0.0 and int(side) != boss.facing


## Vira com a pose de virada (o corpo abaixa um instante e já olha para o
## outro lado) e volta a respirar.
func _turn() -> void:
	_behind_timer = 0.0
	_turn_timer = boss.turn_time
	boss.face_target()
	boss.play_pose(BossTiger.POSE_TURN, BossTiger.POSE_IDLE, boss.turn_time)
	boss.spawn_dust(boss.global_position)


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
