extends Node

## Portas físicas, derrota durante o aviso do 777 e retorno pela Torre.
## Usa save separado. A luta do Tigre é exercitada em test_boss_tiger.
const CITY := "res://levels/rooms/room_city_06.tscn"
const RECEPTION := "res://levels/rooms/room_jungle_01.tscn"
const HALL := "res://levels/rooms/room_jungle_02.tscn"
const VAULT := "res://levels/rooms/room_jungle_05.tscn"
const SANCTUARY := "res://levels/rooms/room_boss_tiger.tscn"
const TOWER := "res://levels/rooms/room_tower_01.tscn"
const TIGER := preload("res://data/forms/tiger_form.tres")
const LEFT := &"move_left"
const RIGHT := &"move_right"

var _room: Room
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	GameState.save_path = "user://test_casino_doors_%d.json" % OS.get_process_id()
	GameState.reset()
	GameState.autosave_enabled = true
	for action: StringName in InputMap.get_actions():
		InputMap.action_erase_events(action)
	await _round_trip()
	await _death()
	await _return_via_tower()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	await TestExit.finish(get_tree(), _failures)


func _load_room(path: String, entry: StringName) -> void:
	GameState.pending_arrival = RoomArrival.to_entry(path, entry)
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	_room = get_tree().current_scene as Room
	await _wait(4)


func _round_trip() -> void:
	await _load_room(CITY, &"from_jungle_01")
	_room.player.get_health().set_current(9)
	if not await _walk(LEFT, RECEPTION, &"from_city_06"):
		return
	_check(_room.player.get_health().current_health == 9 and _room.player.form.id == &"base",
			"JR-01 preserva a vida e a Forma ao entrar na Recepção")
	if await _walk(LEFT, CITY, &"from_jungle_01"):
		_check(_room.player.get_health().current_health == 9, "JR-01 volta sem dano para a Cidade")


func _death() -> void:
	await _load_room(HALL, &"hollow")
	var hero := _room.player
	_check(GameState.is_checkpoint(HALL, &"hollow"), "JR-08 farol do Salão ativo")
	var machine := _room.get_node("JackpotFinal")
	hero.position = machine.position - Vector2(135, 0)
	(hero.get_node("Camera2D") as PlayerCamera).snap_to_player()
	for tick in 90:
		if machine.state == machine.Roll.ARMED:
			break
		await _wait(1)
	_check(machine.state == machine.Roll.ARMED, "JR-08 preparou o 777 antes de morrer")
	var last_room := _room.get_instance_id()
	hero.get_health().take_damage(99, machine.position)
	if not await _arrive(last_room, HALL, &"hollow", 210):
		return
	await _wait(83)
	var hp := _room.player.get_health()
	_check(hp.current_health == hp.max_health and _room.get_node("JackpotFinal").rolls == 0 \
			and not get_tree().has_group(&"casino_countdown"), "JR-08 respawn sem contagem ou dano antigo")


func _return_via_tower() -> void:
	await _load_room(SANCTUARY, &"start")
	var arena := _room as BossArena
	for tick in 420:
		if not arena.boss.health.invulnerable:
			break
		await _wait(1)
	# Isole a persistência da vitória, sem simular a habilidade do jogador.
	arena.boss.health.take_damage(arena.boss.health.max_health, arena.player.position)
	for tick in 240:
		if arena.exit_door.active:
			break
		await _wait(1)
	_check(arena.exit_door.active and GameState.is_form_unlocked(TIGER), "JR-15 vitória libera a Torre e a Forma Tigre")
	if not await _walk(RIGHT, TOWER, &"from_tiger"):
		return
	if not await _walk(LEFT, SANCTUARY, &"from_giraffe"):
		return
	_check(not is_instance_valid((_room as BossArena).boss) and _room.get_node("DoorToJungle").active,
			"JR-15 voltar da Torre mantém o Santuário aberto")
	if await _walk(LEFT, VAULT, &"from_tiger"):
		_check(GameState.load_game() and GameState.is_boss_defeated(&"tiger") and GameState.is_form_unlocked(TIGER),
				"JR-15 o save conserva vitória e recompensa após voltar ao Cofre")


func _walk(action: StringName, path: String, entry: StringName) -> bool:
	var last_room := _room.get_instance_id()
	Input.action_press(action)
	for tick in 450:
		await _wait(1)
		if RoomTransition.is_active() or not is_instance_valid(_room):
			break
	Input.action_release(action)
	return await _arrive(last_room, path, entry, 80)


func _arrive(last_room: int, path: String, entry: StringName, timeout: int) -> bool:
	for tick in timeout:
		await _wait(1)
		var scene := get_tree().current_scene
		if not scene or scene.get_instance_id() == last_room or RoomTransition.is_active():
			continue
		_room = scene as Room
		var landing := _room.find_entry(entry)
		if _room.scene_file_path != path or not landing:
			break
		# Atravessando a área da porta durante a chegada, voltaria automaticamente.
		await _wait(8)
		var safe := is_instance_valid(_room) and not RoomTransition.is_active() \
				and _room.player.position.distance_to(landing.global_position) < 12.0
		_check(safe, "chegada segura em %s (%s)" % [path.get_file(), entry])
		return safe
	_check(false, "chegada a %s (%s)" % [path.get_file(), entry])
	return false


func _wait(ticks: int) -> void:
	for tick in ticks:
		await get_tree().physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
	print("PASSOU: " if ok else "FALHOU: ", message)
