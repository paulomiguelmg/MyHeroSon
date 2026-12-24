extends Node

## Teste automático da selva (cidade tomada pela selva, room_jungle_01 a 05):
##   godot --headless --path my-hero-son res://tests/test_jungle_area.tscn
## Confere:
## - a ordem das portas: prédio da arena (room_city_06) -> 01 -> 02 -> 03 ->
##   04 -> 05 -> Tigre, e de volta;
## - cada entrada fica fora das saídas da própria sala e, se não for de
##   borda, em cima de um tile; inimigos em pé no chão ou apoiados;
## - os faróis: `hollow` (meio da área, no Salão de Apostas), `clearing`
##   (entrada da clareira, antes da Planta-mãe) e `gate` (antes
##   da arena);
## - a clareira (04) é larga e plana (lugar da luta da Planta-mãe; os
##   galhos, de mão única, não contam como obstáculo);
## - os galhos são de mão única (sobe-se por baixo, pisa-se por cima);
## - as rotas: um "robô" segura as setas e aperta pulo como um jogador e
##   atravessa cada sala com a Forma base, ida e volta (sem inimigos).

const ROOM_06: String = "res://levels/rooms/room_city_06.tscn"
const JUNGLE_01: String = "res://levels/rooms/room_jungle_01.tscn"
const JUNGLE_02: String = "res://levels/rooms/room_jungle_02.tscn"
const JUNGLE_03: String = "res://levels/rooms/room_jungle_03.tscn"
const JUNGLE_04: String = "res://levels/rooms/room_jungle_04.tscn"
const JUNGLE_05: String = "res://levels/rooms/room_jungle_05.tscn"
const TIGER: String = "res://levels/rooms/room_boss_tiger.tscn"
const AREA: Array[String] = [JUNGLE_01, JUNGLE_02, JUNGLE_03, JUNGLE_04, JUNGLE_05]
const TIGER_FORM: FormData = preload("res://data/forms/tiger_form.tres")
## Saliência da clareira (só escalando a parede lisa) e o galho ao lado.
const LEDGE_Y: float = 112.0
const LEDGE_BRANCH_POS: Vector2 = Vector2(156, 208)
const NO_CLIMB_TRY_FRAMES: int = 240
const TEST_SAVE_PATH: String = "user://test_jungle_area_save.json"
const WORLD_LAYER: int = 1
## Linha do galho no atlas do jungle_tileset (gen_jungle_sprites.py).
const BRANCH_ATLAS_ROW: int = 9
## Clareira: largura mínima do chão plano e livre (px).
const CLEARING_MIN_WIDTH: float = 640.0
const CLEARING_FLOOR_Y: float = 272.0
## Metade da largura e altura do herói (Forma base) para conferir as entradas.
const HERO_HALF_WIDTH: float = 8.0
const HERO_HEIGHT: float = 48.0
## Quadros segurando o pulo (pulo cheio) e limites de espera.
const JUMP_HOLD_FRAMES: int = 22
const RUN_TIMEOUT_FRAMES: int = 900
const LAND_TIMEOUT_FRAMES: int = 180
const SETTLE_FRAMES: int = 20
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
	await _test_clearing()
	await _test_one_way_branch()
	await _test_ledge_climb()
	await _test_routes()


# ---------------------------------------------------------------------------
# Ligações
# ---------------------------------------------------------------------------
func _test_chain() -> void:
	var expected: Array = [
		[ROOM_06, "DoorToJungle", JUNGLE_01, &"from_city_06"],
		[JUNGLE_01, "DoorToCity06", ROOM_06, &"from_jungle_01"],
		[JUNGLE_01, "ExitRight", JUNGLE_02, &"from_jungle_01"],
		[JUNGLE_02, "ExitLeft", JUNGLE_01, &"from_jungle_02"],
		[JUNGLE_02, "ExitTop", JUNGLE_03, &"from_jungle_02"],
		[JUNGLE_03, "ExitLeft", JUNGLE_02, &"from_jungle_03"],
		[JUNGLE_03, "ExitRight", JUNGLE_04, &"from_jungle_03"],
		[JUNGLE_04, "ExitLeft", JUNGLE_03, &"from_jungle_04"],
		[JUNGLE_04, "ExitRight", JUNGLE_05, &"from_jungle_04"],
		[JUNGLE_05, "ExitLeft", JUNGLE_04, &"from_jungle_05"],
		[JUNGLE_05, "DoorToTiger", TIGER, &"start"],
		[TIGER, "DoorToJungle", JUNGLE_05, &"from_tiger"],
	]
	for link: Array in expected:
		var room: Node = (load(link[0]) as PackedScene).instantiate()
		var door: SceneDoor = room.get_node_or_null(NodePath(link[1])) as SceneDoor
		_check(door != null and door.target_scene == link[2] and door.target_entry == link[3],
			"%s/%s leva a %s (%s)" % [link[0].get_file(), link[1], link[2].get_file(), link[3]])
		room.free()


# ---------------------------------------------------------------------------
# Conferência de cada sala
# ---------------------------------------------------------------------------
func _test_rooms_sanity() -> void:
	for path: String in AREA:
		await _open(path, false)
		var label: String = path.get_file()
		var ground: TileMapLayer = _room.get_node("Ground") as TileMapLayer
		_check(ground.get_used_cells().size() > 100, "%s: chão de tiles" % label)
		_check(ground.tile_set.resource_path.ends_with("jungle_tileset.tres"), "%s: TileSet da selva" % label)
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
			if child is SoldierWalker:
				_check((child as SoldierWalker).is_on_floor(), "%s: %s em pé no chão" % [label, child.name])
			elif child is Turret or child is JungleSpitter:
				_check(_solid_below(ground, (child as Node2D).global_position),
					"%s: %s apoiada num tile" % [label, child.name])
		await _close()


func _solid_below(ground: TileMapLayer, feet: Vector2) -> bool:
	var cell: Vector2i = ground.local_to_map(ground.to_local(feet + Vector2(0, 8)))
	return ground.get_cell_source_id(cell) != -1


# ---------------------------------------------------------------------------
# Faróis, clareira e galhos
# ---------------------------------------------------------------------------
func _test_checkpoints() -> void:
	for pair: Array in [[JUNGLE_02, &"hollow"], [JUNGLE_04, &"clearing"], [JUNGLE_05, &"gate"]]:
		GameState.reset()
		await _open(pair[0], false)
		var checkpoint: Checkpoint = _room.get_node("Checkpoint") as Checkpoint
		_check(checkpoint.entry_id == pair[1], "%s tem o farol %s" % [pair[0].get_file(), pair[1]])
		_check(_solid_below(_room.get_node("Ground") as TileMapLayer, checkpoint.global_position),
			"%s: farol apoiado no chão" % pair[0].get_file())
		_player.global_position = checkpoint.global_position
		await _physics_frames(SETTLE_FRAMES)
		_check(checkpoint.is_lit() and GameState.is_checkpoint(pair[0], pair[1]),
			"%s: o farol acende e vira o ponto de retorno" % pair[0].get_file())
		var arrival: RoomArrival = _room.get_respawn_arrival()
		_check(arrival.scene_path == pair[0] and arrival.entry_id == pair[1],
			"%s: morrer volta a este farol" % pair[0].get_file())
		await _close()
	GameState.reset()


## A clareira tem um trecho de chão plano e livre de pelo menos 640 px
## (cabe uma luta), sem nada sólido até 96 px acima do chão (galhos de
## mão única não contam: passa-se por baixo deles).
func _test_clearing() -> void:
	await _open(JUNGLE_04, false)
	var ground: TileMapLayer = _room.get_node("Ground") as TileMapLayer
	var floor_row: int = int(CLEARING_FLOOR_Y / 16.0)
	var best: int = 0
	var run: int = 0
	for x: int in int(_room.camera_limits.size.x / 16):
		var flat: bool = ground.get_cell_source_id(Vector2i(x, floor_row)) != -1
		for dy: int in range(1, 7):
			var cell := Vector2i(x, floor_row - dy)
			flat = flat and (ground.get_cell_source_id(cell) == -1
				or ground.get_cell_atlas_coords(cell).y == BRANCH_ATLAS_ROW)
		run = run + 1 if flat else 0
		best = maxi(best, run)
	_check(best * 16 >= CLEARING_MIN_WIDTH, "04: clareira com %d px de chão plano e livre" % (best * 16))
	await _close()


## Galho: o herói pula por baixo e atravessa, depois fica em pé em cima.
func _test_one_way_branch() -> void:
	await _open(JUNGLE_03, true)
	var ground: TileMapLayer = _room.get_node("Ground") as TileMapLayer
	_check(ground.get_cell_atlas_coords(Vector2i(150, 33)).y == BRANCH_ATLAS_ROW, "03: apoio no fosso")
	await _place(Vector2(2408, 592))
	await _hop(2408.0)
	_check_floor(528.0, "03: atravessa o apoio por baixo e fica em pé nele")
	await _close()


## Saliência da clareira: a Forma base não chega (parede lisa, sem
## wall-jump); a Forma Tigre sobe escalando e fica em pé lá em cima.
func _test_ledge_climb() -> void:
	await _open(JUNGLE_04, true)
	_check(_room.get_node_or_null("SmoothWall") is SmoothWall, "04: parede lisa embaixo da saliência")
	await _place(LEDGE_BRANCH_POS)
	_check_floor(LEDGE_BRANCH_POS.y, "04: em pé no galho ao lado da parede lisa")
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
	_check(best_y > LEDGE_Y + 4.0, "04: a Forma base não chega à saliência (pés no máximo em y %.0f)" % best_y)
	_check(_player.get_form_component().switch_to(TIGER_FORM), "troca para a Forma Tigre")
	await _place(LEDGE_BRANCH_POS)
	Input.action_press(&"move_left")
	Input.action_press(&"special")
	Input.action_press(&"move_up")
	for frame: int in RUN_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		if _player.is_on_floor() and _player.global_position.y < LEDGE_BRANCH_POS.y - 1.0:
			break
	_release_all()
	await _wait_floor()
	_check_floor(LEDGE_Y, "04: a Forma Tigre escala a parede lisa e sobe na saliência")
	await _close()


# ---------------------------------------------------------------------------
# Rotas (robô com a Forma base)
# ---------------------------------------------------------------------------
func _test_routes() -> void:
	GameState.reset()
	# 01: recepção, ida e volta por baixo dos balcões.
	await _open(JUNGLE_01, true)
	await _place(Vector2(72, 272))
	await _run_to(640.0)
	_check_floor(208.0, "01: sobe no pedestal")
	# desce do pedestal sem pular para o balcão
	await _run_to(760.0, false)
	await _run_to(1400.0)
	_check_at(1400.0, 272.0, "01: atravessa a recepção por baixo até a saída")
	await _run_to(1150.0)
	# desce do degrau sem pular para o balcão
	await _run_to(1000.0, false)
	await _run_to(72.0)
	_check_at(72.0, 272.0, "01: volta até a porta do prédio da arena")
	# plataformas da recepção pelos dois lados
	await _place(Vector2(650, 208))
	await _hop(720.0)
	_check_floor(160.0, "01: do pedestal sobe no balcão esquerdo")
	await _place(Vector2(1080, 240))
	# O apoio estreito deixa a torreta mirar para baixo. Alcance-o com dash e salto.
	Input.action_press(&"move_left")
	Input.action_press(&"dash")
	await _physics_frames(2)
	Input.action_press(&"jump")
	await _physics_frames(22)
	_release_all()
	await _wait_floor()
	_check_floor(176.0, "01: do degrau sobe no balcão direito com dash e salto")
	await _close()

	# 02: toda a extensão, sem reposicionar o jogador nas mudanças de altura.
	await _open(JUNGLE_02, true)
	_check(_room.camera_limits.size.x == 8640, "02: seis vezes a largura da Recepção")
	await _place(Vector2(72, 688))
	for point: Vector2 in [Vector2(1600,624), Vector2(2730,560), Vector2(3180,624),
		Vector2(3600,560), Vector2(3850,496), Vector2(4328,432), Vector2(5210,496),
		Vector2(5490,432), Vector2(5900,368), Vector2(7030,304), Vector2(7350,256),
		Vector2(7570,208), Vector2(8590,160)]:
		await _run_to(point.x, false)
		_check_at(point.x, point.y, "02: avança no salão")
	for point: Vector2 in [Vector2(7030,304), Vector2(5490,432), Vector2(4328,432),
		Vector2(3180,624), Vector2(1740,624), Vector2(72,688)]:
		await _run_to(point.x, false)
		_check_at(point.x, point.y, "02: retorno à recepção")
	await _run_to(790.0, false)
	await _hop(870.0)
	_check_floor(624.0, "02: acesso ao mezanino")
	await _run_to(904.0)
	await _hop(973.0)
	_check_floor(560.0, "02: rota superior")
	await _run_to(1082.0)
	await _hop(1164.0)
	_check_floor(560.0, "02: passa por cima do garçom")
	await _close()

	# 03: testar o caminho inferior nos dois sentidos, mesmo sem usar a roleta.
	await _open(JUNGLE_03, true)
	await _place(Vector2(72,160))
	await _run_to(1850,false)
	_check_at(1850,272,"03: passa pela mesa e pela descida")
	await _run_to(2470,false)
	_check_at(2470,224,"03: ilha de espera à esquerda")
	await _place(Vector2(2904,592))
	for y in [528,480,416,352,288,224]:
		await _hop(2904)
		_check_floor(y,"03: recupera a queda à direita")
	await _run_to(4240,false)
	_check_at(4240,320,"03: saída da varanda")
	await _run_to(5712,false)
	_check_at(5712,320,"03: passa pelas colunas até o Jardim Imperial")
	await _run_to(3970,false)
	_check_at(3970,320,"03: volta pelas colunas")
	await _run_to(2850,false)
	_check_at(2850,224,"03: ilha de espera à direita")
	await _place(Vector2(2408,592))
	for y in [528,480,416,352,288,224]:
		await _hop(2408)
		_check_floor(y,"03: recupera a queda à esquerda")
	await _run_to(1000,false)
	_check_at(1000,208,"03: volta pela mesa")
	await _run_to(72,false)
	_check_at(72,160,"03: volta ao Salão")
	await _close()

	# 04: clareira (com a Planta-mãe já vencida; a luta tem teste próprio).
	GameState.set_flag(&"subboss_jungle_mother")
	await _open(JUNGLE_04, true)
	await _place(Vector2(72, 272))
	await _run_to(1090.0)
	_check_at(1090.0, 272.0, "04: atravessa a clareira")
	await _run_to(72.0)
	_check_at(72.0, 272.0, "04: volta pela clareira")
	await _close()

	# 05: Cofre, duas colunas de cobertura e antecâmara do Santuário.
	await _open(JUNGLE_05, true)
	await _place(Vector2(72, 272))
	for target in [1160, 2000, 2800, 3560, 4280, 4936, 5664]:
		await _run_to(target, false)
	_check_at(5664, 272, "05: chega à porta do Tigre")
	for target in [4936, 4280, 3560, 2800, 2000, 1160, 72]:
		await _run_to(target, false)
	_check_at(72.0, 272.0, "05: volta até a saída da esquerda")
	await _close()


# ---------------------------------------------------------------------------
# Robô (o mesmo do test_tiger_area)
# ---------------------------------------------------------------------------
## Abre a sala. `quiet`: sem inimigos, portas desligadas e herói intocável.
func _open(path: String, quiet: bool) -> void:
	_release_all()
	_room = (load(path) as PackedScene).instantiate() as Room
	add_child(_room)
	_player = _room.player
	if quiet:
		for child: Node in _room.get_children():
			if child is SoldierWalker or child is Turret or child is JungleSpitter or child is CasinoWaiter or child is CasinoUnit:
				child.queue_free()
			elif child is SceneDoor:
				(child as SceneDoor).active = false
		_player.get_health().invulnerable = true
	await _physics_frames(2)


func _close() -> void:
	_release_all()
	_room.queue_free()
	await _physics_frames(2)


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


## Escala entre duas paredes com wall-jumps até os pés passarem de `top_y`.
func _wall_climb(first_side: int, top_y: float) -> void:
	_release_all()
	var side: int = first_side
	var jump_frames: int = JUMP_HOLD_FRAMES
	var released_frames: int = 0
	Input.action_press(&"jump")
	for frame: int in RUN_TIMEOUT_FRAMES:
		if _player.global_position.y <= top_y:
			break
		Input.action_press(&"move_right" if side > 0 else &"move_left")
		Input.action_release(&"move_left" if side > 0 else &"move_right")
		if jump_frames > 0:
			jump_frames -= 1
			if jump_frames == 0:
				Input.action_release(&"jump")
				released_frames = 0
		else:
			released_frames += 1
			var state: StringName = _player.get_state_name()
			if released_frames > 1 and (state == PlayerState.WALL_SLIDE or _player.is_on_floor()):
				Input.action_press(&"jump")
				jump_frames = JUMP_HOLD_FRAMES
				if state == PlayerState.WALL_SLIDE:
					side = -side
		await get_tree().physics_frame
	_release_all()


## Segura a seta até pousar (sai do alto do poço para a laje).
func _hold_until_floor(dir: int) -> void:
	_release_all()
	Input.action_press(&"move_right" if dir > 0 else &"move_left")
	for frame: int in LAND_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		if _player.is_on_floor():
			break
	_release_all()
	await _wait_floor()


func _floor_ahead(dir: int) -> bool:
	var from: Vector2 = _player.global_position + Vector2(dir * GAP_PROBE_AHEAD, -2.0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 22), WORLD_LAYER)
	query.hit_from_inside = true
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
