extends Node
## Percorre cada foco nos dois sentidos com a velocidade da Forma Base.
var failures := 0
var room = preload("res://levels/rooms/room_city_01.tscn").instantiate()
var hero: Player
var health: HealthComponent

func _ready() -> void:
	GameState.save_path = "user://rua_fogo_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	# Isole o contato com o piso. O teste de trânsito percorre a rampa com o cupê.
	room.get_node("RampCrossing").free()
	for child in room.get_children():
		if child is SoldierWalker or child is Turret or child is PatrolDrone:
			child.free()
	add_child(room)
	hero = room.player
	hero.hit_stop_enabled = false
	_check(not room.get_node("Wreck438").fired, "carro aguarda aproximação")
	health = hero.get_node("HealthComponent")
	_check(room.FIRES.size() == 5, "cinco obstáculos de fogo na rua")
	for foot in room.FIRES:
		var fire = room.get_node("Fire%d" % foot.x)
		_check(fire.has_node("Heat") and absf(foot.x-room.get_node("Checkpoint").position.x)>120, "fogo ativo fora do farol %d" % foot.x)
		for direction in [1,-1]:
			await _jump(foot,direction)
	_check(room.get_node("Wreck438").fired and not room.has_node("Wreck438/Heat"), "explosão visual ao passar")
	await _crater()
	for direction in [1, -1]:
		await _viaduct(direction)
	await _walk_only()
	await _collapse()
	await _high_gap()
	await _stand(5584,350)
	_check(health.current_health==health.max_health, "checkpoint seguro")
	for x in [376,5488,6872]:
		var top := 320 if x == 5488 else 288
		await _stand(x,top-8)
		_check(absf(hero.position.y-top)<1., "topo da barricada %d" % x)
	# O degrau de 2 px entre a caixa e o concreto bloqueava a volta.
	await _stand(5796,316)
	Input.action_press("move_left")
	for i in 36: await get_tree().physics_frame
	Input.action_release("move_left")
	_check(hero.position.x < 5726 and hero.is_on_floor(), "volta sem prender o pé na caixa")
	await _stand(240,350)
	_check(health.current_health==health.max_health-1, "contato com fogo tira um ponto")
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	room.queue_free()
	await get_tree().create_timer(.25).timeout
	# Liberar as vozes também em execução com --fixed-fps.
	OS.delay_msec(200)
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	print("RESULTADO: ", "TUDO PASSOU" if failures==0 else "FALHOU")
	get_tree().quit(int(failures>0))

func _crater() -> void:
	var crater = room.get_node("Crater")
	for shelf in [Vector2(634,389), Vector2(765,383)]:
		await _stand(shelf.x,shelf.y-4)
		_check(hero.is_on_floor() and absf(hero.position.y-shelf.y)<1. and
				health.current_health == health.max_health, "lateral seca %s" % shelf)
	for direction in [1,-1]:
		for ground_dash in [false,true]:
			await _cross(direction,ground_dash)
	_check(not crater.engines[0].fired and not crater.engines[1].fired, "sem explosão por proximidade")
	for direction in [1,-1]:
		await _miss(direction)
		_check(crater.engines[0 if direction == 1 else 1].fired, "explodiu o motor atingido")
		if direction == 1:
			_check(not crater.engines[1].fired, "segundo motor intacto")


func _cross(direction: int, ground_dash: bool) -> void:
	var action := &"move_right" if direction == 1 else &"move_left"
	await _stand(582 if direction == 1 else 826,350)
	Input.action_press(action)
	Input.action_press(&"dash" if ground_dash else &"jump")
	for tick in 85:
		if tick == (2 if ground_dash else 17):
			Input.action_press(&"jump" if ground_dash else &"dash")
		if tick == 19:
			Input.action_release(&"dash")
			Input.action_release(&"jump")
		await get_tree().physics_frame
		if tick > 20 and hero.is_on_floor():
			break
	Input.action_release(action)
	_check(health.current_health == health.max_health and hero.is_on_floor() and
			absf(hero.position.y-352.)<1. and (hero.position.x-704)*direction>96,
			"cratera sentido %d com dash no chão %s até %s" % [direction,ground_dash,hero.position])


func _miss(direction: int) -> void:
	var action := &"move_right" if direction == 1 else &"move_left"
	var back := &"move_left" if direction == 1 else &"move_right"
	await _stand(582 if direction == 1 else 826,350)
	Input.action_press(action)
	Input.action_press(&"jump")
	for tick in 75:
		await get_tree().physics_frame
		if health.current_health < health.max_health:
			break
	Input.action_release(&"jump")
	Input.action_release(action)
	for tick in 75: await get_tree().physics_frame
	_check(health.current_health == health.max_health-2 and hero.is_on_floor() and
			(hero.position.x-704)*direction < -43, "um impacto e recuo sobre apoio %s" % hero.position)
	Input.action_press(back)
	Input.action_press(&"jump")
	for tick in 32: await get_tree().physics_frame
	Input.action_release(&"jump")
	Input.action_release(back)
	for tick in 22: await get_tree().physics_frame
	_check(hero.is_on_floor() and absf(hero.position.y-352.)<1. and health.current_health == health.max_health-2,
			"salto de volta à rua %s" % hero.position)
	health.set_current(health.max_health)


# As rampas são superfícies contínuas, sem quicar ou exigir saltos.
func _viaduct(direction: int) -> void:
	var action := &"move_right" if direction == 1 else &"move_left"
	for side: int in [1, -1]:
		var rising := direction == side
		var base := 976 if side == 1 else 5408
		var crest := 1520 if side == 1 else 4640
		var top := 192 if side == 1 else 96
		var destination := crest if rising else base
		await _stand(base if rising else crest, 350 if rising else top-2)
		Input.action_press(action)
		var grounded := true
		for tick in 480:
			await get_tree().physics_frame
			grounded = grounded and hero.is_on_floor()
			if (hero.position.x-destination)*direction >= 0:
				break
		Input.action_release(action)
		_check(grounded and absf(hero.position.x-destination)<3. and
				absf(hero.position.y-(top if rising else 352))<1., "rampa contínua até %d" % destination)


# A Forma Base precisa sair do chão ou acelerar para vencer cada sequência.
func _walk_only() -> void:
	var bridge = room.get_node("Viaduct")
	for direction in [1,-1]:
		var action := &"move_right" if direction > 0 else &"move_left"
		for group in bridge.BREAKS.size():
			var section: Vector3i = bridge.BREAKS[group]
			var left: Vector3i = bridge.SPANS[section.x]
			var right: Vector3i = bridge.SPANS[section.x+1]
			var edge := left.y if direction > 0 else right.x
			await _stand(edge - 32 * direction, left.z - 2)
			Input.action_press(action)
			for tick in 260:
				await get_tree().physics_frame
				var reached := hero.position.x > right.x + 8 if direction > 0 else hero.position.x < left.y - 8
				if hero.position.y > left.z + 44 or reached:
					break
			Input.action_release(action)
			_check(hero.position.y > left.z + 44 and not hero.is_on_floor(),
					"só direção causa queda no trecho %d sentido %d em %s" % [group+1,direction,hero.position])
		# Repetir pelo outro lado só depois que todas as peças voltarem.
		await _stand(1600,190)
		for tick in 340: await get_tree().physics_frame


func _collapse() -> void:
	var bridge = room.get_node("Viaduct")
	var pieces := [3,5,6]
	var expected_frames := [24,21,18]
	_check(bridge.find_children("Slab*", "", false, false).size() == 14, "14 lajes no elevado")
	# Terminar na primeira peça para observar a queda e esperar a recomposição.
	for group in [2,1,0]:
		for index in range(pieces[group]-1,-1,-1):
			var piece = bridge.get_node("Slab%d_%d" % [group*2,index])
			await _measure_slab(piece,expected_frames[group])
	var slab = bridge.get_node("Slab0_0")
	for tick in 24: await get_tree().physics_frame
	_check(not hero.is_on_floor() and hero.position.y > 240 and slab.phase == slab.Phase.FALLING,
			"perde o apoio e cai entre os pilares")
	await _stand(1600,190)
	for tick in 300: await get_tree().physics_frame
	await _stand(slab.position.x,190)
	_check(hero.is_on_floor() and slab.phase == slab.Phase.CRACKING, "laje recomposta na volta")


func _measure_slab(piece, expected: int) -> void:
	_check(piece.phase == piece.Phase.INTACT, "%s aguarda o contato" % piece.name)
	hero.position = piece.position - Vector2(0,2)
	hero.velocity = Vector2.ZERO
	for tick in 12:
		await get_tree().physics_frame
		if piece.phase == piece.Phase.CRACKING:
			break
	var frames := 0
	var supported := true
	while piece.phase == piece.Phase.CRACKING and frames < 50:
		supported = supported and hero.is_on_floor()
		frames += 1
		await get_tree().physics_frame
	_check(supported and frames == expected and piece.phase == piece.Phase.FALLING,
			"%s mantém apoio por %d quadros após a fissura" % [piece.name,frames])


func _high_gap() -> void:
	await _stand(2164, 190)
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	var spent := false
	var restored := false
	var slide := 0
	for tick in 130:
		if tick == 17:
			Input.action_press(&"dash")
		if tick == 19:
			Input.action_release(&"dash")
			Input.action_release(&"jump")
		await get_tree().physics_frame
		spent = spent or hero.air_dashes_left == 0
		if spent and not hero.is_on_floor() and hero.is_on_wall() and hero.air_dashes_left == 1:
			restored = true
		if hero.get_node("StateMachine").current_state.name == PlayerState.WALL_SLIDE:
			slide += 1
			if slide == 5:
				Input.action_press(&"jump")
		if tick > 20 and hero.is_on_floor():
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	_check(restored, "o contato com o pilar alto recarrega o dash aéreo")
	_check(slide >= 5 and hero.is_on_floor() and absf(hero.position.y-96.)<1. and hero.position.x>2368
			and not hero.can_wall_climb(), "dash e impulso na parede sem Tigre")


func _stand(x: float,y: float) -> void:
	hero.position = Vector2(x,y)
	hero.velocity = Vector2.ZERO
	for i in 12: await get_tree().physics_frame

func _jump(foot: Vector2, direction: int) -> void:
	var x := int(foot.x)
	await _stand(x-direction*46,foot.y-2)
	var action := &"move_right" if direction==1 else &"move_left"
	Input.action_press(action)
	Input.action_press(&"jump")
	for i in 44: await get_tree().physics_frame
	Input.action_release(&"jump")
	Input.action_release(action)
	for i in 6: await get_tree().physics_frame
	_check(health.current_health==health.max_health and hero.is_on_floor() and
		(hero.position.x-x)*direction>24, "salto %d sentido %d até %s" % [x,direction,hero.position])

func _check(ok: bool, label: String) -> void:
	if not ok: failures+=1
	print("PASSOU: " if ok else "FALHOU: ",label)
