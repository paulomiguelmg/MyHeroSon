extends Node

## Teste automático da Mina (área do Rinoceronte, room_mine_01 a 05) e da
## entrada nova na passagem subterrânea (room_city_05):
##   godot --headless --path my-hero-son res://tests/test_mine_area.tscn
## Confere:
## - as ligações: 05 (poço no chão) -> mina 01 -> 02 -> 03 -> 04 -> 05 ->
##   arena do Rinoceronte (e de volta); o caminho antigo 04 -> 05 -> 06 da
##   cidade continua igual; a última sala tem a entrada `from_rhino`;
## - cada entrada fora das saídas da própria sala e, se não for de borda, em
##   cima de um tile; inimigos em pé no chão;
## - os faróis: `lift` (fundo do poço do elevador) e `depot` (antes da arena);
## - as paredes de rocha rachada ficam fora do caminho principal (acima dele)
##   e pedem a tag `break_blocks`;
## - o poço da cidade: quem cai nele entra na saída para a mina, e dá para
##   pular por cima dele;
## - as rotas: um "robô" segura as setas e aperta pulo como um jogador e
##   atravessa cada sala com a Forma base, ida e volta (sem inimigos); no poço
##   de carga, desce caindo e volta de elevador.

const CITY_04: String = "res://levels/rooms/room_city_04.tscn"
const CITY_05: String = "res://levels/rooms/room_city_05.tscn"
const CITY_06: String = "res://levels/rooms/room_city_06.tscn"
const MINE_01: String = "res://levels/rooms/room_mine_01.tscn"
const MINE_02: String = "res://levels/rooms/room_mine_02.tscn"
const MINE_03: String = "res://levels/rooms/room_mine_03.tscn"
const MINE_04: String = "res://levels/rooms/room_mine_04.tscn"
const MINE_05: String = "res://levels/rooms/room_mine_05.tscn"
## Arena do Rinoceronte (outra frente): a porta é conferida pelo caminho e,
## se a cena já existir, pela entrada.
const RHINO: String = "res://levels/rooms/room_boss_rhino.tscn"
const AREA: Array[String] = [MINE_01, MINE_02, MINE_03, MINE_04, MINE_05]
## Chão do caminho principal de cada sala com rocha rachada (y dos pés).
const MAIN_FLOOR_Y: Dictionary = {MINE_02: 336.0, MINE_04: 352.0}
## Os blocos rachados ficam pelo menos esta altura (px) acima desse chão.
const BLOCK_MIN_HEIGHT: float = 64.0
## Poço da cidade: x do meio, chão da rua e fundo do poço.
const PIT_X: float = 376.0
const STREET_Y: float = 272.0
const TEST_SAVE_PATH: String = "user://test_mine_area_save.json"
const WORLD_LAYER: int = 1
## Metade da largura e altura do herói (Forma base) para conferir as entradas.
const HERO_HALF_WIDTH: float = 8.0
const HERO_HEIGHT: float = 48.0
## Quadros segurando o pulo (pulo cheio) e limites de espera.
const JUMP_HOLD_FRAMES: int = 22
const RUN_TIMEOUT_FRAMES: int = 900
const LAND_TIMEOUT_FRAMES: int = 180
const SETTLE_FRAMES: int = 20
## Espera máxima (quadros) pelo elevador numa parada.
const ELEVATOR_TIMEOUT_FRAMES: int = 1800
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
	_test_blocks()
	await _test_rooms_sanity()
	await _test_checkpoints()
	await _test_city_pit()
	await _test_routes()


# ---------------------------------------------------------------------------
# Ligações
# ---------------------------------------------------------------------------
func _test_chain() -> void:
	var expected: Array = [
		[CITY_05, "ExitMine", MINE_01, &"from_city_05"],
		[CITY_05, "DoorToCity04", CITY_04, &"from_city_05"],
		[CITY_05, "DoorToCity06", CITY_06, &"from_city_05"],
		[MINE_01, "DoorToCity05", CITY_05, &"from_mine_01"],
		[MINE_01, "ExitRight", MINE_02, &"from_mine_01"],
		[MINE_02, "ExitLeft", MINE_01, &"from_mine_02"],
		[MINE_02, "ExitRight", MINE_03, &"from_mine_02"],
		[MINE_03, "ExitLeft", MINE_02, &"from_mine_03"],
		[MINE_03, "ExitRight", MINE_04, &"from_mine_03"],
		[MINE_04, "ExitLeft", MINE_03, &"from_mine_04"],
		[MINE_04, "ExitRight", MINE_05, &"from_mine_04"],
		[MINE_05, "ExitLeft", MINE_04, &"from_mine_05"],
		[MINE_05, "DoorToRhino", RHINO, &"start"],
	]
	for link: Array in expected:
		var room: Node = (load(link[0]) as PackedScene).instantiate()
		var door: SceneDoor = room.get_node_or_null(NodePath(link[1])) as SceneDoor
		_check(door != null and door.target_scene == link[2] and door.target_entry == link[3],
			"%s/%s leva a %s (%s)" % [link[0].get_file(), link[1], link[2].get_file(), link[3]])
		room.free()
		# A entrada do outro lado existe (a arena só se a cena já existir).
		if link[2] == RHINO and not ResourceLoader.exists(RHINO):
			print("PULOU: %s ainda não existe (outra frente)" % RHINO.get_file())
			continue
		_check(_has_entry(link[2], link[3]), "%s tem a entrada %s" % [link[2].get_file(), link[3]])
	_check(_has_entry(MINE_05, &"from_rhino"), "a última sala da mina tem a entrada from_rhino (volta da arena)")


func _has_entry(path: String, entry_id: StringName) -> bool:
	var room: Node = (load(path) as PackedScene).instantiate()
	var found: bool = false
	for node: Node in room.find_children("*", "Marker2D", true, false):
		found = found or (node is RoomEntry and (node as RoomEntry).entry_id == entry_id)
	for node: Node in room.find_children("*", "Checkpoint", true, false):
		found = found or (node as Checkpoint).entry_id == entry_id
	room.free()
	return found


## Rocha rachada só em caminho opcional: acima do chão principal e pedindo
## a habilidade de quebrar.
func _test_blocks() -> void:
	var total: int = 0
	for path: String in AREA:
		var room: Node = (load(path) as PackedScene).instantiate()
		for node: Node in room.find_children("*", "BreakableBlock", true, false):
			var block: BreakableBlock = node as BreakableBlock
			total += 1
			_check(block.required_ability == &"break_blocks",
				"%s/%s pede a tag break_blocks" % [path.get_file(), block.name])
			var bottom: float = block.position.y + block.block_size.y
			_check(MAIN_FLOOR_Y.has(path) and bottom <= MAIN_FLOOR_Y[path] - BLOCK_MIN_HEIGHT,
				"%s/%s fica acima do caminho principal (base em y %.0f)" % [path.get_file(), block.name, bottom])
		room.free()
	_check(total >= 2, "a mina tem paredes de rocha rachada para depois (%d)" % total)


# ---------------------------------------------------------------------------
# Conferência de cada sala
# ---------------------------------------------------------------------------
func _test_rooms_sanity() -> void:
	for path: String in AREA + [CITY_05]:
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
		await _physics_frames(SETTLE_FRAMES)
		for child: Node in _room.get_children():
			if child is MineMiner or child is MineDigger or child is SoldierWalker:
				_check((child as CharacterBody2D).is_on_floor(), "%s: %s em pé no chão" % [label, child.name])
		await _close()


func _solid_below(ground: TileMapLayer, feet: Vector2) -> bool:
	var cell: Vector2i = ground.local_to_map(ground.to_local(feet + Vector2(0, 8)))
	return ground.get_cell_source_id(cell) != -1


# ---------------------------------------------------------------------------
# Faróis e poço da cidade
# ---------------------------------------------------------------------------
func _test_checkpoints() -> void:
	for pair: Array in [[MINE_03, &"lift"], [MINE_05, &"depot"]]:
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


## Cair no poço leva à saída da mina; pulando, passa-se por cima.
func _test_city_pit() -> void:
	await _open(CITY_05, true)
	var exit: SceneDoor = _room.get_node("ExitMine") as SceneDoor
	var area: Rect2 = Rect2(exit.global_position - Vector2(exit.size.x / 2.0, exit.size.y), exit.size)
	await _place(Vector2(PIT_X - 60.0, STREET_Y))
	await _run_to(PIT_X, false)
	_check(area.has_point(_player.global_position + Vector2(0, -2)),
		"05: quem cai no poço entra na saída para a mina (%s)" % _player.global_position)
	await _place(Vector2(PIT_X - 60.0, STREET_Y))
	await _run_to(PIT_X + 80.0)
	_check_at(PIT_X + 80.0, STREET_Y, "05: pulando, passa por cima do poço")
	await _run_to(PIT_X - 60.0)
	_check_at(PIT_X - 60.0, STREET_Y, "05: e pula de volta")
	await _close()


# ---------------------------------------------------------------------------
# Rotas (robô com a Forma base)
# ---------------------------------------------------------------------------
func _test_routes() -> void:
	GameState.reset()
	# 01: galeria de entrada (monte de minério, buraco, andaime por cima).
	await _open(MINE_01, true)
	await _place(Vector2(88, 352))
	await _run_to(1100.0)
	_check_at(1100.0, 352.0, "01: atravessa a galeria até a saída")
	await _run_to(88.0)
	_check_at(88.0, 352.0, "01: volta até o pé do poço (porta da cidade)")
	await _close()

	# 02: galeria dos trilhos (teto baixo, minério, buraco).
	await _open(MINE_02, true)
	await _place(Vector2(56, 336))
	await _run_to(1420.0)
	_check_at(1420.0, 336.0, "02: atravessa a galeria dos trilhos")
	await _run_to(56.0)
	_check_at(56.0, 336.0, "02: volta até a saída da esquerda")
	await _close()

	# 03: desce o poço caindo; volta de elevador.
	await _open(MINE_03, true)
	var lift: MineElevator = _room.get_node("Elevator") as MineElevator
	await _place(Vector2(60, 192))
	await _run_to(330.0, false)
	_check_floor(704.0, "03: cai pelo poço até o fundo")
	await _run_to(600.0)
	_check_at(600.0, 704.0, "03: chega ao corredor do salão de extração")
	await _run_to(310.0)
	var frames: int = 0
	while not lift.is_waiting_at_bottom() and frames < ELEVATOR_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
	_check(lift.is_waiting_at_bottom(), "03: o elevador desce sozinho até o fundo")
	await _run_to(lift.global_position.x)
	frames = 0
	while not lift.is_waiting_at_top() and frames < ELEVATOR_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
	await _physics_frames(2)
	_check_floor(192.0, "03: o elevador leva o herói até o patamar de cima")
	await _run_to(60.0)
	_check_at(60.0, 192.0, "03: sai do elevador para a galeria de cima")
	await _close()

	# 04: salão de extração (andaimes por cima, chão livre sem as escavadeiras).
	await _open(MINE_04, true)
	await _place(Vector2(56, 352))
	await _run_to(1600.0)
	_check_at(1600.0, 352.0, "04: atravessa o salão de extração")
	await _run_to(56.0)
	_check_at(56.0, 352.0, "04: volta até o poço")
	await _close()

	# 05: depósito (plataforma de carga), até a porta da arena.
	await _open(MINE_05, true)
	await _place(Vector2(40, 320))
	await _run_to(760.0)
	_check_at(760.0, 320.0, "05: chega à porta da arena do Rinoceronte")
	await _run_to(40.0)
	_check_at(40.0, 320.0, "05: volta até a saída da esquerda")
	await _close()


# Robô
# ---------------------------------------------------------------------------
## Abre a sala. `quiet`: sem inimigos, portas desligadas e herói intocável.
func _open(path: String, quiet: bool) -> void:
	_release_all()
	_room = (load(path) as PackedScene).instantiate() as Room
	add_child(_room)
	_player = _room.player
	if quiet:
		for child: Node in _room.get_children():
			if child is SoldierWalker or child is Turret or child is MineMiner or child is MineDigger:
				child.queue_free()
			elif child is SceneDoor:
				(child as SceneDoor).active = false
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
