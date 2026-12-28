extends BossTigerState

## Pausa curta em pé, respirando e olhando para o herói, e escolhe o
## próximo ataque. Se estava sobre as 4 patas, levanta primeiro (transição).
## Se o herói passa para o outro lado, reage depois de `turn_delay` e vira
## com uma pose de virada (abaixa o corpo), em vez de espelhar seco.
## Atravessa a arena, pressiona de perto e alterna com o ataque à distância.
## A distância decide qual opção faz sentido em cada abertura.
var _turns := 0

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
		if boss.consume_repeated_jumps():
			boss.last_attack = CROSSING
			change_state(CROSSING, {"ambush": true})
		else:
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
	var distance := boss.distance_to_target()
	var choice := CROSSING
	match _turns % 8:
		1: choice = POUNCE if distance < 165. else BARRAGE
		2: choice = BURST if distance > 165. else CLAW
		3: choice = BARRAGE if distance > 75. else POUNCE
		4: choice = STOMP if distance > 110. else CLAW
		5: choice = DASH if distance > 135. else POUNCE
		6: choice = STOMP if distance > 165. else BARRAGE
		7: choice = BARRAGE if distance > 135. else CLAW
	# Com o adversário colado na parede, o arco sairia da arena.
	if distance < 38. and choice in [CLAW, BARRAGE]:
		choice = POUNCE
	if choice == boss.last_attack:
		choice = DASH if distance > 140. else CROSSING
	_turns += 1
	boss.last_attack = choice
	return choice
