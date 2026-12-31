extends Node

## Teste automático da Central da Polícia (room_police_01 a 05) e da porta
## nova na avenida das torres (room_city_02):
##   godot --headless --path my-hero-son res://tests/test_police_area.tscn
## Confere:
## - as ligações: avenida (sacada da DoorToPolice) -> 01 fachada -> 02
##   recepção -> 03 carceragem -> 04 subsolo/arquivo -> 05 garagem -> arena
##   da dupla (e de volta); toda porta da área aponta para uma entrada que
##   existe; a porta de volta da arena só abre depois da vitória;
## - cada entrada fora das saídas da própria sala e, se não for de borda, em
##   cima de um tile; porquinhos em pé no chão; macaquinhos pendurados logo
##   abaixo de um tile (luminária/viga);
## - 5 reféns (Hostage) com ids únicos: 3 no caminho (fachada, recepção,
##   carceragem) e 2 escondidos (arquivo no alto de uma chaminé lisa, só a
##   escalada da Forma Tigre; cofre atrás de um bloco rachado, só a Forma
##   Rinoceronte);
## - os faróis `cells` (03) e `garage` (05) acendem e gravam;
## - as rotas: um "robô" segura as setas e aperta pulo como um jogador e
##   atravessa cada sala com a Forma base, ida e volta (sem inimigos), e
##   abre a tranca dos 3 reféns do caminho com tiros.

const CITY_02: String = "res://levels/rooms/room_city_02.tscn"
const POLICE_01: String = "res://levels/rooms/room_police_01.tscn"
const POLICE_02: String = "res://levels/rooms/room_police_02.tscn"
const POLICE_03: String = "res://levels/rooms/room_police_03.tscn"
const POLICE_04: String = "res://levels/rooms/room_police_04.tscn"
const POLICE_05: String = "res://levels/rooms/room_police_05.tscn"
const BOSS: String = "res://levels/rooms/room_boss_police.tscn"
const AREA: Array[String] = [POLICE_01, POLICE_02, POLICE_03, POLICE_04, POLICE_05]
## Reféns esperados por sala (ids completos, com o prefixo).
const HOSTAGES: Dictionary = {
	POLICE_01: [&"hostage_facade"],
	POLICE_02: [&"hostage_lobby", &"hostage_records"],
	POLICE_03: [&"hostage_cells"],
	POLICE_04: [&"hostage_vault"],
}
const TIGER_FORM: FormData = preload("res://data/forms/tiger_form.tres")
const GIRAFFE_FORM: FormData = preload("res://data/forms/giraffe_form.tres")
const RHINO_FORM: FormData = preload("res://data/forms/rhino_form.tres")
const BAT_FORM: FormData = preload("res://data/forms/bat_form.tres")
const EAGLE_FORM: FormData = preload("res://data/forms/eagle_form.tres")
## Subsolo (04): último degrau e laje na mesma altura, com o poço entre
## eles (células); o porão embaixo da laje fica em `ARCHIVE_FLOOR_Y`.
const ARCHIVE_STEP_END_CX: int = 55
const ARCHIVE_SLAB_START_CX: int = 59
const ARCHIVE_SLAB_ROW: int = 14
## Ataques encostado no bloco do cofre: apertos do combo, espera entre eles,
## quadros segurando o tiro carregado e esperas.
const COMBO_PRESSES: int = 6
const COMBO_PRESS_GAP_FRAMES: int = 10
const AIR_ATTACK_DELAY_FRAMES: int = 8
const CHARGE_HOLD_FRAMES: int = 150
const ATTACK_SETTLE_FRAMES: int = 60
## Avenida: passarela (x das pontas e y) por baixo da sacada.
const WALKWAY_LEFT_X: float = 408.0
const WALKWAY_RIGHT_X: float = 584.0
const WALKWAY_Y: float = 176.0
## Recepção (02): chão, x do meio da chaminé lisa e chão do arquivo lá em cima.
const LOBBY_FLOOR_Y: float = 336.0
const CHIMNEY_X: float = 1112.0
const RECORDS_FLOOR_Y: float = 128.0
## Subsolo (04): chão embaixo da laje e x de onde o herói começa a investida.
const ARCHIVE_FLOOR_Y: float = 320.0
const VAULT_START_X: float = 1000.0
## Investida do Rinoceronte: distância (px) até o bloco e quadros de espera.
const CHARGE_START_DISTANCE: float = 50.0
const CHARGE_WAIT_FRAMES: int = 40
## Distância (px) do herói até a cela na hora de atirar na tranca.
const SHOOT_DISTANCE: float = 60.0
const SHOTS_TO_OPEN: int = 4
const SHOT_GAP_FRAMES: int = 30
## Quadros tentando subir sem escalada (pulos e wall-jumps).
const NO_CLIMB_TRY_FRAMES: int = 240
const TEST_SAVE_PATH: String = "user://test_police_area_save.json"
const WORLD_LAYER: int = 1
## Metade da largura e altura do herói (Forma base) para conferir as entradas.
const HERO_HALF_WIDTH: float = 8.0
const HERO_HEIGHT: float = 48.0
## O macaquinho segura um tile até esta distância (px) acima da mão.
const HANG_REACH: float = 16.0
## Quadros segurando o pulo (pulo cheio) e limites de espera.
const JUMP_HOLD_FRAMES: int = 22
## Quadros subindo reto antes de ir para o lado (vigas finas logo acima).
const LATERAL_DELAY_FRAMES: int = 12
const RUN_TIMEOUT_FRAMES: int = 900
const LAND_TIMEOUT_FRAMES: int = 180
const SETTLE_FRAMES: int = 20
## Tolerância (px) para "chegou no x" e para a altura do chão.
const ARRIVE_TOLERANCE: float = 3.0
const FLOOR_TOLERANCE: float = 1.5
## O robô olha o chão a esta distância à frente para pular buracos.
const GAP_PROBE_AHEAD: float = 12.0
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dash", &"move_up", &"move_down", &"special", &"shoot"]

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
	TestExit.finish(get_tree(), _failures)


func _run() -> void:
	_test_chain()
	_test_all_doors()
	_test_hostage_ids()
	await _test_boss_door()
	await _test_rooms_sanity()
	await _test_facade()
	await _test_reception()
	await _test_cellblock()
	await _test_checkpoints()
	await _test_records_climb()
	await _test_archive_discovery()
	await _test_vault()
	await _test_vault_safe()
	await _test_archive_steps()
	await _test_interlock()
	await _test_lever_controls()
	await _test_cells_restart()
	await _test_gate_safety()
	await _test_routes()


# ---------------------------------------------------------------------------
# Ligações
# ---------------------------------------------------------------------------
func _test_chain() -> void:
	var expected: Array = [
		[CITY_02, "DoorToPolice", POLICE_01, &"from_city"],
		[POLICE_01, "DoorToCity", CITY_02, &"from_police"],
		[POLICE_01, "ExitRight", POLICE_02, &"from_police_01"],
		[POLICE_02, "ExitLeft", POLICE_01, &"from_police_02"],
		[POLICE_02, "ExitRight", POLICE_03, &"from_police_02"],
		[POLICE_03, "ExitLeft", POLICE_02, &"from_police_03"],
		[POLICE_03, "ExitRight", POLICE_04, &"from_police_03"],
		[POLICE_04, "ExitLeft", POLICE_03, &"from_police_04"],
		[POLICE_04, "DoorToGarage", POLICE_05, &"from_police_04"],
		[POLICE_05, "DoorToArchive", POLICE_04, &"from_police_05"],
		[POLICE_05, "DoorToBoss", BOSS, &"start"],
		[BOSS, "DoorToGarage", POLICE_05, &"from_boss"],
	]
	for link: Array in expected:
		if not ResourceLoader.exists(link[0]):
			_check(false, "%s existe" % link[0].get_file())
			continue
		var room: Node = (load(link[0]) as PackedScene).instantiate()
		var door: SceneDoor = room.get_node_or_null(NodePath(link[1])) as SceneDoor
		_check(door != null and door.target_scene == link[2] and door.target_entry == link[3],
			"%s/%s leva a %s (%s)" % [link[0].get_file(), link[1], link[2].get_file(), link[3]])
		room.free()


## Toda porta da área (e a da avenida e da arena) aponta para uma entrada que existe.
func _test_all_doors() -> void:
	for path: String in AREA + [CITY_02, BOSS]:
		if not ResourceLoader.exists(path):
			_check(false, "%s existe" % path.get_file())
			continue
		var room: Node = (load(path) as PackedScene).instantiate()
		for node: Node in room.find_children("*", "SceneDoor", true, false):
			var door: SceneDoor = node as SceneDoor
			_check(ResourceLoader.exists(door.target_scene) and _has_entry(door.target_scene, door.target_entry),
				"%s/%s aponta para uma entrada que existe (%s %s)" % [path.get_file(), door.name,
					door.target_scene.get_file(), door.target_entry])
		room.free()


func _has_entry(path: String, entry_id: StringName) -> bool:
	var room: Node = (load(path) as PackedScene).instantiate()
	var found: bool = false
	for node: Node in room.find_children("*", "Marker2D", true, false):
		found = found or (node is RoomEntry and (node as RoomEntry).entry_id == entry_id)
	for node: Node in room.find_children("*", "Checkpoint", true, false):
		found = found or (node as Checkpoint).entry_id == entry_id
	room.free()
	return found


## 5 reféns, ids únicos, cada um na sala esperada.
func _test_hostage_ids() -> void:
	var all_ids: Array[StringName] = []
	for path: String in AREA:
		if not ResourceLoader.exists(path):
			continue
		var room: Node = (load(path) as PackedScene).instantiate()
		var ids: Array[StringName] = []
		for node: Node in room.find_children("*", "Hostage", true, false):
			ids.append(GameState.hostage_flag((node as Hostage).hostage_id))
		room.free()
		var expected: Array = HOSTAGES.get(path, [])
		ids.sort()
		var sorted_expected: Array = expected.duplicate()
		sorted_expected.sort()
		_check(ids == sorted_expected, "%s: reféns %s (esperado %s)" % [path.get_file(), ids, sorted_expected])
		all_ids.append_array(ids)
	var unique: Dictionary = {}
	for id: StringName in all_ids:
		unique[id] = true
	_check(all_ids.size() == GameState.ALL_HOSTAGES and unique.size() == all_ids.size(),
		"a área tem %d reféns com ids únicos (%d)" % [GameState.ALL_HOSTAGES, all_ids.size()])


## A porta de volta da arena só abre na vitória.
func _test_boss_door() -> void:
	var arena: BossArena = (load(BOSS) as PackedScene).instantiate() as BossArena
	add_child(arena)
	await _physics_frames(2)
	var door: SceneDoor = arena.get_node_or_null("DoorToGarage") as SceneDoor
	_check(door != null and arena.doors_after_victory.has(door), "arena: a porta da garagem abre só na vitória")
	_check(door != null and not door.active, "arena: durante a luta a porta da garagem fica fechada")
	arena.queue_free()
	await _physics_frames(2)


# ---------------------------------------------------------------------------
# Conferência de cada sala
# ---------------------------------------------------------------------------
func _test_rooms_sanity() -> void:
	for path: String in AREA + [CITY_02]:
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
		for node: Node in _room.find_children("*", "Hostage", true, false):
			_check(_solid_below(ground, (node as Node2D).global_position),
				"%s: cela %s apoiada no chão" % [label, node.name])
		await _physics_frames(SETTLE_FRAMES)
		var grunts: int = 0
		for child: Node in _room.get_children():
			if child is PigGrunt:
				grunts += 1
				_check((child as PigGrunt).is_on_floor(), "%s: %s em pé no chão" % [label, child.name])
			elif child is MonkeyGrunt:
				grunts += 1
				var monkey: MonkeyGrunt = child as MonkeyGrunt
				_check(monkey.global_position.distance_to(monkey.hang_point) < 1.0
					and _solid_at(ground, monkey.hang_point + Vector2(0.0, -HANG_REACH + 4.0)),
					"%s: %s pendurado logo abaixo de um tile" % [label, child.name])
		if path != CITY_02:
			_check(grunts >= 2, "%s: tem capangas (%d)" % [label, grunts])
		await _close()


func _solid_below(ground: TileMapLayer, feet: Vector2) -> bool:
	return _solid_at(ground, feet + Vector2(0, 8))


func _solid_at(ground: TileMapLayer, point: Vector2) -> bool:
	var cell: Vector2i = ground.local_to_map(ground.to_local(point))
	return ground.get_cell_source_id(cell) != -1


# ---------------------------------------------------------------------------
# Faróis
# ---------------------------------------------------------------------------
func _test_checkpoints() -> void:
	for pair: Array in [[POLICE_03, &"cells"], [POLICE_05, &"garage"]]:
		GameState.reset()
		await _open(pair[0], true)
		var checkpoint: Checkpoint = _room.get_node("Checkpoint") as Checkpoint
		_check(checkpoint.entry_id == pair[1], "%s tem o farol %s" % [pair[0].get_file(), pair[1]])
		_check(_solid_below(_room.get_node("Ground") as TileMapLayer, checkpoint.global_position),
			"%s: farol apoiado no chão" % pair[0].get_file())
		GameState.autosave_enabled = true
		_player.global_position = checkpoint.global_position
		await _physics_frames(SETTLE_FRAMES)
		_check(checkpoint.is_lit() and GameState.is_checkpoint(pair[0], pair[1]),
			"%s: o farol acende e vira o ponto de retorno" % pair[0].get_file())
		var saved: String = FileAccess.get_file_as_string(TEST_SAVE_PATH) if FileAccess.file_exists(TEST_SAVE_PATH) else ""
		_check(saved.contains(String(pair[1])), "%s: o farol grava o save" % pair[0].get_file())
		GameState.autosave_enabled = false
		var arrival: RoomArrival = _room.get_respawn_arrival()
		_check(arrival.scene_path == pair[0] and arrival.entry_id == pair[1],
			"%s: morrer volta a este farol" % pair[0].get_file())
		await _close()
	GameState.delete_save()
	GameState.reset()


# ---------------------------------------------------------------------------
# Reféns escondidos
# ---------------------------------------------------------------------------
## Arquivo (02): no alto de uma chaminé de paredes lisas. Sem escalada não se
## chega; a Forma Tigre sobe e solta o refém.
func _test_records_climb() -> void:
	GameState.reset()
	await _open(POLICE_02, true)
	var hostage: Hostage = _find_hostage(&"hostage_records")
	_check(hostage != null and absf(hostage.global_position.y - RECORDS_FLOOR_Y) < 1.0,
		"02: o refém do arquivo fica lá em cima (y %.0f)" % (hostage.global_position.y if hostage else 0.0))
	for wall_name: String in ["SmoothWallLeft", "SmoothWallRight"]:
		var wall: SmoothWall = _room.get_node_or_null(wall_name) as SmoothWall
		_check(wall != null and wall.wall_size.y >= 128.0, "02: %s da chaminé (lisa, alta)" % wall_name)
	for form: FormData in [_player.form, GIRAFFE_FORM]:
		if form != _player.form:
			_check(_player.get_form_component().switch_to(form), "troca para a Forma %s" % form.display_name)
		await _place(Vector2(CHIMNEY_X, LOBBY_FLOOR_Y))
		var best_y: float = await _try_climb_without_claws()
		_check(best_y > RECORDS_FLOOR_Y + 4.0,
			"02: %s não chega ao arquivo (pés no máximo em y %.0f)" % [form.display_name, best_y])
	_check(_player.get_form_component().switch_to(TIGER_FORM), "troca para a Forma Tigre")
	await _place(Vector2(CHIMNEY_X, LOBBY_FLOOR_Y))
	Input.action_press(&"move_right")
	Input.action_press(&"special")
	Input.action_press(&"move_up")
	Input.action_press(&"jump")
	var climbed: bool = false
	for frame: int in RUN_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		if frame == JUMP_HOLD_FRAMES:
			Input.action_release(&"jump")
		climbed = climbed or _player.get_state_name() == PlayerState.WALL_CLIMB
		if _player.is_on_floor() and _player.global_position.y < LOBBY_FLOOR_Y - 1.0:
			break
	_release_all()
	await _wait_floor()
	_check(climbed, "02: a Forma Tigre crava as garras na parede lisa")
	_check_floor(RECORDS_FLOOR_Y, "02: a Forma Tigre escala e sobe no arquivo")
	if hostage:
		await _rescue(hostage, "02: arquivo")
	await _close()
	GameState.reset()


## Cofre (04): atrás de um bloco rachado. A Forma base para no bloco; a
## investida/dash da Forma Rinoceronte quebra (e grava) e solta o refém.
func _test_archive_discovery() -> void:
	GameState.reset()
	await _open(POLICE_04, false)
	_check_patrol("04")
	_check_officer_height(&"hostage_vault")
	var vault := _room.get_node("Vault")
	var cell := _find_hostage(&"hostage_vault")
	var ground := _room.get_node("Ground") as TileMapLayer
	_check(not _solid_at(ground, cell.position - Vector2(0, 80)),
		"04: há espaço para o quepe e a moldura")
	await _place(Vector2(1032, 224))
	await _physics_frames(40)
	_check(not vault.discovered and not cell.visible, "04: passagem para a garagem mantém a estante fechada")
	await _place(Vector2(1000, 320))
	await _physics_frames(40)
	_check(vault.discovered and vault.slide == 1 and not cell.visible,
		"04: descer ao duto revela o cofre sem entregar o policial")
	_check(_player.get_form_component().switch_to(RHINO_FORM), "04: equipa a broca")
	await _physics_frames(20)
	_player.set_facing(1)
	await _tap(&"shoot")
	await _physics_frames(85)
	_check(GameState.has_flag(&"police_vault") and cell.visible and not cell.is_rescued(),
		"04: broca abre o cofre sem contar o resgate")
	await _close()
	await _open(POLICE_04, true)
	cell = _find_hostage(&"hostage_vault")
	_check(cell.visible and cell.has_officer() and not _room.has_node("CrackedWall")
		and _room.get_node("Vault").discovered, "04: volta com cofre aberto e policial ainda preso")
	await _close()
	GameState.reset()


func _test_vault() -> void:
	GameState.reset()
	await _open(POLICE_04, true)
	var hostage: Hostage = _find_hostage(&"hostage_vault")
	var block: BreakableBlock = _room.get_node_or_null("CrackedWall") as BreakableBlock
	_check(block != null and block.required_ability == &"break_blocks" and not block.persist_id.is_empty(),
		"04: o cofre tem um bloco rachado (break_blocks, persist_id)")
	if block == null or hostage == null:
		await _close()
		return
	_check(block.global_position.x > VAULT_START_X and hostage.global_position.x > block.global_position.x + block.block_size.x,
		"04: o refém do cofre fica atrás do bloco")
	await _place(Vector2(VAULT_START_X, ARCHIVE_FLOOR_Y))
	await _run_to(hostage.global_position.x, false)
	_check(_player.global_position.x < block.global_position.x,
		"04: a Forma base para no bloco rachado (x %.0f)" % _player.global_position.x)
	_check(_player.get_form_component().switch_to(RHINO_FORM), "troca para a Forma Rinoceronte")
	# Investida com o chifre (especial no chão) de perto do bloco.
	await _place(Vector2(block.global_position.x - CHARGE_START_DISTANCE, ARCHIVE_FLOOR_Y))
	_player.set_facing(1)
	Input.action_press(&"special")
	await _physics_frames(2)
	Input.action_release(&"special")
	await _physics_frames(CHARGE_WAIT_FRAMES)
	_check(not is_instance_valid(block) or block.is_queued_for_deletion(), "04: a investida da Forma Rinoceronte quebra o bloco")
	var persist: StringName = &"police_vault"
	_check(GameState.has_flag(persist), "04: o bloco quebrado fica gravado (%s)" % persist)
	await _rescue(hostage, "04: cofre")
	await _physics_frames(37)
	var runner := hostage.get_officer()
	_check(is_instance_valid(runner) and runner.position.x < 0 and runner.get_child(0).flip_h,
		"04: o policial sai pelo duto à esquerda")
	await _close()
	await _open(POLICE_04, true)
	hostage = _find_hostage(&"hostage_vault")
	_check(hostage.visible and hostage.is_rescued() and not hostage.has_officer()
		and not _room.has_node("CrackedWall"), "04: retorno após resgate mantém a câmara aberta e vazia")
	await _close()
	GameState.reset()


func _find_hostage(id: StringName) -> Hostage:
	for node: Node in _room.find_children("*", "Hostage", true, false):
		if GameState.hostage_flag((node as Hostage).hostage_id) == id:
			return node as Hostage
	return null


## Anda até perto da cela (à esquerda dela), vira e atira até a tranca abrir.
func _rescue(hostage: Hostage, label: String) -> void:
	var floor_y: float = hostage.global_position.y
	await _run_to(hostage.global_position.x - SHOOT_DISTANCE)
	_check_at(hostage.global_position.x - SHOOT_DISTANCE, floor_y, "%s: chega perto da cela" % label)
	_player.set_facing(1)
	for i: int in SHOTS_TO_OPEN:
		if hostage.is_rescued():
			break
		Input.action_press(&"shoot")
		await _physics_frames(1)
		Input.action_release(&"shoot")
		await _physics_frames(SHOT_GAP_FRAMES)
	_check(hostage.is_rescued() and GameState.has_flag(GameState.hostage_flag(hostage.hostage_id)),
		"%s: os tiros abrem a tranca e o refém conta (%s)" % [label, hostage.hostage_id])


## Robô sem garras: pula, segura contra a parede e aperta pulo de novo
## (wall-jump) várias vezes. Devolve o ponto mais alto dos pés.
func _try_climb_without_claws() -> float:
	_release_all()
	var best_y: float = _player.global_position.y
	for frame: int in NO_CLIMB_TRY_FRAMES:
		Input.action_press(&"move_right" if (frame / 60) % 2 == 0 else &"move_left")
		Input.action_release(&"move_left" if (frame / 60) % 2 == 0 else &"move_right")
		if frame % 30 < JUMP_HOLD_FRAMES:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		best_y = minf(best_y, _player.global_position.y)
	_release_all()
	await _wait_floor()
	return best_y


# ---------------------------------------------------------------------------
# Rotas (robô com a Forma base)
# ---------------------------------------------------------------------------
func _use_lever() -> void:
	await _tap(&"move_down")
	await _physics_frames(46)


func _test_facade() -> void:
	GameState.reset()
	await _open(POLICE_01, false)
	var guard: PigGrunt = _room.get_node("PigGrunt1")
	var sapper: MonkeyGrunt = _room.get_node("MonkeyGrunt1")
	var ground: TileMapLayer = _room.get_node("Ground")
	_check(_room.has_node("Precinct") and ground.self_modulate.a == 0 and ground.collision_enabled,
		"01: cenário próprio com colisão de tiles preservada")
	_check(guard.get_script() == preload("res://levels/props/central/guard.gd")
		and sapper.get_script() == preload("res://levels/props/central/sapper.gd"),
		"01: patrulha e sabotador da fachada")
	var car: Rect2 = preload("res://levels/props/central/facade.gd").CRUISER
	_check(car.size.x >= 150 and car.size.y >= 58 and car.end.y == 272,
		"01: viatura respeita a escala da Rua 01 e encosta na rua")
	_check(_solid_at(ground, Vector2(209, 242)) and _solid_at(ground, car.position + Vector2(1, 18))
		and _solid_at(ground, car.end - Vector2(1, 3)) and not _solid_at(ground, car.end + Vector2(1, -3)),
		"01: limites da barricada e da viatura")
	_check_patrol("01")
	_check_officer_height(&"hostage_facade")
	await _place(Vector2(287, 272))
	var warned := false
	var struck := false
	var opened := false
	for i in 55:
		await get_tree().physics_frame
		match guard.get_phase():
			PigGrunt.Phase.WINDUP:
				warned = guard.is_guarding() and not guard.attack_hitbox.active
			PigGrunt.Phase.STRIKE:
				struck = warned and guard.attack_hitbox.active and not guard.is_guarding()
			PigGrunt.Phase.RECOVER:
				opened = struck and not guard.is_guarding() and not guard.attack_hitbox.active
	_check(opened and _player.get_health().current_health < _player.get_health().max_health,
		"01: bastão avisa, acerta e deixa abertura")
	await _close()

	await _open(POLICE_01, false)
	sapper = _room.get_node("MonkeyGrunt1")
	await _place(Vector2(408, 188))
	_check_floor(car.position.y, "01: Miguel pousa no teto")
	var clear := false
	for i in 150:
		await get_tree().physics_frame
		for node in _room.get_children():
			if node is SpitterSeed and node.position.x < 490 and not node.is_burst():
				clear = true
		if clear:
			break
	_check(clear, "01: porca passa pela quina da viga rumo à viatura")
	await _place(Vector2(484, 204))
	_check_floor(224, "01: Miguel pousa no capô")
	await _close()
	GameState.reset()
	GameState.rescue_hostage(&"hostage_facade")
	await _open(POLICE_01, false)
	var cell := _find_hostage(&"hostage_facade")
	_check(cell.is_rescued() and not cell.has_officer() and not cell.get_lock_hurtbox(),
		"01: ao retornar, cela aberta sem oficial ou tranca duplicados")
	await _close()
	GameState.reset()


func _check_officer_height(id: StringName) -> void:
	var cell := _find_hostage(id)
	var officer := cell.get_officer()
	var uniform := officer.get_child(0) as Sprite2D
	var height := uniform.region_rect.size.y * uniform.global_scale.y
	var feet := uniform.global_position.y + height * .5
	_check(absf(height - 64.0 * 1.20) < .8 and absf(feet - cell.global_position.y) < .1,
		"%s: policial 20%% mais alto que Aurora, botas no piso (%.1f px)" % [id, height])


func _check_patrol(label: String) -> void:
	var count := 0
	for unit in _room.get_children():
		if unit is PigGrunt and unit.get_script() == preload("res://levels/props/central/guard.gd"):
			count += 1
	_check(count == 3, "%s: três guardas da Central" % label)


func _test_reception() -> void:
	await _open(POLICE_02, false)
	_check_patrol("02")
	_check_officer_height(&"hostage_lobby")
	_check_officer_height(&"hostage_records")
	var rear: PigGrunt = _room.get_node("PigGrunt3")
	var low := rear.position.x
	var high := low
	for i in 330:
		await get_tree().physics_frame
		low = minf(low, rear.position.x)
		high = maxf(high, rear.position.x)
	_check(low < 1330 and high > 1390 and high < 1410,
		"02: patrulha da saída faz a volta e deixa a chegada da Carceragem livre")
	_check(_room.get_node("Precinct").get_script() == preload("res://levels/props/central/reception.gd")
		and _room.get_node("Ground").collision_enabled, "02: interior da Central com colisões ativas")
	for name_key in ["MonkeyGrunt1", "MonkeyGrunt2"]:
		_check(_room.get_node(name_key).get_script() == preload("res://levels/props/central/sapper.gd"),
			"02: %s na luminária" % name_key)
	var records := _find_hostage(&"hostage_records")
	_check(records.global_position.x + records.run_speed * records.run_time < 1264,
		"02: policial desaparece antes da parede do arquivo")
	await _close()
	GameState.reset()


func _test_cellblock() -> void:
	GameState.reset()
	await _open(POLICE_03, false)
	_check_patrol("03")
	_check_officer_height(&"hostage_cells")
	_check(_room.get_node("Precinct").get_script() == preload("res://levels/props/central/cellblock.gd")
		and _room.get_node("MonkeyGrunt1").get_script() == preload("res://levels/props/central/sapper.gd"),
		"03: galeria e sabotador da Central")
	var ground := _room.get_node("Ground") as TileMapLayer
	var cell := _find_hostage(&"hostage_cells")
	var end := cell.position + Vector2(cell.run_time * cell.run_speed, 0)
	_check(end.x < 496 and _solid_below(ground, end),
		"03: fuga passa pela grade A e termina sobre a passarela")
	var watch := _room.get_node("PigGrunt3") as PigGrunt
	var left := watch.position.x
	var right := left
	for i in 300:
		await get_tree().physics_frame
		left = minf(left, watch.position.x)
		right = maxf(right, watch.position.x)
	_check(left > 520 and right < 700 and right - left > 80 and watch.is_on_floor(),
		"03: guarda percorre o corredor sem ocupar a grade A ou a alavanca B")
	await _close()
	GameState.reset()


func _test_interlock() -> void:
	GameState.reset()
	await _open(POLICE_03, true)
	await _place(Vector2(56, 288))
	await _run_to(256)
	await _tap(&"move_down")
	await _physics_frames(10)
	var gates := _room.get_node("Interlock")
	for i in 2:
		var bar: CollisionShape2D = gates._bars[i]
		var bottom: float = bar.position.y + bar.shape.size.y * .5
		var expected: float = gates.TOP + gates._fraction(i) * (gates.GATES[i].y - gates.TOP)
		_check(gates._fraction(i) > 0 and gates._fraction(i) < 1 and is_equal_approx(bottom, expected),
			"03: painel %d acompanha a posição física durante a troca" % i)
	await _physics_frames(36)
	await _run_to(754)
	_check_at(754, 288, "03: entra pela guarita com a Base")
	await _use_lever()
	await _run_to(1000)
	_check_at(1000, 288, "03: contrapeso abre caminho até o farol")
	_check(GameState.has_flag(&"police_cells_unlocked") and not _find_hostage(&"hostage_cells").is_rescued(),
		"03: saída permanente sem resgatar")
	await _close()
	await _open(POLICE_03, true)
	await _place(Vector2(1340, 288))
	await _run_to(56)
	_check_at(56, 288, "03: volta pela direita após recarregar")
	await _close()


func _test_lever_controls() -> void:
	GameState.reset()
	await _open(POLICE_03, true)
	var gates := _room.get_node("Interlock")
	await _place(Vector2(420, 208))
	var target := gates.get_child(1) as HostageLockHurtbox
	_check(not target.hero_sees_lock(), "03: grade A bloqueia a linha de tiro até o segundo posto")
	await _place(Vector2(256, 256))
	_check(_player.get_form_component().switch_to(GIRAFFE_FORM), "03: equipa o rifle")
	await _physics_frames(20)
	Input.action_press(&"shoot")
	await _physics_frames(12)
	await _tap(&"move_down")
	await _physics_frames(2)
	_check(_player.is_movement_locked() and gates.phase == gates.Phase.ARRIVAL,
		"03: mirar o rifle para baixo não aciona a alavanca")
	_release_all()
	await _close()

	await _open(POLICE_03, true)
	gates = _room.get_node("Interlock")
	await _place(Vector2(256, 256))
	await _use_lever()
	await _place(Vector2(600, 288))
	_player.get_form_component().switch_to(GIRAFFE_FORM)
	_player.set_facing(1)
	await _physics_frames(20)
	await _tap(&"shoot")
	await _physics_frames(60)
	_check(gates.phase == gates.Phase.EXIT, "03: rifle abre B à distância com linha livre")
	await _tap(&"shoot")
	await _physics_frames(60)
	_check(gates.phase == gates.Phase.EXIT, "03: disparo repetido não fecha a própria saída")
	await _place(Vector2(754, 288))
	await _use_lever()
	_check(gates.phase == gates.Phase.INSIDE, "03: retorno manual reabre A pelo corredor")
	await _use_lever()
	_check(gates.phase == gates.Phase.EXIT, "03: aciona de novo para corrigir um erro")
	await _close()


func _test_gate_safety() -> void:
	GameState.reset()
	await _open(POLICE_03, true)
	var gates := _room.get_node("Interlock")
	await _place(Vector2(256, 256))
	await _use_lever()
	await _place(Vector2(754, 288))
	await _tap(&"move_down")
	await _physics_frames(9)
	await _place(Vector2(496, 288))
	await _physics_frames(16)
	_check(gates._bars[0].disabled, "03: grade A recua ao encontrar Miguel no vão")
	await _run_to(572)
	await _physics_frames(44)
	_check(not gates._bars[0].disabled and is_equal_approx(gates._drop[0], 224.0),
		"03: grade A fecha depois que Miguel sai")
	await _place(Vector2(754, 288))
	await _tap(&"move_down")
	await _physics_frames(9)
	await _place(Vector2(856, 240))
	await _physics_frames(16)
	_check(gates._bars[1].disabled, "03: grade B recua sem prender Miguel na divisória")
	await _run_to(754)
	await _physics_frames(44)
	_check(not gates._bars[1].disabled and is_equal_approx(gates._drop[1], 176.0),
		"03: grade B fecha depois que Miguel volta")
	await _close()


func _test_cells_restart() -> void:
	GameState.reset()
	await _open(POLICE_03, true)
	await _place(Vector2(256, 256))
	await _use_lever()
	await _place(Vector2(600, 288))
	_player.get_health().invulnerable = false
	_player.get_health().take_damage(99, Vector2(580, 288))
	await _physics_frames(2)
	_check(_player.get_health().is_dead() and not GameState.has_flag(&"police_cells_unlocked"),
		"03: morte no corredor não grava a passagem")
	GameState.pending_arrival = _room.get_respawn_arrival()
	await _close()
	await _open(POLICE_03, true)
	var gates := _room.get_node("Interlock")
	_check(gates.phase == gates.Phase.ARRIVAL and _player.position.x < 224 and not _player.get_health().is_dead(),
		"03: reinício antes da guarita com A fechada")
	await _close()

	for rescued in [false, true]:
		GameState.reset()
		if rescued:
			for ids: Array in HOSTAGES.values():
				for id: StringName in ids:
					GameState.rescue_hostage(id)
		GameState.set_checkpoint(POLICE_03, &"cells", &"base")
		_check(GameState.save_game(), "03: salva o farol de teste")
		GameState.reset()
		_check(GameState.continue_game() == POLICE_03, "03: carrega o farol da carceragem")
		await _open(POLICE_03, true)
		gates = _room.get_node("Interlock")
		await _physics_frames(46)
		_check(gates.phase == gates.Phase.RELEASED and _player.position.x > 896
			and GameState.rescued_hostage_count() == (5 if rescued else 0),
			"03: farol mantém retorno livre com %d resgates" % GameState.rescued_hostage_count())
		await _run_to(56)
		_check_at(56, 288, "03: volta do farol pela carceragem")
		await _close()
	GameState.reset()


func _test_routes() -> void:
	GameState.reset()
	# Avenida: do pedestal da torre para a passarela e a sacada da porta.
	await _open(CITY_02, true)
	await _place(Vector2(312, 224))
	await _hop(432.0)
	await _run_to(432.0)
	_check_at(432.0, 176.0, "avenida: pula do pedestal para a passarela")
	await _hop(490.0, LATERAL_DELAY_FRAMES)
	await _run_to(490.0)
	_check_at(490.0, 112.0, "avenida: sobe na sacada da porta da polícia")
	var door: SceneDoor = _room.get_node("DoorToPolice") as SceneDoor
	await _run_to(door.global_position.x)
	_check(absf(_player.global_position.x - door.global_position.x) <= ARRIVE_TOLERANCE * 2.0
		and absf(_player.global_position.y - door.global_position.y) <= FLOOR_TOLERANCE,
		"avenida: chega à porta da polícia")
	await _run_to(100.0)
	_check_at(100.0, 272.0, "avenida: desce de volta para a rua")
	# A passarela inteira por baixo da sacada, sem travar nem encostar na porta.
	await _place(Vector2(WALKWAY_LEFT_X, WALKWAY_Y))
	var door_area: Rect2 = Rect2(door.global_position - Vector2(door.size.x / 2.0, door.size.y), door.size)
	var touched: bool = false
	for target: float in [WALKWAY_RIGHT_X, WALKWAY_LEFT_X]:
		_release_all()
		for frame: int in RUN_TIMEOUT_FRAMES:
			var dx: float = target - _player.global_position.x
			if absf(dx) <= ARRIVE_TOLERANCE:
				break
			Input.action_press(&"move_right" if dx > 0.0 else &"move_left")
			Input.action_release(&"move_left" if dx > 0.0 else &"move_right")
			await get_tree().physics_frame
			var body: Rect2 = Rect2(_player.global_position - Vector2(HERO_HALF_WIDTH, HERO_HEIGHT),
				Vector2(HERO_HALF_WIDTH * 2.0, HERO_HEIGHT))
			touched = touched or body.intersects(door_area)
		_release_all()
		await _wait_floor()
		_check_at(target, WALKWAY_Y, "avenida: anda pela passarela por baixo da sacada até x %.0f" % target)
	_check(not touched, "avenida: andando na passarela, o herói não encosta na porta da polícia")
	await _close()

	# 01 fachada: rua com viaturas, refém no caminho, escadaria da entrada.
	await _open(POLICE_01, true)
	await _place(Vector2(72, 272))
	await _rescue(_find_hostage(&"hostage_facade"), "01: fachada")
	await _run_to(1100.0)
	_check_at(1100.0, 240.0, "01: atravessa a fachada até a entrada")
	await _run_to(72.0)
	_check_at(72.0, 272.0, "01: volta até a porta da avenida")
	await _close()

	# 02 recepção: balcão, divisórias, mesas, refém e o corredor de teto baixo.
	await _open(POLICE_02, true)
	await _place(Vector2(56, 336))
	await _rescue(_find_hostage(&"hostage_lobby"), "02: recepção")
	await _run_to(1480.0)
	_check_at(1480.0, 336.0, "02: atravessa a recepção até a saída")
	await _run_to(56.0)
	_check_at(56.0, 336.0, "02: volta até a saída da esquerda")
	await _close()

	# 03 carceragem: refém no caminho e o farol.
	await _open(POLICE_03, true)
	await _place(Vector2(56, 288))
	await _run_to(256)
	await _use_lever()
	await _run_to(364)
	await _hop(427)
	var cell := _find_hostage(&"hostage_cells")
	await _rescue(cell, "03: carceragem")
	await _physics_frames(46)
	var runner := cell.get_officer()
	_check(is_instance_valid(runner) and runner.position.x < 0 and runner.get_child(0).flip_h,
		"03: o policial corre de frente para a grade A")
	_check(GameState.has_flag(&"police_cells_unlocked"), "03: policial libera as duas grades")
	await _run_to(1350.0)
	_check_at(1350.0, 288.0, "03: atravessa a carceragem")
	await _run_to(56.0)
	_check_at(56.0, 288.0, "03: volta até a saída da esquerda")
	await _close()

	# 04 subsolo: estantes, degraus e a laje da escada para a garagem.
	await _open(POLICE_04, true)
	await _climb_archive("04")
	await _run_to(56.0)
	_check_at(56.0, 288.0, "04: volta até a saída da esquerda")
	await _close()

	await _open(POLICE_05, false)
	_check_patrol("05")
	const GARAGE := preload("res://levels/props/central/garage.gd")
	const FRONT := preload("res://levels/props/central/facade.gd")
	_check(_room.get_node("Precinct").get_script() == GARAGE, "05: a oficina está visível na cena")
	_check(GARAGE.CRUISER.size == FRONT.CRUISER.size and GARAGE.VAN.size.x > GARAGE.CRUISER.size.x
		and GARAGE.VAN.size.y > GARAGE.CRUISER.size.y, "05: viatura da escala da fachada e furgão maior")
	await _close()
	# A cabine alta não pode prender o Rinoceronte em nenhum sentido.
	for form: FormData in [null, RHINO_FORM]:
		await _open(POLICE_05, true)
		if form != null:
			_player.get_form_component().switch_to(form)
		var label := "05: %s" % _player.form.display_name
		await _place(Vector2(72, 288))
		await _run_to(336)
		_check_at(336, 224, "%s sobe no teto da viatura" % label)
		await _run_to(656)
		_check_at(656, 192, "%s sobe no furgão" % label)
		await _run_to(1090)
		_check_at(1090, 288, "%s chega à porta da arena" % label)
		await _run_to(72)
		_check_at(72, 288, "%s volta até a porta do subsolo" % label)
		await _close()
	_check(GameState.rescued_hostage_count() == 3, "os 3 reféns do caminho foram salvos (%d)" % GameState.rescued_hostage_count())
	GameState.reset()


## Cofre (04): sem quebrar o bloco, nenhum golpe (combo inteiro e no ar)
## nem tiro (normal e carregado) abre a tranca. Formas sem `break_blocks`
## (base, Tigre, Girafa, Morcego, Águia) e o Rinoceronte só com os socos (a
## investida e a broca dele quebram o bloco de propósito).
func _test_vault_safe() -> void:
	for form: FormData in [null, TIGER_FORM, GIRAFFE_FORM, BAT_FORM, EAGLE_FORM, RHINO_FORM]:
		GameState.reset()
		await _open(POLICE_04, true)
		if form != null:
			_player.get_form_component().switch_to(form)
		var label: String = "04: %s encostado no cofre" % _player.form.display_name
		var hostage: Hostage = _find_hostage(&"hostage_vault")
		var block: BreakableBlock = _room.get_node_or_null("CrackedWall") as BreakableBlock
		if block == null or hostage == null:
			_check(false, label + ": cofre existe")
			await _close()
			continue
		var touch: Vector2 = Vector2(block.global_position.x - _player.form.body_size.x / 2.0 - 1.0, ARCHIVE_FLOOR_Y)
		# Combo inteiro no chão.
		await _place(touch)
		_player.set_facing(1)
		for i: int in COMBO_PRESSES:
			await _tap(&"melee")
			await _physics_frames(COMBO_PRESS_GAP_FRAMES)
		await _physics_frames(ATTACK_SETTLE_FRAMES)
		_check_vault_closed(hostage, block, label + ": combo")
		# Golpe no ar.
		await _place(touch)
		_player.set_facing(1)
		Input.action_press(&"jump")
		await _physics_frames(AIR_ATTACK_DELAY_FRAMES)
		await _tap(&"melee")
		Input.action_release(&"jump")
		await _wait_floor()
		await _physics_frames(ATTACK_SETTLE_FRAMES)
		_check_vault_closed(hostage, block, label + ": golpe no ar")
		if form == RHINO_FORM:
			await _close()
			continue
		# Tiros normais e carregado.
		await _place(touch)
		_player.set_facing(1)
		for i: int in 3:
			await _tap(&"shoot")
			await _physics_frames(SHOT_GAP_FRAMES)
		Input.action_press(&"shoot")
		await _physics_frames(CHARGE_HOLD_FRAMES)
		Input.action_release(&"shoot")
		await _physics_frames(ATTACK_SETTLE_FRAMES * 2)
		_check_vault_closed(hostage, block, label + ": tiros e tiro carregado")
		await _close()
	GameState.reset()


func _check_vault_closed(hostage: Hostage, block: BreakableBlock, label: String) -> void:
	_check(is_instance_valid(block) and not block.is_queued_for_deletion() and not hostage.is_rescued()
		and hostage.get_lock_health() != null and hostage.get_lock_health().current_health == hostage.get_lock_health().max_health,
		"%s: o bloco segura e a tranca não leva dano" % label)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _physics_frames(1)
	Input.action_release(action)


## Subsolo (04): da última subida para a laje não há vão subindo (laje na
## altura do degrau, poço de 3 células no meio); o porão do cofre se alcança
## e se deixa andando e pulando, com a Forma base e com o Rinoceronte (que
## pula pouco e é largo).
func _test_archive_steps() -> void:
	await _open(POLICE_04, true)
	var ground: TileMapLayer = _room.get_node("Ground") as TileMapLayer
	var pit_open: bool = true
	for cx: int in range(ARCHIVE_STEP_END_CX + 1, ARCHIVE_SLAB_START_CX):
		pit_open = pit_open and ground.get_cell_source_id(Vector2i(cx, ARCHIVE_SLAB_ROW)) == -1
	_check(ground.get_cell_source_id(Vector2i(ARCHIVE_STEP_END_CX, ARCHIVE_SLAB_ROW)) != -1
		and ground.get_cell_source_id(Vector2i(ARCHIVE_STEP_END_CX, ARCHIVE_SLAB_ROW - 1)) == -1
		and ground.get_cell_source_id(Vector2i(ARCHIVE_SLAB_START_CX, ARCHIVE_SLAB_ROW)) != -1
		and ground.get_cell_source_id(Vector2i(ARCHIVE_SLAB_START_CX, ARCHIVE_SLAB_ROW - 1)) == -1 and pit_open,
		"04: o último degrau e a laje ficam na mesma altura (sem vão subindo)")
	await _close()
	for form: FormData in [null, RHINO_FORM]:
		await _open(POLICE_04, true)
		if form != null:
			_player.get_form_component().switch_to(form)
		var label: String = "04: %s" % _player.form.display_name
		await _place(Vector2(56, 288))
		await _run_to(VAULT_START_X, false)
		_check_at(VAULT_START_X, ARCHIVE_FLOOR_Y, "%s desce ao porão do cofre" % label)
		await _run_to(56.0)
		_check_at(56.0, 288.0, "%s sai do porão e volta até a saída" % label)
		await _climb_archive(label)
		await _close()


## Sobe do chão da 04 até a porta da garagem (degraus, pulo do poço, laje).
func _climb_archive(label: String) -> void:
	var stairs: SceneDoor = _room.get_node("DoorToGarage") as SceneDoor
	await _place(Vector2(56, 288))
	await _run_to(stairs.global_position.x - 24.0)
	_check_at(stairs.global_position.x - 24.0, stairs.global_position.y, "%s sobe até a porta da garagem" % label)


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
			if child is SoldierWalker or child is Turret or child is PigGrunt or child is MonkeyGrunt:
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


## Pulo cheio na hora, indo para `target_x` (solta a seta ao chegar no x).
## `lateral_delay`: quadros subindo reto antes de ir para o lado.
func _hop(target_x: float, lateral_delay: int = 0) -> void:
	_release_all()
	Input.action_press(&"jump")
	for frame: int in RUN_TIMEOUT_FRAMES:
		if frame == JUMP_HOLD_FRAMES:
			Input.action_release(&"jump")
		var dx: float = target_x - _player.global_position.x
		if absf(dx) <= ARRIVE_TOLERANCE or frame < lateral_delay:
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
