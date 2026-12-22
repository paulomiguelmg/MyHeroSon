extends Node
## Percorre cada foco nos dois sentidos com a velocidade da Forma Base.
var failures := 0
var room = preload("res://levels/rooms/room_city_01.tscn").instantiate()
var hero: Player
var health: HealthComponent

func _ready() -> void:
	GameState.save_path = "user://rua_fogo_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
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
	await _stand(720,372)
	_check(absf(hero.position.y-382.)<1., "apoio na cratera")
	for direction in [1, -1]:
		await _viaduct(direction)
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


func _collapse() -> void:
	var bridge = room.get_node("Viaduct")
	var slab = bridge.get_node("Slab0_1")
	_check(bridge.find_children("Slab*", "", false, false).size() == 14, "14 lajes no elevado")
	# Medir do contato até a perda da colisão. Não depender da cor do aviso.
	for sample in [["Slab4_2", 33], ["Slab2_2", 38], ["Slab0_1", 44]]:
		var piece = bridge.get_node(sample[0])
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
		_check(supported and absi(frames - int(sample[1])) <= 1 and piece.phase == piece.Phase.FALLING,
				"%s mantém apoio por %d quadros após a fissura" % [piece.name,frames])
	for tick in 24: await get_tree().physics_frame
	_check(not hero.is_on_floor() and hero.position.y > 240 and slab.phase == slab.Phase.FALLING,
			"perde o apoio e cai entre os pilares")
	await _stand(1600,190)
	for tick in 300: await get_tree().physics_frame
	await _stand(1848,190)
	_check(hero.is_on_floor() and slab.phase == slab.Phase.CRACKING, "laje recomposta na volta")


func _high_gap() -> void:
	await _stand(2180, 190)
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
	_check(slide >= 5 and hero.is_on_floor() and absf(hero.position.y-96.)<1. and hero.position.x>2352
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
