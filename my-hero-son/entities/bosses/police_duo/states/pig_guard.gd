extends BossSamuraiPigState

## Em guarda e em movimento (golpes de frente batem na guarda). Não fica
## plantado: a cada `plan_time_min`–`plan_time_max` s decide o próximo passo:
## - longe (mais que `stalk_far_distance`): corre até o herói;
## - perto demais (menos que `stalk_near_distance`): recua, às vezes com um
##   pulinho para trás; encurralado na parede, salta por cima do herói;
## - no meio: chega mais perto, dá um passo atrás ou ginga parado.
## Se o herói passa para o outro lado, vira depois de `turn_delay` (dá tempo
## de bater pelas costas). Com `auto_attack`, escolhe o próximo ataque
## depois de `idle_time`; senão espera alguém mandar (`start_attack`), o que
## só vale depois de `stalk_min_time` s se mexendo.

enum Move { APPROACH, RETREAT, SHUFFLE }

var _timer: float = 0.0
## Tempo (s) em guarda desde que entrou.
var _elapsed: float = 0.0
## Quanto tempo (s) o herói está do outro lado.
var _behind_timer: float = 0.0
var _plan_timer: float = 0.0
var _move: Move = Move.SHUFFLE
## Ponto (x no mundo) do recuo ou da gingada.
var _goal_x: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	_elapsed = 0.0
	boss.set_guard_time(0.0)
	_behind_timer = 0.0
	_plan_timer = 0.0
	_goal_x = boss.global_position.x
	boss.set_guard_stance(true)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	_elapsed += delta
	boss.set_guard_time(_elapsed)
	# A cabeça ultrapassa a passarela inferior. Andar por baixo dela
	# não deve ferir quem já está no andar de cima. Saltos continuam perigosos.
	var below := boss.target != null and boss.global_position.y - boss.target.global_position.y >= 74.0
	boss.set_moving_contact(not below and not is_zero_approx(boss.velocity.x))
	if not boss.is_on_floor():
		# no ar (pulinho, salto por cima): segue o embalo
		boss.update_ground_pose()
		return
	_update_turn(delta)
	if boss.stalk_moves and boss.target != null:
		if boss.preparing_lane:
			# Assume guarda longe o suficiente para o jogador enxergar a
			# arrancada. Se já houver espaço, segura a posição.
			var gap := maxf(0.0, 210.0 - boss.distance_to_target())
			var goal := boss.global_position.x - _target_side() * gap
			boss.move_to(goal, boss.run_speed, delta)
			return
		_plan_timer -= delta
		if _plan_timer <= 0.0 and _plan():
			return
		_walk(delta)
	else:
		boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.walk_accel * delta)
		boss.update_ground_pose()
	if boss.auto_attack and _timer <= 0.0 and boss.is_on_floor() and boss.target != null:
		boss.start_attack(boss.pick_attack(BossSamuraiPig.ATTACK_CHOICES, BossSamuraiPig.MAX_REPEATS))


func exit() -> void:
	boss.set_moving_contact(false)
	boss.set_guard_stance(false)


## Herói do outro lado por `turn_delay` s: vira (com uma poeirinha).
func _update_turn(delta: float) -> void:
	if not _is_target_behind():
		_behind_timer = 0.0
		return
	_behind_timer += delta
	if _behind_timer >= boss.turn_delay:
		_behind_timer = 0.0
		boss.face_target()
		boss.kick_dust(-boss.facing, 4)
		_plan_timer = 0.0


## Decide o próximo passo. Devolve true se saltou (o salto já pôs a
## velocidade).
func _plan() -> bool:
	_plan_timer = randf_range(boss.plan_time_min, boss.plan_time_max)
	var distance: float = boss.distance_to_target()
	var side: int = _target_side()
	if distance > boss.stalk_far_distance:
		_move = Move.APPROACH
	elif distance < boss.stalk_near_distance:
		_move = Move.RETREAT
		# recua para longe do herói (na frente ou atrás dele, perto ele
		# pode estar dos dois lados)
		if boss.is_wall_toward(-side, boss.cornered_distance):
			# encurralado: salta por cima do herói e muda de lado
			boss.leap_over_target()
			return true
		if randf() < boss.hop_back_chance:
			boss.hop_away(side)
			return true
		_goal_x = boss.global_position.x - side * boss.retreat_distance
	else:
		match randi() % 3:
			0:
				_move = Move.APPROACH
			1:
				_move = Move.RETREAT
				_goal_x = boss.global_position.x - side * boss.retreat_distance * 0.6
			_:
				_move = Move.SHUFFLE
				_goal_x = boss.global_position.x + randf_range(-boss.shuffle_distance, boss.shuffle_distance)
	return false


func _walk(delta: float) -> void:
	var multiplier: float = boss.get_speed_multiplier()
	match _move:
		Move.APPROACH:
			var distance: float = boss.distance_to_target()
			var goal: float = boss.target.global_position.x - _target_side() * boss.stalk_distance
			var speed: float = boss.run_speed if distance > boss.stalk_far_distance else boss.walk_speed
			boss.move_to(goal, speed * multiplier, delta)
		_:
			boss.move_to(_goal_x, boss.walk_speed * multiplier, delta)
	if boss.is_on_wall():
		_plan_timer = minf(_plan_timer, 0.1)


func _target_side() -> int:
	var side: float = signf(boss.target.global_position.x - boss.global_position.x)
	return int(side) if side != 0.0 else boss.facing


func _is_target_behind() -> bool:
	if boss.target == null:
		return false
	var side: float = signf(boss.target.global_position.x - boss.global_position.x)
	return side != 0.0 and int(side) != boss.facing
