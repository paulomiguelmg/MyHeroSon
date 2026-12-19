extends Node

## Teste automático do arranha-céu (área da Girafa, room_tower_01 a 05) e
## da cobertura (room_boss_giraffe):
##   godot --headless --path my-hero-son res://tests/test_tower_area.tscn
## Confere:
## - a ordem das portas: 01 -> 02 -> 03 -> 04 -> 05 -> cobertura (e de
##   volta); a 1ª sala tem a entrada `from_tiger` e volta para a arena do Tigre;
## - cada entrada fica fora das saídas da própria sala e, se não for de
##   borda, em cima de um tile; inimigos em pé no chão ou apoiados;
## - os faróis: `shaft` (no fundo do poço do elevador) e `roof` (antes da
##   cobertura);
## - o vento dos andaimes empurra o herói só durante a rajada;
## - a geometria da luta na cobertura é a mesma de antes (o código e os
##   testes da Girafa dependem dela);
## - as rotas: um "robô" segura as setas e aperta pulo como um jogador e
##   atravessa cada sala com a Forma base, ida e volta (sem inimigos nem vento).

const TOWER_01: String = "res://levels/rooms/room_tower_01.tscn"
const TOWER_02: String = "res://levels/rooms/room_tower_02.tscn"
const TOWER_03: String = "res://levels/rooms/room_tower_03.tscn"
const TOWER_04: String = "res://levels/rooms/room_tower_04.tscn"
const TOWER_05: String = "res://levels/rooms/room_tower_05.tscn"
const TIGER: String = "res://levels/rooms/room_boss_tiger.tscn"
const GIRAFFE: String = "res://levels/rooms/room_boss_giraffe.tscn"
const AREA: Array[String] = [TOWER_01, TOWER_02, TOWER_03, TOWER_04, TOWER_05]
const TIGER_FORM: FormData = preload("res://data/forms/tiger_form.tres")
## Chapa lisa da 04 (caminho opcional da escalada): chão ao lado e topo.
const PLATE_FLOOR_Y: float = 688.0
const PLATE_TOP_Y: float = 336.0
const PLATE_RIGHT_X: float = 128.0
## Quadros tentando subir a chapa sem garras (pulos e wall-jumps).
const NO_CLIMB_TRY_FRAMES: int = 240
## Quadros subindo reto antes de encostar na chapa (a ponta dela fica no alto).
const PLATE_GRAB_DELAY_FRAMES: int = 10
const TEST_SAVE_PATH: String = "user://test_tower_area_save.json"
const WORLD_LAYER: int = 1
## Geometria da luta da Girafa (não pode mudar com o visual novo).
const ARENA_BLOCKS: Array[Rect2] = [Rect2(0, 248, 768, 22), Rect2(0, -90, 16, 338),
	Rect2(752, -90, 16, 338), Rect2(16, -90, 736, 16), Rect2(16, 120, 112, 10), Rect2(640, 120, 112, 10)]
const ARENA_STEPS: Array[Rect2] = [Rect2(200, 192, 72, 6), Rect2(340, 140, 88, 6), Rect2(496, 192, 72, 6)]
const ARENA_PERCHES: Array[Vector2] = [Vector2(72, 120), Vector2(696, 120)]
## Metade da largura e altura do herói (Forma base) para conferir as entradas.
const HERO_HALF_WIDTH: float = 8.0
const HERO_HEIGHT: float = 48.0
## Quadros segurando o pulo (pulo cheio) e limites de espera.
const JUMP_HOLD_FRAMES: int = 22
## Quadros subindo reto antes de ir para o lado (vigas finas logo acima).
const LATERAL_DELAY_FRAMES: int = 12
const RUN_TIMEOUT_FRAMES: int = 900
const LAND_TIMEOUT_FRAMES: int = 180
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
	_test_arena_geometry()
	await _test_rooms_sanity()
	await _test_checkpoints()
	await _test_wind()
	await _test_routes()
	await _test_optional_climb()


# ---------------------------------------------------------------------------
# Ligações
# ---------------------------------------------------------------------------
## Cada porta (cena, nó) leva à sala e à entrada esperadas.
func _test_chain() -> void:
	var expected: Array = [
		[TIGER, "DoorToGiraffe", TOWER_01, &"from_tiger"],
		[TOWER_01, "DoorToTiger", TIGER, &"from_giraffe"],
		[TOWER_01, "ExitRight", TOWER_02, &"from_tower_01"],
		[TOWER_02, "ExitBottom", TOWER_01, &"from_tower_02"],
		[TOWER_02, "DoorToTower03", TOWER_03, &"from_tower_02"],
		[TOWER_03, "DoorToTower02", TOWER_02, &"from_tower_03"],
		[TOWER_03, "ExitTop", TOWER_04, &"from_tower_03"],
		[TOWER_04, "ExitLeft", TOWER_03, &"from_tower_04"],
		[TOWER_04, "DoorToTower05", TOWER_05, &"from_tower_04"],
		[TOWER_05, "DoorToTower04", TOWER_04, &"from_tower_05"],
		[TOWER_05, "DoorToRoof", GIRAFFE, &"start"],
		[GIRAFFE, "DoorToTower", TOWER_05, &"from_giraffe"],
	]
	for link: Array in expected:
		var room: Node = (load(link[0]) as PackedScene).instantiate()
		var door: SceneDoor = room.get_node_or_null(NodePath(link[1])) as SceneDoor
		_check(door != null and door.target_scene == link[2] and door.target_entry == link[3],
			"%s/%s leva a %s (%s)" % [link[0].get_file(), link[1], link[2].get_file(), link[3]])
		room.free()
	# A arena do Tigre vai ser religada para a entrada `from_tiger` da 1ª sala.
	var first: Node = (load(TOWER_01) as PackedScene).instantiate()
	var has_entry: bool = false
	for node: Node in first.find_children("*", "Marker2D", true, false):
		has_entry = has_entry or (node is RoomEntry and (node as RoomEntry).entry_id == &"from_tiger")
	_check(has_entry, "a 1ª sala do prédio tem a entrada from_tiger (chegada da arena do Tigre)")
	first.free()


## O visual da cobertura é novo, mas a luta continua no mesmo lugar.
func _test_arena_geometry() -> void:
	var arena: Node = (load(GIRAFFE) as PackedScene).instantiate()
	var layout: GreyboxLayout = arena.get_node("Layout") as GreyboxLayout
	var steps: GreyboxLayout = arena.get_node("Steps") as GreyboxLayout
	_check(layout.blocks == ARENA_BLOCKS, "cobertura: chão, paredes, teto e poleiros no mesmo lugar")
	_check(steps.blocks == ARENA_STEPS and steps.one_way and steps.collision_layer == 256,
		"cobertura: degraus finos (só do herói) no mesmo lugar")
	var boss: Node = arena.get_node("BossGiraffe")
	_check(boss.get("perch_points") == ARENA_PERCHES, "cobertura: poleiros da Girafa (caixa d'água e antena)")
	_check(arena.get_node_or_null("Decor/WaterTank") != null and arena.get_node_or_null("Decor/Antenna") != null,
		"cobertura: caixa d'água e torre de antena no lugar dos poleiros")
	arena.free()


# ---------------------------------------------------------------------------
# Conferência de cada sala
# ---------------------------------------------------------------------------
func _test_rooms_sanity() -> void:
	for path: String in AREA:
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
			if child is SoldierWalker:
				_check((child as SoldierWalker).is_on_floor(), "%s: %s em pé no chão" % [label, child.name])
			elif child is Turret:
				_check(_solid_below(ground, (child as Node2D).global_position),
					"%s: %s apoiada num tile" % [label, child.name])
		await _close()


func _solid_below(ground: TileMapLayer, feet: Vector2) -> bool:
	var cell: Vector2i = ground.local_to_map(ground.to_local(feet + Vector2(0, 8)))
	return ground.get_cell_source_id(cell) != -1


# ---------------------------------------------------------------------------
# Faróis e vento
# ---------------------------------------------------------------------------
func _test_checkpoints() -> void:
	for pair: Array in [[TOWER_03, &"shaft"], [TOWER_05, &"roof"]]:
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
	await _open(TOWER_04, true)
	var winds: Array[Node] = _room.find_children("*", "WindZone", true, false)
	_check(not winds.is_empty(), "04: os andaimes têm vento")
	if winds.is_empty():
		await _close()
		return
	var wind: WindZone = winds[0] as WindZone
	await _place(Vector2(500, 688))
	# rajada longa e já no meio dela
	wind.gust_time = 30.0
	wind.calm_time = 1.0
	wind.ramp_time = 0.01
	wind.active = true
	await _physics_frames(5)
	_check(wind.get_strength() > 0.99, "04: rajada no máximo")
	var x0: float = _player.global_position.x
	await _physics_frames(WIND_TEST_FRAMES)
	var pushed: float = (x0 - _player.global_position.x) * signf(-wind.force)
	_check(pushed > WIND_MIN_PUSH, "04: a rajada empurra o herói (%.0f px em %d quadros)" % [pushed, WIND_TEST_FRAMES])
	# calmaria: não empurra
	wind.active = false
	x0 = _player.global_position.x
	await _physics_frames(WIND_TEST_FRAMES)
	_check(absf(_player.global_position.x - x0) < 1.0, "04: sem rajada, o herói fica parado")
	await _close()


## Caminho opcional da 04: a chapa lisa presa à fachada só se sobe com a
## escalada (Forma Tigre); em cima fica uma cápsula de energia.
func _test_optional_climb() -> void:
	GameState.reset()
	await _open(TOWER_04, true)
	var plate: SmoothWall = _room.get_node_or_null("SmoothPlate") as SmoothWall
	var capsule: HealthCapsule = _room.get_node_or_null("HealthCapsule") as HealthCapsule
	_check(plate != null and capsule != null, "04: chapa lisa com a cápsula em cima")
	if plate == null or capsule == null:
		await _close()
		return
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
	_check(best_y > PLATE_TOP_Y + 40.0, "04: sem garras não se sobe a chapa lisa (pés no máximo em y %.0f)" % best_y)
	_check(is_instance_valid(capsule), "04: a cápsula continua lá")
	# Forma Tigre: pula, crava as garras e sobe até a cápsula.
	_check(_player.get_form_component().switch_to(TIGER_FORM), "troca para a Forma Tigre")
	await _place(Vector2(PLATE_RIGHT_X + 11.0, PLATE_FLOOR_Y))
	# pula reto e só encosta na chapa no ar (por baixo dela dá para passar)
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
	_check(climbed, "04: a Forma Tigre crava as garras na chapa lisa")
	_check(not is_instance_valid(capsule), "04: a Forma Tigre escala e pega a cápsula lá em cima")
	await _close()
	GameState.reset()


# ---------------------------------------------------------------------------
# Rotas (robô com a Forma base)
# ---------------------------------------------------------------------------
func _test_routes() -> void:
	GameState.reset()
	# 01: térreo, ida e volta (pula o canteiro e o balcão, sobe na doca).
	await _open(TOWER_01, true)
	await _place(Vector2(88, 320))
	await _run_to(1400.0)
	_check_at(1400.0, 256.0, "01: atravessa o térreo e sobe na doca (saída)")
	await _run_to(88.0, false)
	_check_at(88.0, 320.0, "01: volta até a porta do Tigre")
	await _close()

	# 02: escritórios (espelho da room_city_06), subindo andar por andar.
	await _open(TOWER_02, true)
	await _place(Vector2(680, 560))
	await _run_to(128.0)
	await _hop(88.0, LATERAL_DELAY_FRAMES)
	_check_floor(496.0, "02: viga do térreo")
	await _run_to(104.0)
	await _hop(178.0)
	_check_floor(432.0, "02: 2º andar")
	await _run_to(640.0)
	await _hop(672.0, LATERAL_DELAY_FRAMES)
	_check_floor(368.0, "02: viga do 2º andar")
	await _hop(583.0)
	_check_floor(304.0, "02: 3º andar")
	await _run_to(128.0)
	await _hop(88.0, LATERAL_DELAY_FRAMES)
	_check_floor(240.0, "02: viga do 3º andar")
	await _run_to(104.0)
	await _hop(178.0)
	_check_floor(176.0, "02: último andar (porta do elevador)")
	await _run_to(688.0)
	_check_at(688.0, 176.0, "02: chega à porta do elevador")
	await _run_to(68.0, false)
	await _run_to(668.0, false)
	await _run_to(68.0, false)
	await _run_to(708.0, false)
	_check_at(708.0, 560.0, "02: desce de volta até a saída do térreo")
	await _close()

	# 03: poço do elevador (wall-jump), casa de máquinas e passarela.
	await _open(TOWER_03, true)
	await _place(Vector2(552, 960))
	await _run_to(40.0)
	_check_at(40.0, 960.0, "03: entra no fundo do poço por baixo do pilar")
	await _wall_climb(-1, 170.0)
	await _hold_until_floor(1)
	_check_floor(224.0, "03: escala o poço até o alto do pilar")
	await _run_to(310.0)
	await _hop(392.0)
	_check_floor(160.0, "03: sobe no degrau da passarela")
	await _run_to(600.0)
	_check_at(600.0, 160.0, "03: chega à saída do alto")
	await _run_to(300.0, false)
	await _run_to(60.0, false)
	_check_floor(960.0, "03: cai pelo poço de volta ao fundo")
	await _run_to(552.0)
	_check_at(552.0, 960.0, "03: volta até a porta dos escritórios")
	await _close()

	# 04: andaimes, escada na diagonal (sem vento).
	await _open(TOWER_04, true)
	await _place(Vector2(72, 688))
	await _run_to(140.0)
	var steps_x: Array[int] = [10, 17, 24, 31, 38, 45, 52, 59]
	for i: int in steps_x.size():
		var x0: int = steps_x[i]
		await _hop((x0 + 2.5) * 16.0)
		_check_floor((39 - i * 4) * 16.0, "04: andaime %d" % (i + 1))
		if i < steps_x.size() - 1:
			await _run_to((x0 + 5) * 16.0 - 6.0)
	await _run_to(1000.0)
	_check_at(1000.0, 176.0, "04: chega à janela de serviço lá no alto")
	await _run_to(100.0, false)
	_check_at(100.0, 688.0, "04: desce de volta até a laje")
	await _close()

	# 05: escada de serviço (desenho da room_city_06).
	await _open(TOWER_05, true)
	await _place(Vector2(88, 560))
	await _run_to(640.0)
	await _hop(680.0, LATERAL_DELAY_FRAMES)
	_check_floor(496.0, "05: viga do térreo")
	await _run_to(664.0)
	await _hop(590.0)
	_check_floor(432.0, "05: 2º patamar")
	await _run_to(128.0)
	await _hop(96.0, LATERAL_DELAY_FRAMES)
	_check_floor(368.0, "05: viga do 2º patamar")
	await _hop(185.0)
	_check_floor(304.0, "05: 3º patamar")
	await _run_to(640.0)
	await _hop(680.0, LATERAL_DELAY_FRAMES)
	_check_floor(240.0, "05: viga do 3º patamar")
	await _run_to(664.0)
	await _hop(590.0)
	_check_floor(176.0, "05: último patamar (farol e porta da cobertura)")
	await _run_to(80.0)
	_check_at(80.0, 176.0, "05: chega à porta da cobertura")
	await _run_to(700.0, false)
	await _run_to(100.0, false)
	await _run_to(700.0, false)
	await _run_to(60.0, false)
	_check_at(60.0, 560.0, "05: desce de volta até a porta dos andaimes")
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
			if child is SoldierWalker or child is Turret:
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
## `lateral_delay`: quadros subindo reto antes de ir para o lado (para
## subir numa viga fina logo acima, sem bater a cabeça embaixo dela).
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


func _dash_right() -> void:
	_release_all()
	_player.set_facing(1)
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	await _physics_frames(int(_player.form.dash_duration * Engine.physics_ticks_per_second) + 10)
	_release_all()
	await _physics_frames(5)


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
