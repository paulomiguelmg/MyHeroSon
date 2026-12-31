extends Node

const HQ := preload("res://levels/rooms/room_hq.tscn")
const CITY := "res://levels/rooms/room_city_01.tscn"
const CASINO := "res://levels/rooms/room_jungle_01.tscn"
var _failures := 0


func _ready() -> void:
	GameState.save_path = "user://test_hq_save.json"
	var legacy := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"version": 1, "checkpoint_scene": CITY, "checkpoint_entry": "middle"}))
	legacy.close()
	_check(GameState.load_game() and GameState.buster_mode == GameState.BusterMode.STANDARD, "save anterior sem equipamento")
	GameState.new_game(CITY)
	GameState.equip_buster(GameState.BusterMode.BURST)
	_check(GameState.load_game() and GameState.is_checkpoint(CITY, &"middle"), "sem sobrescrever o save antes do primeiro farol")
	GameState.new_game(CITY)
	GameState.set_checkpoint(CITY, &"middle", &"base")
	var room := HQ.instantiate() as Headquarters
	# Só o executor do teste continua processando durante a pausa.
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	await _frames(12)
	var panel: StationPanel = room.get_node("Stations")
	var pause: PauseMenu = room.get_node("Hud/PauseMenu")
	var target: TrainingTarget = room.get_node("Target")
	var gun: BusterComponent = room.get_node("Player/Buster")
	_check(room.player.is_on_floor(), "piso")
	_check(GameState.is_checkpoint(CITY, &"middle"), "a entrada preserva o farol")
	var father: HQScientist = room.get_node("Father")
	var mother: HQScientist = room.get_node("Mother")
	var dog: HQNinjaDog = room.get_node("NinjaDog")
	await _check_activity(father, mother, dog)
	var poses := [father.frame, mother.frame, dog.frame, dog.position]
	pause.open()
	await _frames(45)
	_check(poses == [father.frame, mother.frame, dog.frame, dog.position], "pausa congela a família")
	var pause_panel: Control = pause.get_node("Center/Panel")
	print("Pause ", pause_panel.size)
	_check(pause_panel.size.y <= 360, "pausa cabe na tela")
	await _press(&"pause")
	await _frames(12)
	room.player.position.x = dog.position.x
	await _frames(54)
	_check(absf(dog.position.x - room.player.position.x) > 35.0, "cão abre espaço para Miguel")
	room.player.position.x = 97
	await _frames(42)
	_check(father.frame == 0, "pai para o ajuste para receber Miguel")
	_check(panel.prompt.visible, "bancada ao alcance")
	await _press(&"move_up")
	_check(panel.overlay.visible and get_tree().paused, "abrir oficina")
	_check((get_viewport().gui_get_focus_owner() as Button).text.contains("Padrão"), "primeira opção")
	await _press(&"move_down")
	await _press(&"jump")
	await _frames(4)
	_check(not panel.overlay.visible and not get_tree().paused, "voltar ao jogo")
	_check(gun.get_data().max_small_shots == 2 and is_equal_approx(gun.get_data().charge_level_2_time, .9), "carga rápida")
	_check(GameState.load_game() and GameState.buster_mode == GameState.BusterMode.QUICK_CHARGE, "recupera ajuste")
	_check(GameState.is_checkpoint(CITY, &"middle"), "a oficina não muda o farol")
	room.player.position.x = 430
	room.player.set_facing(1)
	await _frames(8)
	await _press(&"shoot")
	await _frames(33)
	_check(target.hits == 1 and target.damage == 1, "projétil real")
	room.player.position.x = 522
	await _frames(3)
	await _press(&"melee")
	await _frames(27)
	_check(target.hits > 1 and target.damage > 1, "golpe real")
	var best := target.best
	await _frames(158)
	_check(dog.position.x <= HQNinjaDog.RIGHT_LIMIT and dog.position.x > 430.0, "cão acompanha sem ocupar o alvo")
	await _press(&"shoot")
	await _frames(15)
	_check(target.hits == 1 and target.best == best, "reinício da sequência e recorde")
	room.player.position.x = 305
	await _frames(42)
	_check(mother.frame == 0, "mãe baixa o tablet para receber Miguel")
	await _press(&"move_up")
	_check(panel.overlay.visible and room._destinations.size() == 2, "mapa não libera áreas inéditas")
	await _press(&"pause")
	await _frames(6)
	_check(not pause.visible and not get_tree().paused, "cancelar sem empilhar a pausa")
	await _press(&"move_up")
	await _press(&"move_down")
	await _press(&"move_down")
	await _press(&"jump")
	await _frames(8)
	_check(target._armed and is_zero_approx(target._clock), "desafio espera o primeiro acerto")
	await _press(&"shoot")
	await _frames(47)
	_check(target._clock > 0.0 and target._score == 1, "primeiro tiro inicia o desafio")
	target._clock = .02
	await _frames(4)
	_check(target._result_time > 0.0, "fim do desafio")
	GameState.mark_room_visited(CASINO)
	for route: Array in Headquarters.ROUTES:
		GameState.mark_room_visited("res://levels/rooms/room_%s_01.tscn" % route[1])
	await _press(&"move_up")
	_check(room._destinations.size() == 7 and room._destinations[2].scene_path == CASINO, "destinos visitados")
	if panel.center.get_child_count():
		var card: Control = panel.center.get_child(0)
		_check(card.size.y <= 360 and card.size.x <= 640, "mapa cabe na tela")
		print("Map ", card.size)
	for dest: RoomArrival in room._destinations:
		var pack := load(dest.scene_path) as PackedScene
		var destination := pack.instantiate() as Room
		var found := false
		for node: Node in destination.find_children("*", "Checkpoint", true, false):
			if (node as Checkpoint).entry_id == dest.entry_id:
				found = true
		for node: Node in destination.find_children("*", "RoomEntry", true, false):
			if (node as RoomEntry).entry_id == dest.entry_id:
				found = true
		_check(found, "entrada " + dest.scene_path)
		destination.free()
	panel.close()
	await _frames(10)
	const GARAGE := "res://levels/rooms/room_police_05.tscn"
	_check(GameState.continue_game() == CITY, "QG: reabre a sessão de campanha")
	GameState.set_checkpoint(GARAGE, &"garage", &"base")
	GameState.rescue_hostage(&"hostage_facade")
	await _press(&"move_up")
	_check(room._destinations[0].scene_path == GARAGE and room._destinations[0].entry_id == &"garage",
		"QG: retomar leva ao farol anterior à dupla")
	panel.close()
	await _frames(10)
	_check(GameState.load_game() and GameState.rescued_hostage_count() == 1,
		"QG: mantém o apoio após recarregar")
	room.queue_free()
	await _frames(5)
	await _check_field_support()
	GameState.delete_save()
	TestExit.finish(get_tree(), _failures)


func _check_field_support() -> void:
	GameState.reset()
	for route: Array in Headquarters.ROUTES:
		var path := "res://levels/rooms/room_%s_01.tscn" % route[1]
		var arrival := RoomArrival.to_entry(path, route[2])
		arrival.from_hq = true
		arrival.hq_kit_available = true
		var area := _open_area(arrival)
		await _frames(32)
		var radio: FieldSupport = area.get_node("Hud/FieldSupport")
		_check(radio.visible and radio._sender.text.contains("MÃE"), "orientação " + path)
		_check(radio._line.text == FieldSupport.BRIEFINGS[path.get_file().get_basename()], "dica da região")
		_check(get_viewport().get_visible_rect().encloses(radio.get_rect()), "rádio dentro da tela")
		_check(area.player.hq_kit_available and not area.has_node("HealthDrop"), "reserva com vida cheia")
		area.queue_free()
		await _frames(2)

	var start := RoomArrival.to_entry(CITY, &"start")
	start.hq_kit_available = true
	var city := _open_area(start)
	var hero := city.player
	var hp := hero.get_health()
	hp.set_current(6)
	await _frames(30)
	_check(not city.get_node("Hud/FieldSupport").visible, "porta sem repetir a orientação")
	_check(RoomArrival.from_player(hero, CASINO, &"from_city_06").hq_kit_available, "porta mantém a reserva")
	_check(not city.get_respawn_arrival().hq_kit_available, "recomeçar não recarrega a entrega")
	get_tree().paused = true
	hp.set_current(5)
	await _frames(10)
	_check(hero.hq_kit_available and not city.has_node("HealthDrop"), "não entrega durante a pausa")
	get_tree().paused = false
	await _frames(36)
	var drop := city.get_node_or_null("HealthDrop") as HealthDrop
	_check(drop != null and drop.is_landed() and hp.current_health == 5, "cura pousa sem curar à distância")
	_check(city.get_node("Hud/FieldSupport")._sender.text.contains("PAI"), "pai confirma o envio")
	if drop:
		hero.position.x = drop.position.x
		await _frames(5)
		_check(hp.current_health == 9 and not city.has_node("HealthDrop"), "recolher cura quatro pontos")
	hp.set_current(4)
	await _frames(45)
	_check(not city.has_node("HealthDrop") and not hero.hq_kit_available, "sem segunda entrega")
	_check(not RoomArrival.from_player(hero, CASINO, &"from_city_06").hq_kit_available, "porta não recarrega")
	city.queue_free()
	await _frames(2)
	var boss := RoomArrival.to_entry("res://levels/rooms/room_boss_tiger.tscn", &"start")
	boss.hq_kit_available = true
	var arena := _open_area(boss)
	_check(not arena.player.hq_kit_available and not arena.has_node("Hud/FieldSupport"), "arena sem apoio")
	arena.queue_free()
	await _frames(3)


func _open_area(arrival: RoomArrival) -> Room:
	GameState.pending_arrival = arrival
	var area := (load(arrival.scene_path) as PackedScene).instantiate() as Room
	area.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(area)
	return area


func _check_activity(father: HQScientist, mother: HQScientist, dog: HQNinjaDog) -> void:
	var workshop := {}
	var comms := {}
	var companion := {}
	var crossed := false
	var greeted := false
	for i in 450:
		workshop[father.frame] = true
		comms[mother.frame] = true
		companion[dog.frame] = true
		if dog.state == HQNinjaDog.DogState.GREET and dog.frame == 2:
			greeted = true
		if dog.position.x < dog.hero.position.x:
			crossed = true
		await get_tree().physics_frame
	_check(workshop.size() == 8 and comms.size() == 8, "ciclos completos da oficina e do mapa")
	_check(companion.size() == 12 and crossed and greeted, "cão corre, dá a pata e troca de lado")


func _check(ok: bool, caption: String) -> void:
	if not ok:
		print("FALHOU ", caption)
		_failures += 1


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(3)
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)
	await _frames(3)


func _frames(total: int) -> void:
	for i in total:
		await get_tree().physics_frame
