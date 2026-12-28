extends Node
## Luta na arena da campanha, com Miguel na Forma Base e comandos reais.
const ARENA := preload("res://levels/rooms/room_boss_tiger.tscn")
var hero: Player
var tiger: BossTiger
var machine: StateMachine
var failures := 0


func _ready() -> void:
	GameState.save_path = "user://tiger_hunt_%d.save" % OS.get_process_id()
	GameState.reset()
	for entry in [&"start", &"from_giraffe"]:
		GameState.pending_arrival = RoomArrival.to_entry(ARENA.resource_path, entry)
		var arena: BossArena = ARENA.instantiate()
		add_child(arena)
		var gap := arena.boss.position.x - arena.player.position.x
		_check(is_equal_approx(gap, 577.0 if entry == &"start" else -577.0),
			"entrada %s conserva a distância até o chefe" % entry)
		arena.queue_free()
		await get_tree().process_frame
	for side in [-1, 1]:
		await _retreat_and_fire(side)
		await _interrupt_roar(side)
		for pattern in [1, 2]:
			for evade in [false, true]:
				await _wall_roar(side, pattern, evade)
		await _ambush(side, false)
		await _ambush(side, true)
		for evade in [false, true]:
			await _fight(&"Crossing", side, evade)
			await _fight(&"Burst", side, evade)
			await _fight(&"Barrage", side, evade)
	_release()
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	TestExit.finish(get_tree(), failures)


## Mesma cadência da primeira tentativa de tools/pilotos/pressao.gd.
## Depois que o Tigre finca as garras, há 12 quadros de reação antes do dash.
func _ambush(side: int, escape: bool) -> void:
	_release()
	GameState.reset()
	seed(3519)
	var entry := &"start" if side > 0 else &"from_giraffe"
	GameState.pending_arrival = RoomArrival.to_entry(ARENA.resource_path, entry)
	var arena: BossArena = ARENA.instantiate()
	add_child(arena)
	hero = arena.player
	tiger = arena.boss as BossTiger
	machine = tiger.get_node("StateMachine")
	var notice := -1
	var hp := 0
	var locked := Vector2.ZERO
	var direction := &"move_right" if side > 0 else &"move_left"
	for tick in 620:
		if tiger.marked and tiger.ambush_aim and notice < 0:
			notice = tick
			hp = hero.get_health().current_health
			locked = tiger.mark
		if tick % 12 == 0:
			Input.action_press(&"shoot")
		if tick % 12 == 4:
			Input.action_release(&"shoot")
		if escape and notice >= 0 and tick >= notice + 12:
			Input.action_release(&"jump")
			Input.action_press(direction)
			if tick == notice + 13:
				Input.action_press(&"dash")
		elif tick % 60 == 0:
			Input.action_press(&"jump")
		elif tick % 60 == 19:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		if notice >= 0 and tick - notice >= 57:
			break
	_release()
	var label := "emboscada %s %s" % [entry, "dash" if escape else "pulo repetido"]
	_check(notice > 0, label + " avisa antes de mergulhar")
	_check(tiger.mark == locked and tiger.position.distance_to(locked) < 2, label + " mantém o ponto de queda")
	var lost := hp - hero.get_health().current_health
	_check(lost == (0 if escape else tiger.pounce_damage), label + " dano %d" % lost)
	# Interromper na mira ou no mergulho deve devolver a arena sem dano residual.
	machine.transition_to(&"Crossing", {"ambush": true})
	var reached := false
	for tick in 140:
		await get_tree().physics_frame
		reached = tiger.marked if escape else tiger.is_body_harmful()
		if reached:
			break
	_check(reached, label + " alcança a fase de interrupção")
	machine.transition_to(&"Idle")
	_check(not tiger.is_body_harmful() and not tiger.marked and not tiger.braced
		and not tiger.ambush_aim and not tiger.warning, label + " limpa a interrupção")
	arena.queue_free()
	await get_tree().process_frame


func _ready_arena(side: int) -> BossArena:
	_release()
	GameState.reset()
	var arena: BossArena = ARENA.instantiate()
	add_child(arena)
	hero = arena.player
	tiger = arena.boss as BossTiger
	hero.hit_stop_enabled = false
	tiger.idle_time = 999.
	machine = tiger.get_node("StateMachine")
	for tick in 200:
		await get_tree().physics_frame
		if machine.current_state.name == &"Idle":
			break
	tiger.position = Vector2(400 - side * 145, 240)
	hero.position = Vector2(400 + side * 145, 240)
	hero.set_facing(-side)
	tiger.set_facing(side)
	await get_tree().physics_frame
	return arena


func _retreat_and_fire(side: int) -> void:
	var arena := await _ready_arena(side)
	hero.position = Vector2(400 + side * 300, 240)
	tiger.position = hero.position - Vector2(side * 68, 0)
	var start := tiger.position
	machine.transition_to(&"Pounce")
	var peak := 240.0
	var safe := true
	var elapsed := 0
	while elapsed < 90 and machine.current_state.name == &"Pounce":
		await get_tree().physics_frame
		peak = minf(peak, tiger.position.y)
		safe = safe and not tiger.is_body_harmful() and tiger.facing == side
		elapsed += 1
	var distance := (start.x - tiger.position.x) * side
	_check(distance > 520 and peak < 105 and elapsed <= 50,
		"recuo %d: %.0f px, altura %.0f, canhão em %d passos" % [side, distance, 240-peak, elapsed])
	_check(safe and tiger.aiming and machine.current_state.name == &"Burst",
		"recuo de costas, sem dano de contato, prepara rajada no pouso")
	arena.queue_free()
	await get_tree().process_frame


func _interrupt_roar(side: int) -> void:
	var arena := await _ready_arena(side)
	machine.transition_to(&"Crossing", {"pattern": 1})
	for tick in 220:
		await get_tree().physics_frame
		if tiger.roar.hitbox.active:
			break
	_check(tiger.roar.hitbox.active, "inicia o rugido antes de interromper")
	machine.transition_to(&"Idle")
	_check(not tiger.roar.visible and not tiger.roar.hitbox.active and not tiger.braced,
		"interromper o rugido remove o feixe e o dano no mesmo passo")
	arena.queue_free()
	await get_tree().process_frame


func _wall_roar(side: int, pattern: int, evade: bool) -> void:
	var arena := await _ready_arena(side)
	machine.transition_to(&"Crossing", {"pattern": pattern})
	var first := -1
	var active := 0
	var hp := 0
	var aligned := true
	var start := Vector2.ZERO
	var reach := 0.0
	var beam := tiger.roar
	for tick in 380:
		await get_tree().physics_frame
		if beam.visible:
			if first < 0:
				first = tick
				hp = hero.get_health().current_health
				start = beam.impact
			if evade and tick == first + 12:
				Input.action_press(&"move_right" if side > 0 else &"move_left")
			if evade and tick == first + 13:
				Input.action_press(&"dash")
			aligned = aligned and tiger.braced and not tiger.is_body_harmful() \
				and not tiger.aiming and tiger.armor.barrel == 0 and not tiger.marked
			if beam.hitbox.active:
				active += 1
				var m = tiger.armor.motion
				reach = (beam.impact.x - start.x) * tiger.facing
				aligned = aligned and m.jaw_open > .95 and tick - first >= 32 \
					and m.to_global(m.muzzle_point()).distance_to(beam.to_global(beam.mouth)) < .1 \
					and absf(beam.to_global(beam.impact).y - 240) < 1.0
		if tiger.marked:
			break
	_release()
	var loss := hp - hero.get_health().current_health
	_check(aligned and active >= 28 and (reach > 210 if pattern == 1 else reach < -280),
		"rugido %d/%d: %d passos, varreu %.0f px da boca ao piso" % [side, pattern, active, reach])
	_check(loss == (0 if evade else 2), "rugido, dash %s: perdeu %d PV" % [evade, loss])
	_check(tiger.marked and tiger.braced and not beam.visible and not beam.hitbox.active,
		"raio apagado antes do bote")
	arena.queue_free()
	await get_tree().process_frame


func _fight(attack: StringName, side: int, evade: bool) -> void:
	var arena := await _ready_arena(side)
	var hp := hero.get_health().current_health
	var hp_boss := tiger.health.current_health
	if attack == &"Crossing":
		var bar := arena.get_node("Hud/BossBar") as Control
		var safe := preload("res://ui/tablet_layout.gd").safe_rect(get_viewport())
		_check(bar.visible and safe.encloses(bar.get_rect())
			and absf(bar.get_rect().end.x - safe.end.x + 8.) < 1.
			and bar.get_rect().end.y <= safe.position.y + 15., "Tigre no topo direito, fora do apoio")
	var label := "%s %d %s" % [attack, side, "esquiva" if evade else "alvo parado"]
	var back := &"move_left" if side < 0 else &"move_right"
	var first_mark := -1
	var cuts := 0
	var pulses := 0
	var previous := false
	var warning := -1
	var low := false
	var anchor := 0.
	var walls := []
	var contacts := 0
	var anchors: Array[Vector2] = []
	var max_slip := 0.0
	var planted := {}
	var skin: Sprite2D = tiger.armor.skin
	var motion := tiger.get_node("Visual/Armor/Motion") as Node2D
	var last_paw := Vector2.ZERO
	var wall_error := 0.
	var catches := 0
	var coiled := false
	var extended := false
	var palm_first := false
	var support := false
	var wall_jump := 0.
	var crossed := false
	var landed := false
	var gallop := {}
	var open_arms := false
	var impact := [false, false, false]
	var forward := true
	var gun_ready := false
	_check(skin.is_visible_in_tree() and not tiger.get_node("Visual/Sprite").visible,
		label + " exibe apenas o corpo V3")
	machine.transition_to(attack)
	if attack == &"Barrage":
		var shot: Projectile = preload("res://entities/projectiles/sniper_shot.tscn").instantiate()
		arena.add_child(shot)
		shot.global_position = tiger.global_position + Vector2(36 * side, -30)
		shot.direction = -side
		_check(tiger._parry_shot(shot.hitbox), label + " a manopla apara o projétil frontal")
		shot.global_position.y -= 36
		_check(not tiger._parry_shot(shot.hitbox), label + " tiro alto passa")
		shot.global_position = tiger.global_position + Vector2(-36 * side, -30)
		shot.direction = side
		_check(not tiger._parry_shot(shot.hitbox), label + " retaguarda exposta")
		shot.free()
	for tick in 310:
		await get_tree().physics_frame
		# Desconta a translação, mas conserva o espelhamento visto pelo jogador.
		var turn: bool = tiger.braced and (walls.is_empty() or walls.back() != tiger.facing)
		var frame := skin.frame
		# Mede os pontos da arte desenhada, inclusive o espelhamento na chegada.
		var paw := tiger.to_local(motion.to_global(motion.ankle + Vector2(0, 13).rotated(motion.foot_angle)))
		if motion.visible and motion.palm and not motion.incoming and not motion.releasing:
			var hand := tiger.to_local(motion.to_global(motion.wrist + Vector2(-13, -12)))
			if not tiger.braced and absf(hand.x) > 30.:
				palm_first = true
			if tiger.braced:
				wall_error = maxf(wall_error, absf(hand.x * tiger.facing + 28.))
				support = true
				coiled = coiled or motion.hip.x < 4.
		if tiger.braced:
			wall_error = maxf(wall_error, absf(paw.x * tiger.facing + 28.))
			extended = extended or (motion.palm and motion.hip.y < -65. and motion.shoulder.x > 47.)
		elif support:
			if coiled and extended and palm_first:
				catches += 1
			support = false
			coiled = false
			extended = false
			palm_first = false
		if turn:
			wall_jump = maxf(wall_jump, paw.distance_to(last_paw))
		last_paw = paw
		if first_mark >= 0 and tiger.is_on_floor() and tiger.get_pose() == &"leap":
			landed = motion.visible and not skin.visible and absf(motion.wrist.y + 26.) < 1.
		if attack == &"Burst" and tiger.aiming and tiger.warning:
			gun_ready = gun_ready or tiger.armor.barrel >= .95
		if attack == &"Barrage":
			if tiger.warning and frame == 22:
				open_arms = _point(skin, Vector2(310, 60)).distance_to(
					_point(skin, Vector2(96, 45))) > 95.
			if tiger.claw_hitbox.active:
				forward = forward and tiger.claw_hitbox.position.x * side > 0.
				# Pontos medidos na lâmina de cada garrada e no centro luminoso do X.
				if frame in [26, 35, 52]:
					var index := [26, 35, 52].find(frame)
					var point: Vector2 = [Vector2(343, 158), Vector2(100, 130), Vector2(364, 107)][index]
					var hit := _point(skin, point)
					var rect: RectangleShape2D = tiger.claw_hitbox.get_node("CollisionShape2D").shape
					impact[index] = hit.x * side > 0. and Rect2(
						tiger.claw_hitbox.position - rect.size / 2., rect.size).has_point(hit)
					if frame == 52:
						crossed = not skin.flip_h and tiger.claw_hitbox.damage == 3
		if tiger.marked and first_mark == -1:
			first_mark = tick
			anchor = tiger.mark.x
		if tiger.marked and anchor != tiger.mark.x:
			_check(false, label + " mudou a mira depois do aviso")
		if turn:
			walls.append(tiger.facing)
			anchors.append(tiger.position)
		if tiger.warning and warning < 0:
			warning = tick
		if tiger.claw_hitbox.active and not previous:
			cuts += 1
		previous = tiger.claw_hitbox.active
		low = low or (tiger.is_on_all_fours() and tiger.get_pose() == &"run")
		if tiger.get_pose() == &"run":
			gallop[frame] = true
			# Fase de apoio dianteiro (3–5) e traseiro (6–8). Mede em mundo,
			# inclusive entre as trocas de células do atlas.
			if frame >= 3 and frame <= 8:
				var group := 0 if frame < 6 else 1
				var px: float = [300., 265., 230., 220., 185., 150.][frame - 3]
				var x := tiger.position.x + _point(skin, Vector2(px, 222)).x
				if planted.has(group):
					max_slip = maxf(max_slip, absf(planted[group] - x))
					contacts += 1
				planted[group] = x
			else:
				planted.clear()
		pulses = maxi(pulses, get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).size())
		if evade:
			match attack:
				&"Crossing":
					if first_mark >= 0 and tick == first_mark + 14:
						Input.action_press(back)
						Input.action_press("dash")
					if first_mark >= 0 and tick == first_mark + 32:
						_release()
						hero.set_facing(-side)
					if first_mark >= 0 and tick == first_mark + 54:
						Input.action_press("shoot")
				&"Burst":
					# Deste ponto, o primeiro pulso passa em cerca de 43 quadros.
					if tick == 29:
						Input.action_press("jump")
					if tick == 53:
						Input.action_release("jump")
				&"Barrage":
					if warning >= 0 and tick == warning + 6:
						Input.action_press(&"move_right" if side < 0 else &"move_left")
						Input.action_press("jump")
					if warning >= 0 and tick == warning + 14:
						Input.action_press("dash")
					if warning >= 0 and tick == warning + 44:
						_release()
		if machine.current_state.name == &"Idle":
			break
	_release()
	_check(
		(
			machine.current_state.name == &"Idle"
			and not tiger.is_body_harmful()
			and not tiger.claw_hitbox.active
			and not tiger.braced
			and not tiger.marked
			and not tiger.parrying
		),
		label + " recupera a guarda"
	)
	match attack:
		&"Crossing":
			_check(landed, label + " pouso nas quatro patas")
			_check(catches == 3, label + " palma antes dos pés, compressão e extensão (%d/3)" % catches)
			_check(wall_error < 1., label + " erro do apoio na parede %.2f px" % wall_error)
			_check(wall_jump < 1., label + " deslocamento das patas na virada %.2f px" % wall_jump)
			_check(
				walls == [side, -side, side] and first_mark > 0,
				label + " cruza entre três apoios " + str(walls)
			)
			if anchors.size() == 3:
				_check(
					(
						absf(absf(anchors[0].x - anchors[1].x) - 696.) < .5
						and absf(anchors[0].x - anchors[2].x) < 1.
						and anchors[0].y - anchors[2].y > 100.
					),
					label + " alcance das diagonais " + str(anchors)
				)
			if evade:
				_check(tiger.health.current_health < hp_boss, label + " permite contra-ataque")
		&"Burst":
			_check(gun_ready and pulses == 3 and not tiger.aiming, label + " três disparos e arma recolhida")
		&"Barrage":
			_check(gallop.size() == 11 and gallop.has(0) and gallop.has(7),
				label + " galope completo, da extensão ao recolhimento")
			_check(open_arms, label + " abre os braços")
			_check(crossed and forward, label + " X à frente, sem dano pelas costas")
			_check(impact == [true, true, true], label + " área cobre as três lâminas " + str(impact))
			_check(low and contacts > 0 and max_slip < .1 and cuts == 3,
				label + " apoio das patas (%.2f px) e três cortes" % max_slip)
	var lost := hp - hero.get_health().current_health
	var expected := tiger.pounce_damage if attack == &"Crossing" else 2
	_check(lost == 0 if evade else lost == expected, label + " dano %d" % lost)
	arena.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame


## Transforma texels da célula visível em coordenadas locais do chefe.
func _point(skin: Sprite2D, pixel: Vector2) -> Vector2:
	var offset := pixel - skin.get_rect().size * .5
	if skin.flip_h:
		offset.x = -offset.x
	return tiger.to_local(skin.to_global(offset))


func _release() -> void:
	for action in ["move_left", "move_right", "shoot", "jump", "dash"]:
		Input.action_release(action)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
