extends Node

## Teste automático da base aérea (área da Águia, room_airbase_01 a 05) e da
## porta nova nos telhados da cidade (room_city_04):
##   godot --headless --path my-hero-son res://tests/test_airbase_area.tscn
## Confere:
## - as ligações: telhados (04) -> base 01 -> 02 -> 03 -> 04 -> 05 -> arena
##   da Águia (e de volta); as saídas antigas da 04 continuam iguais; a
##   última sala tem a entrada `from_eagle`;
## - cada entrada fora das saídas da própria sala e, se não for de borda, em
##   cima de um tile; soldados em pé no chão, torres apoiadas num tile e
##   drones no ar, fora das paredes;
## - os faróis: `hangar` (entrada do hangar) e `dock` (antes da arena);
## - o vento da pista empurra o herói só na rajada;
## - o segredo do hangar: a chapa lisa só se sobe com a escalada (Forma
##   Tigre), e em cima fica a cápsula de energia;
## - as rotas: um "robô" segura as setas e aperta pulo como um jogador e
##   atravessa cada sala com a Forma base, ida e volta (sem inimigos nem
##   vento).

const CITY_04: String = "res://levels/rooms/room_city_04.tscn"
const CITY_03: String = "res://levels/rooms/room_city_03.tscn"
const CITY_05: String = "res://levels/rooms/room_city_05.tscn"
const AIRBASE_01: String = "res://levels/rooms/room_airbase_01.tscn"
const AIRBASE_02: String = "res://levels/rooms/room_airbase_02.tscn"
const AIRBASE_03: String = "res://levels/rooms/room_airbase_03.tscn"
const AIRBASE_04: String = "res://levels/rooms/room_airbase_04.tscn"
const AIRBASE_05: String = "res://levels/rooms/room_airbase_05.tscn"
## Arena da Águia (outra frente): a porta é conferida pelo caminho e pela entrada.
const EAGLE: String = "res://levels/rooms/room_boss_eagle.tscn"
const AREA: Array[String] = [AIRBASE_01, AIRBASE_02, AIRBASE_03, AIRBASE_04, AIRBASE_05]
const TIGER_FORM: FormData = preload("res://data/forms/tiger_form.tres")
## Chapa lisa do hangar (caminho opcional da escalada): chão ao lado e topo.
const PLATE_FLOOR_Y: float = 448.0
const PLATE_TOP_Y: float = 160.0
const PLATE_RIGHT_X: float = 64.0
## Quadros tentando subir a chapa sem garras (pulos e wall-jumps).
const NO_CLIMB_TRY_FRAMES: int = 240
## Quadros subindo reto antes de encostar na chapa (a ponta dela fica no alto).
const PLATE_GRAB_DELAY_FRAMES: int = 10
const TEST_SAVE_PATH: String = "user://test_airbase_area_save.json"
const WORLD_LAYER: int = 1
## Metade da largura e altura do herói (Forma base) para conferir as entradas.
const HERO_HALF_WIDTH: float = 8.0
const HERO_HEIGHT: float = 48.0
## Meia caixa (px) do drone para conferir que ele não nasce dentro da parede.
const DRONE_HALF_SIZE: Vector2 = Vector2(14, 10)
## Quadros segurando o pulo (pulo cheio) e limites de espera.
const JUMP_HOLD_FRAMES: int = 22
const RUN_TIMEOUT_FRAMES: int = 900
const LAND_TIMEOUT_FRAMES: int = 240
const SETTLE_FRAMES: int = 20
## Vento: quadros de rajada medidos e o mínimo que ela deve empurrar (px).
const WIND_TEST_FRAMES: int = 60
const WIND_MIN_PUSH: float = 30.0
## Tolerância (px) para "chegou no x" e para a altura do chão.
const ARRIVE_TOLERANCE: float = 3.0
const FLOOR_TOLERANCE: float = 1.5
## O robô olha o chão a esta distância à frente para pular buracos.
const GAP_PROBE_AHEAD: float = 12.0
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dash", &"move_up", &"move_down", &"special"]

var _failures: int = 0
var _room: Room
var _player: Player


func _ready() -> void:
	GameState.save_path = TEST_SAVE_PATH
	GameState.delete_save()
	GameState.reset()
	await _run()
	_release_all()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	_test_chain()
	await _test_rooms_sanity()
	await _test_checkpoints()
	await _test_wind()
	await _test_optional_climb()
	await _test_routes()


# ---------------------------------------------------------------------------
# Ligações
# ---------------------------------------------------------------------------
func _test_chain() -> void:
	var expected: Array = [
		[CITY_04, "DoorToAirbase", AIRBASE_01, &"from_city"],
		[CITY_04, "ExitLeft", CITY_03, &"from_city_04"],
		[CITY_04, "ExitCrater", CITY_05, &"from_city_04"],
		[AIRBASE_01, "DoorToCity", CITY_04, &"from_airbase"],
		[AIRBASE_01, "ExitRight", AIRBASE_02, &"from_airbase_01"],
		[AIRBASE_02, "ExitLeft", AIRBASE_01, &"from_airbase_02"],
		[AIRBASE_02, "ExitRight", AIRBASE_03, &"from_airbase_02"],
		[AIRBASE_03, "ExitLeft", AIRBASE_02, &"from_airbase_03"],
		[AIRBASE_03, "ExitTop", AIRBASE_04, &"from_airbase_03"],
		[AIRBASE_04, "ExitLeft", AIRBASE_03, &"from_airbase_04"],
		[AIRBASE_04, "ExitRight", AIRBASE_05, &"from_airbase_04"],
		[AIRBASE_05, "ExitLeft", AIRBASE_04, &"from_airbase_05"],
		[AIRBASE_05, "DoorToEagle", EAGLE, &"start"],
	]
	for link: Array in expected:
		var room: Node = (load(link[0]) as PackedScene).instantiate()
		var door: SceneDoor = room.get_node_or_null(NodePath(link[1])) as SceneDoor
		_check(door != null and door.target_scene == link[2] and door.target_entry == link[3],
			"%s/%s leva a %s (%s)" % [link[0].get_file(), link[1], link[2].get_file(), link[3]])
		room.free()
		_check(_has_entry(link[2], link[3]), "%s tem a entrada %s" % [link[2].get_file(), link[3]])
	_check(_has_entry(AIRBASE_05, &"from_eagle"), "a última sala da base tem a entrada from_eagle (volta da arena)")


func _has_entry(path: String, entry_id: StringName) -> bool:
	var room: Node = (load(path) as PackedScene).instantiate()
	var found: bool = false
	for node: Node in room.find_children("*", "Marker2D", true, false):
		found = found or (node is RoomEntry and (node as RoomEntry).entry_id == entry_id)
	room.free()
	return found


# ---------------------------------------------------------------------------
# Conferência de cada sala
# ---------------------------------------------------------------------------
func _test_rooms_sanity() -> void:
	for path: String in AREA + [CITY_04]:
		await _open(path, false)
		var label: String = path.get_file()
		var ground: TileMapLayer = _room.get_node("Ground") as TileMapLayer
		_check(ground.get_used_cells().size() > 100, "%s: chão de tiles" % label)
		_check(_room.camera_limits.size.x >= 640 and _room.camera_limits.size.y >= 360,
			"%s: câmera presa na sala, pelo menos 640x360" % label)
		var doors: Array[SceneDoor] = []
		for node: Node in _room.find_children("*", "SceneDoor", true, false):
			doors.append(node as SceneDoor)
		for node: Node in _room.find_children("*", "Marker2D", true, false):
			var entry: RoomEntry = node as RoomEntry
			if entry == null:
				continue
			var body: Rect2 = Rect2(entry.global_position - Vector2(HERO_HALF_WIDTH, HERO_HEIGHT),
				Vector2(HERO_HALF_WIDTH * 2.0, HERO_HEIGHT))
			var inside_door: bool = false
			for door: SceneDoor in doors:
				var area: Rect2 = Rect2(door.global_position - Vector2(door.size.x / 2.0, door.size.y), door.size)
				inside_door = inside_door or area.intersects(body)
			_check(not inside_door, "%s: entrada %s fora das saídas" % [label, entry.entry_id])
			if not entry.keep_air_motion:
				_check(_solid_below(ground, entry.global_position),
					"%s: entrada %s em cima de um tile" % [label, entry.entry_id])
		var drones: int = 0
		for child: Node in _room.get_children():
			if child is PatrolDrone:
				drones += 1
				_check(not _box_hits_tile(ground, (child as Node2D).global_position, DRONE_HALF_SIZE),
					"%s: %s no ar, fora das paredes" % [label, child.name])
		if path != CITY_04:
			_check(drones > 0, "%s: tem drone de patrulha (%d)" % [label, drones])
		await _physics_frames(SETTLE_FRAMES)
		for child: Node in _room.get_children():
			if child is SoldierWalker:
				_check((child as SoldierWalker).is_on_floor(), "%s: %s em pé no chão" % [label, child.name])
			elif child is Turret:
				_check(_solid_below(ground, (child as Node2D).global_position),
					"%s: %s apoiada num tile" % [label, child.name])
		await _close()


func _solid_below(ground: TileMapLayer, feet: Vector2) -> bool:
	var cell: Vector2i = ground.local_to_map(ground.to_local(feet + Vector2(0, 8)))
	return ground.get_cell_source_id(cell) != -1


func _box_hits_tile(ground: TileMapLayer, center: Vector2, half: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		var cell: Vector2i = ground.local_to_map(ground.to_local(center + corner * half))
		if ground.get_cell_source_id(cell) != -1:
			return true
	return false


# ---------------------------------------------------------------------------
# Faróis, vento e segredo
# ---------------------------------------------------------------------------
func _test_checkpoints() -> void:
	for pair: Array in [[AIRBASE_03, &"hangar"], [AIRBASE_05, &"dock"]]:
		GameState.reset()
		await _open(pair[0], false)
		var checkpoint: Checkpoint = _room.get_node("Checkpoint") as Checkpoint
		_check(checkpoint.entry_id == pair[1], "%s tem o farol %s" % [pair[0].get_file(), pair[1]])
		_check(_solid_below(_room.get_node("Ground") as TileMapLayer, checkpoint.global_position),
			"%s: farol apoiado no chão" % pair[0].get_file())
		_player.get_health().invulnerable = true
		_player.global_position = checkpoint.global_position
		await _physics_frames(SETTLE_FRAMES)
		_check(checkpoint.is_lit() and GameState.is_checkpoint(pair[0], pair[1]),
			"%s: o farol acende e vira o ponto de retorno" % pair[0].get_file())
		var arrival: RoomArrival = _room.get_respawn_arrival()
		_check(arrival.scene_path == pair[0] and arrival.entry_id == pair[1],
			"%s: morrer volta a este farol" % pair[0].get_file())
		await _close()
	GameState.reset()


func _test_wind() -> void:
	await _open(AIRBASE_02, true)
	var winds: Array[Node] = _room.find_children("*", "WindZone", true, false)
	_check(not winds.is_empty(), "02: a pista tem vento")
	if winds.is_empty():
		await _close()
		return
	var wind: WindZone = winds[0] as WindZone
	await _place(Vector2(800, 320))
	# rajada longa e já no meio dela
	wind.gust_time = 30.0
	wind.calm_time = 1.0
	wind.ramp_time = 0.01
	wind.active = true
	await _physics_frames(5)
	_check(wind.get_strength() > 0.99, "02: rajada no máximo")
	var x0: float = _player.global_position.x
	await _physics_frames(WIND_TEST_FRAMES)
	var pushed: float = (x0 - _player.global_position.x) * signf(-wind.force)
	_check(pushed > WIND_MIN_PUSH, "02: a rajada empurra o herói (%.0f px em %d quadros)" % [pushed, WIND_TEST_FRAMES])
	wind.active = false
	x0 = _player.global_position.x
	await _physics_frames(WIND_TEST_FRAMES)
	_check(absf(_player.global_position.x - x0) < 1.0, "02: sem rajada, o herói fica parado")
	await _close()
	for path: String in [AIRBASE_04, AIRBASE_05]:
		var room: Node = (load(path) as PackedScene).instantiate()
		_check(not room.find_children("*", "WindZone", true, false).is_empty(), "%s: tem vento" % path.get_file())
		room.free()


## Segredo do hangar: a chapa lisa presa à parede só se sobe com a escalada
## (Forma Tigre); em cima fica uma cápsula de energia.
func _test_optional_climb() -> void:
	GameState.reset()
	await _open(AIRBASE_03, true)
	var plate: SmoothWall = _room.get_node_or_null("SmoothPlate") as SmoothWall
	var capsule: HealthCapsule = _room.get_node_or_null("HealthCapsule") as HealthCapsule
	_check(plate != null and capsule != null, "03: chapa lisa com a cápsula em cima")
	if plate == null or capsule == null:
		await _close()
		return
	_check(capsule.capsule_id == &"capsule_airbase_hangar", "03: a cápsula tem id próprio")
	# Forma base: pula e tenta wall-jump na chapa, sem chegar.
	await _place(Vector2(PLATE_RIGHT_X + 9.0, PLATE_FLOOR_Y))
	var best_y: float = _player.global_position.y
	for frame: int in NO_CLIMB_TRY_FRAMES:
		Input.action_press(&"move_left")
		if frame % 30 < JUMP_HOLD_FRAMES:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		best_y = minf(best_y, _player.global_position.y)
	_release_all()
	await _wait_floor()
	_check(best_y > PLATE_TOP_Y + 40.0, "03: sem garras não se sobe a chapa lisa (pés no máximo em y %.0f)" % best_y)
	_check(is_instance_valid(capsule), "03: a cápsula continua lá")
	# Forma Tigre: pula, crava as garras e sobe até a cápsula.
	_check(_player.get_form_component().switch_to(TIGER_FORM), "troca para a Forma Tigre")
	await _place(Vector2(PLATE_RIGHT_X + 11.0, PLATE_FLOOR_Y))
	Input.action_press(&"special")
	Input.action_press(&"move_up")
	Input.action_press(&"jump")
	var climbed: bool = false
	for frame: int in RUN_TIMEOUT_FRAMES:
		if frame == PLATE_GRAB_DELAY_FRAMES:
			Input.action_press(&"move_left")
		if frame == JUMP_HOLD_FRAMES:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		climbed = climbed or _player.get_state_name() == PlayerState.WALL_CLIMB
		if not is_instance_valid(capsule) or (_player.is_on_floor() and _player.global_position.y < PLATE_TOP_Y + 1.0):
			break
	_release_all()
	await _physics_frames(SETTLE_FRAMES)
	_check(climbed, "03: a Forma Tigre crava as garras na chapa lisa")
	_check(not is_instance_valid(capsule), "03: a Forma Tigre escala e pega a cápsula lá em cima")
	await _close()
	GameState.reset()


# ---------------------------------------------------------------------------
# Rotas (robô com a Forma base)
# ---------------------------------------------------------------------------
func _test_routes() -> void:
	GameState.reset()
	# 01: portão (barreira, torre de vigia, contêineres, passarela).
	await _open(AIRBASE_01, true)
	await _place(Vector2(88, 320))
	await _run_to(1200.0)
	_check_at(1200.0, 320.0, "01: atravessa o pátio até a saída")
	await _run_to(88.0)
	_check_at(88.0, 320.0, "01: volta até a porta da cidade")
	await _close()

	# 02: pista (carrinho, defletor de jato, contêineres, barreira).
	await _open(AIRBASE_02, true)
	await _place(Vector2(56, 320))
	await _run_to(1860.0)
	_check_at(1860.0, 320.0, "02: atravessa a pista")
	await _run_to(56.0)
	_check_at(56.0, 320.0, "02: volta até a saída da esquerda")
	await _close()

	# 03: hangar, escada de passarelas até a galeria do alto.
	await _open(AIRBASE_03, true)
	await _place(Vector2(72, 448))
	await _run_to(780.0)
	await _hop(840.0)
	_check_floor(384.0, "03: passarela 1")
	var steps_x: Array[float] = [740.0, 620.0, 500.0]
	var floors: Array[float] = [320.0, 256.0, 192.0]
	for i: int in steps_x.size():
		await _run_to(steps_x[i] + 80.0)
		await _hop(steps_x[i])
		_check_floor(floors[i], "03: passarela %d" % (i + 2))
	await _hop(500.0)
	_check_floor(128.0, "03: galeria do alto")
	await _run_to(980.0)
	_check_at(980.0, 128.0, "03: chega à saída do alto")
	await _run_to(330.0, false)
	await _run_to(300.0, false)
	await _run_to(72.0, false)
	_check_at(72.0, 448.0, "03: desce de volta até a entrada")
	await _close()

	# 04: mastro, passarelas em zigue-zague até a ponte.
	await _open(AIRBASE_04, true)
	await _place(Vector2(56, 672))
	await _run_to(100.0)
	var zig: Array = [[180.0, 608.0], [232.0, 320.0, 544.0], [376.0, 460.0, 480.0], [424.0, 340.0, 416.0],
		[280.0, 190.0, 352.0], [232.0, 320.0, 288.0], [376.0, 460.0, 224.0], [520.0, 600.0, 160.0]]
	for i: int in zig.size():
		var step: Array = zig[i]
		if step.size() == 3:
			await _run_to(step[0])
		await _hop(step[step.size() - 2])
		_check_floor(step[step.size() - 1], "04: degrau %d" % (i + 1))
	await _run_to(700.0)
	_check_at(700.0, 160.0, "04: chega à ponte da doca")
	await _run_to(100.0, false)
	await _run_to(100.0, false)
	_check_at(100.0, 672.0, "04: desce de volta até o pé do mastro")
	await _close()

	# 05: doca (caixotes, posto de carga) até a porta da arena.
	await _open(AIRBASE_05, true)
	await _place(Vector2(56, 320))
	await _run_to(870.0)
	_check_at(870.0, 320.0, "05: chega à porta da arena da Águia")
	await _run_to(56.0)
	_check_at(56.0, 320.0, "05: volta até a saída da esquerda")
	await _close()


# ---------------------------------------------------------------------------
# Robô
# ---------------------------------------------------------------------------
## Abre a sala. `quiet`: sem inimigos nem vento, portas desligadas e herói intocável.
func _open(path: String, quiet: bool) -> void:
	_release_all()
	_room = (load(path) as PackedScene).instantiate() as Room
	add_child(_room)
	_player = _room.player
	if quiet:
		for child: Node in _room.get_children():
			if child is SoldierWalker or child is Turret or child is PatrolDrone:
				child.queue_free()
			elif child is SceneDoor:
				(child as SceneDoor).active = false
			elif child is WindZone:
				(child as WindZone).active = false
		_player.get_health().invulnerable = true
	await _physics_frames(2)


func _close() -> void:
	_release_all()
	_room.queue_free()
	await _physics_frames(2)


## Põe o herói em `pos` e espera ele parar no chão.
func _place(pos: Vector2, wait_floor: bool = true) -> void:
	_release_all()
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	await _physics_frames(2)
	if wait_floor:
		await _wait_floor()


## Anda até `target_x` segurando a seta; pula sozinho se der de cara numa
## parede ou (com `hop_gaps`) se o chão acabar logo à frente.
func _run_to(target_x: float, hop_gaps: bool = true) -> void:
	_release_all()
	var jump_frames: int = 0
	for frame: int in RUN_TIMEOUT_FRAMES:
		var dx: float = target_x - _player.global_position.x
		if absf(dx) <= ARRIVE_TOLERANCE:
			break
		var dir: int = 1 if dx > 0.0 else -1
		Input.action_press(&"move_right" if dir > 0 else &"move_left")
		Input.action_release(&"move_left" if dir > 0 else &"move_right")
		if jump_frames > 0:
			jump_frames -= 1
			if jump_frames == 0:
				Input.action_release(&"jump")
		elif _player.is_on_floor():
			var blocked: bool = _player.test_move(_player.global_transform, Vector2(dir * 4.0, 0.0))
			if blocked or (hop_gaps and not _floor_ahead(dir)):
				Input.action_press(&"jump")
				jump_frames = JUMP_HOLD_FRAMES
		await get_tree().physics_frame
	_release_all()
	await _wait_floor()


## Pulo cheio na hora, indo para `target_x` (solta a seta ao chegar no x).
func _hop(target_x: float) -> void:
	_release_all()
	Input.action_press(&"jump")
	for frame: int in RUN_TIMEOUT_FRAMES:
		if frame == JUMP_HOLD_FRAMES:
			Input.action_release(&"jump")
		var dx: float = target_x - _player.global_position.x
		if absf(dx) <= ARRIVE_TOLERANCE:
			Input.action_release(&"move_left")
			Input.action_release(&"move_right")
		else:
			Input.action_press(&"move_right" if dx > 0.0 else &"move_left")
			Input.action_release(&"move_left" if dx > 0.0 else &"move_right")
		await get_tree().physics_frame
		if frame > 2 and _player.is_on_floor() and absf(target_x - _player.global_position.x) <= ARRIVE_TOLERANCE * 4.0:
			break
	_release_all()
	await _wait_floor()


func _floor_ahead(dir: int) -> bool:
	var from: Vector2 = _player.global_position + Vector2(dir * GAP_PROBE_AHEAD, -2.0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 22), WORLD_LAYER)
	return not _player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _wait_floor() -> void:
	for frame: int in LAND_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		if _player.is_on_floor() and absf(_player.velocity.y) < 1.0:
			return


func _release_all() -> void:
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)


func _check_floor(floor_y: float, label: String) -> void:
	var pos: Vector2 = _player.global_position
	_check(_player.is_on_floor() and absf(pos.y - floor_y) <= FLOOR_TOLERANCE,
		"%s (y %.0f, esperado %.0f; x %.0f)" % [label, pos.y, floor_y, pos.x])


func _check_at(x: float, floor_y: float, label: String) -> void:
	var pos: Vector2 = _player.global_position
	_check(_player.is_on_floor() and absf(pos.y - floor_y) <= FLOOR_TOLERANCE
		and absf(pos.x - x) <= ARRIVE_TOLERANCE * 2.0,
		"%s (%.0f, %.0f)" % [label, pos.x, pos.y])


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASSOU: " + label)
	else:
		_failures += 1
		print("FALHOU: " + label)
