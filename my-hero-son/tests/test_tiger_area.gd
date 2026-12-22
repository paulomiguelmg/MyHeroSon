extends Node

## Teste automático da área do Tigre (room_city_02 a 06 e a sala secreta):
##   godot --headless --path my-hero-son res://tests/test_tiger_area.tscn
## Confere:
## - a ordem das portas: fase -> 02 -> 03 -> 04 -> 05 -> 06 -> selva (e de volta;
##   a selva, até o Tigre, tem o próprio teste: test_jungle_area);
## - cada entrada fica fora das saídas da própria sala e, se não for de
##   borda, em cima de um tile; inimigos em pé no chão ou apoiados;
## - os faróis (checkpoints) da subida e do prédio da arena;
## - o segredo da 03: a chaminé de paredes lisas só se sobe escalando
##   (Forma Tigre); as Formas sem escalada (base e Girafa, a que pula mais)
##   não chegam lá nem com pulo e wall-jump; a cápsula da sala secreta
##   aumenta a vida máxima (e vale para as próximas salas e no save);
## - as rotas: um "robô" segura as setas e aperta pulo como um jogador e
##   atravessa cada sala com a Forma base, ida e volta (sem inimigos).

const CITY_01: String = "res://levels/rooms/room_city_01.tscn"
const ROOM_02: String = "res://levels/rooms/room_city_02.tscn"
const ROOM_03: String = "res://levels/rooms/room_city_03.tscn"
const ROOM_04: String = "res://levels/rooms/room_city_04.tscn"
const ROOM_05: String = "res://levels/rooms/room_city_05.tscn"
const ROOM_06: String = "res://levels/rooms/room_city_06.tscn"
const SECRET: String = "res://levels/rooms/room_city_secret.tscn"
const JUNGLE_01: String = "res://levels/rooms/room_jungle_01.tscn"
const AREA: Array[String] = [ROOM_02, ROOM_03, ROOM_04, ROOM_05, ROOM_06, SECRET]
const TIGER_FORM: FormData = preload("res://data/forms/tiger_form.tres")
const GIRAFFE_FORM: FormData = preload("res://data/forms/giraffe_form.tres")
## Chaminé lisa da 03: chão do corredor, chão do túnel do segredo e x da
## parede lisa da direita (a que se escala).
const SECRET_FLOOR_Y: float = 2160.0
const SECRET_TUNNEL_Y: float = 2016.0
const SECRET_WALL_X: float = 576.0
## Quadros tentando subir sem escalada (pulos e wall-jumps).
const NO_CLIMB_TRY_FRAMES: int = 240
const TEST_SAVE_PATH: String = "user://test_tiger_area_save.json"
const WORLD_LAYER: int = 1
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
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(240)
	await get_tree().process_frame
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	_test_chain()
	await _test_rooms_sanity()
	await _test_checkpoints()
	await _test_secret_climb()
	await _test_capsule()
	await _test_falcons()
	await _test_clock_falls()
	await _test_routes()


# ---------------------------------------------------------------------------
# Ligações
# ---------------------------------------------------------------------------
## Cada porta (cena, nó) leva à sala e à entrada esperadas.
func _test_chain() -> void:
	var expected: Array = [
		[CITY_01, "ExitDoor", ROOM_02, &"from_city_01"],
		[ROOM_02, "DoorToCity01", CITY_01, &"from_city_02"],
		[ROOM_02, "ExitRight", ROOM_03, &"from_city_02"],
		[ROOM_03, "ExitLeft", ROOM_02, &"from_city_03"],
		[ROOM_03, "ExitTop", ROOM_04, &"from_city_03"],
		[ROOM_03, "ExitSecret", SECRET, &"from_city_03"],
		[SECRET, "ExitLeft", ROOM_03, &"from_secret"],
		[ROOM_04, "ExitLeft", ROOM_03, &"from_city_04"],
		[ROOM_04, "ExitCrater", ROOM_05, &"from_city_04"],
		[ROOM_05, "DoorToCity04", ROOM_04, &"from_city_05"],
		[ROOM_05, "DoorToCity06", ROOM_06, &"from_city_05"],
		[ROOM_06, "DoorToCity05", ROOM_05, &"from_city_06"],
		[ROOM_06, "DoorToJungle", JUNGLE_01, &"from_city_06"],
		[JUNGLE_01, "DoorToCity06", ROOM_06, &"from_jungle_01"],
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
# Checkpoints, parede rachada e cápsula
# ---------------------------------------------------------------------------
func _test_checkpoints() -> void:
	for pair: Array in [[ROOM_03, &"climb"], [ROOM_06, &"top"]]:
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


func _test_secret_climb() -> void:
	GameState.reset()
	await _open(ROOM_03, true)
	_check(_room.get_node_or_null("CrackedWall") == null, "a parede rachada saiu da 03")
	var wall: SmoothWall = _room.get_node("SmoothWallRight") as SmoothWall
	_check(wall != null and wall.wall_size.y >= 144.0, "a parede lisa da chaminé tem 144 px")
	# Formas sem escalada: pulam e tentam wall-jump na chaminé, sem chegar.
	for form: FormData in [_player.form, GIRAFFE_FORM]:
		if form != _player.form:
			_check(_player.get_form_component().switch_to(form), "troca para a Forma %s" % form.display_name)
		await _place(Vector2(SECRET_WALL_X - form.body_size.x / 2.0 - 1.0, SECRET_FLOOR_Y))
		_check(_player.is_touching_wall(1) and not _player.can_grip_wall(1),
			"%s: encosta na parede lisa, mas a mão escorrega" % form.display_name)
		var best_y: float = await _try_climb_without_claws()
		_check(best_y > SECRET_TUNNEL_Y + 4.0,
			"%s não chega ao túnel do segredo (pés no máximo em y %.0f)" % [form.display_name, best_y])
		_check(_player.get_state_name() != PlayerState.WALL_SLIDE, "%s não desliza na parede lisa" % form.display_name)
	# Forma Tigre: segura o especial e sobe escalando até o túnel.
	_check(_player.get_form_component().switch_to(TIGER_FORM), "troca para a Forma Tigre")
	await _place(Vector2(SECRET_WALL_X - 20.0, SECRET_FLOOR_Y))
	Input.action_press(&"move_right")
	Input.action_press(&"special")
	Input.action_press(&"move_up")
	var climbed: bool = false
	for frame: int in RUN_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		climbed = climbed or _player.get_state_name() == PlayerState.WALL_CLIMB
		if _player.is_on_floor() and _player.global_position.y < SECRET_FLOOR_Y - 1.0:
			break
	_release_all()
	await _wait_floor()
	_check(climbed, "a Forma Tigre crava as garras na parede lisa")
	_check_floor(SECRET_TUNNEL_Y, "a Forma Tigre escala e sobe na borda do túnel")
	await _run_to(600.0)
	_check_at(600.0, SECRET_TUNNEL_Y, "o túnel leva à saída da sala secreta")
	await _close()


## Robô sem garras: pula, segura contra a parede e aperta pulo de novo
## (wall-jump) várias vezes. Devolve o ponto mais alto dos pés.
func _try_climb_without_claws() -> float:
	_release_all()
	var best_y: float = _player.global_position.y
	for frame: int in NO_CLIMB_TRY_FRAMES:
		Input.action_press(&"move_right")
		if frame % 30 < JUMP_HOLD_FRAMES:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		best_y = minf(best_y, _player.global_position.y)
	_release_all()
	await _wait_floor()
	return best_y


func _test_capsule() -> void:
	GameState.reset()
	await _open(SECRET, true)
	var capsule: HealthCapsule = _room.get_node("HealthCapsule") as HealthCapsule
	var health: HealthComponent = _player.get_health()
	var base_max: int = health.max_health
	var bonus: int = capsule.health_bonus
	_check(bonus > 0, "a cápsula aumenta a vida máxima (+%d)" % bonus)
	health.set_current(3)
	# O herói vai até a cápsula andando (sobe no pedestal sozinho).
	await _run_to(capsule.global_position.x)
	await _physics_frames(5)
	_check(not is_instance_valid(capsule), "a cápsula some ao ser coletada")
	_check(health.max_health == base_max + bonus and health.current_health == health.max_health,
		"vida máxima %d -> %d e vida cheia" % [base_max, health.max_health])
	_check(GameState.max_health_bonus == bonus and GameState.has_flag(&"capsule_city_secret"),
		"o GameState guarda a cápsula e o bônus")
	await _close()
	# Sala seguinte (ou a mesma de novo): bônus vale e a cápsula não volta.
	await _open(SECRET, false)
	await _physics_frames(2)
	_check(_room.get_node_or_null("HealthCapsule") == null, "a cápsula não aparece de novo")
	_check(_player.get_health().max_health == base_max + bonus, "a vida máxima maior vale nas próximas salas")
	await _close()
	# Save: grava e lê o bônus e as marcas.
	_check(GameState.save_game(), "save com a cápsula")
	GameState.reset()
	_check(GameState.load_game() and GameState.max_health_bonus == bonus
		and GameState.has_flag(&"capsule_city_secret"), "o save guarda a cápsula e o bônus")
	GameState.delete_save()
	GameState.reset()


# ---------------------------------------------------------------------------
# Rotas (robô com a Forma base)
# ---------------------------------------------------------------------------
## Os voadores atacam sobre sete apoios firmes. Verifica a mira com todos
## ativos e o dano real do mergulho contra um jogador que não reage.
func _test_falcons() -> void:
	await _open(ROOM_03, false)
	_player.hit_stop_enabled = false
	var health := _player.get_health()
	var drones: Array[PatrolDrone] = []
	for child in _room.get_children():
		if child is PatrolDrone:
			drones.append(child)
	var floors := [2096, 1536, 1408, 1104, 832, 640, 400]
	_check(drones.size() == floors.size(), "03: sete patrulhas aéreas")
	for spot in ["EntryFromCity02", "EntryFromSecret", "EntryFromCity04", "Checkpoint"]:
		await _place((_room.get_node(spot) as Node2D).position)
		await _physics_frames(80)
		var clear := true
		for drone in drones:
			clear = clear and drone.get_mode() == PatrolDrone.Mode.PATROL
		_check(clear and health.current_health == health.max_health, "03: zona segura em " + spot)
	for i in mini(drones.size(), floors.size()):
		var drone := _room.get_node("Falcao%d" % (i+1)) as PatrolDrone
		await _place(Vector2(drone.get_home().x, floors[i]))
		await _physics_frames(16)
		_check(drone.get_mode() == PatrolDrone.Mode.WARN and health.current_health == health.max_health,
				"03: %s avisa antes do ataque" % drone.name)
		await _physics_frames(48)
		_check(health.current_health == health.max_health - 2,
				"03: %s acerta o alvo parado" % drone.name)
		health.heal(2)
		await _physics_frames(35)
	await _close()


func _test_clock_falls() -> void:
	await _open(ROOM_03, true)
	# Pulo cheio, sem impulso, da ponta da viga diante do relógio.
	await _place(Vector2(365,1280))
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	await _physics_frames(JUMP_HOLD_FRAMES)
	Input.action_release(&"jump")
	await _wait_floor()
	_release_all()
	_check_floor(1936., "03: sem dash perde o vão de 128 px e cai no primeiro poço")
	await _wall_climb(1, 1580.)
	await _hold_until_floor(-1)
	_check_floor(1600., "03: consegue escalar de novo após a queda")
	await _run_to(456., false)
	await _hop(390.)
	_check_floor(1536., "03: consegue retomar a subida após errar")
	for row: int in [92, 73, 29, 17]:
		var deck := _room.get_node("Relogio/Laje%d" % row) as StaticBody2D
		var top := deck.global_position
		await _place(top - Vector2(0,6))
		await _physics_frames(20)
		_check_floor(top.y, "03: a laje %d sustenta o pouso durante o aviso" % row)
		await _physics_frames(50)
		_check(_player.position.y > top.y + 16., "03: a laje %d desaba se esperar" % row)
		await _physics_frames(310)
		await _place(top - Vector2(0,6))
		_check_floor(top.y, "03: a laje %d volta a sustentar o jogador" % row)
	await _close()


func _test_routes() -> void:
	GameState.reset()
	# 02: avenida, ida e volta.
	await _open(ROOM_02, true)
	await _place(Vector2(56, 272))
	await _run_to(1480.0)
	_check_at(1480.0, 272.0, "02: atravessa a avenida até a saída da direita")
	await _run_to(60.0)
	_check_at(60.0, 272.0, "02: volta até a porta da fase")
	await _close()

	# 03: uma única subida desde a rua até o telhado, sem reposicionar.
	await _open(ROOM_03, true)
	await _hop(150.)
	_check_floor(2096., "03: sobe na viga da entrada")
	await _run_to(212.)
	await _hop(282.)
	_check_floor(2032., "03: laje baixa")
	await _run_to(374.)
	await _hop(430.)
	_check_floor(1968., "03: chega à viga do poço")
	await _run_to(456.)
	await _hop(500.)
	_check_floor(1936., "03: entra embaixo do pilar")
	await _run_to(590.)
	await _wall_climb(1, 1580.)
	await _hold_until_floor(-1)
	_check_floor(1600., "03: sai do primeiro poço")
	await _step(456, 390, 96)
	await _step(328, 262, 92)
	await _step(200, 138, 88)
	await _step(148, 214, 84)
	await _step(248, 313, 80)
	await _step(344, 528, 77, true)
	await _step(504, 440, 73)
	await _step(392, 326, 69)
	await _step(264, 200, 65)
	await _run_to(50.)
	_check(GameState.is_checkpoint(ROOM_03, &"climb"), "03: cruza o farol a caminho das máquinas")
	await _wall_climb(-1, 790.)
	await _hold_until_floor(1)
	_check_floor(832., "03: sai do segundo poço")
	await _step(312, 378, 48)
	await _step(408, 474, 44)
	await _step(472, 407, 40)
	await _step(350, 162, 37, true)
	await _step(136, 75, 33)
	await _step(104, 170, 29)
	await _step(232, 298, 25)
	await _step(314, 504, 21, true)
	await _step(472, 406, 17)
	await _step(336, 270, 13)
	await _step(240, 428, 10, true)
	await _run_to(600.)
	_check_at(600., 160., "03: chega à saída do alto")
	# As laterais abertas permitem descer sem esperar que as lajes voltem.
	await _run_to(44., false)
	await _run_to(386., false)
	await _run_to(44., false)
	_check_floor(SECRET_FLOOR_Y, "03: desce de volta até o chão")
	await _run_to(540.)
	_check_at(540., SECRET_FLOOR_Y, "03: chega à chaminé lisa do segredo")
	await _place(Vector2(600., SECRET_TUNNEL_Y))
	await _run_to(450., false)
	_check_at(450., SECRET_FLOOR_Y, "03: da sala secreta, desce pela chaminé até o chão")
	await _close()

	# 04: telhados, ida (até a cratera) e volta (escada de incêndio).
	await _open(ROOM_04, true)
	await _place(Vector2(72, 256))
	await _run_to(1350.0)
	_check_at(1350.0, 256.0, "04: atravessa os telhados")
	await _run_to(1560.0, false)
	_check_at(1560.0, 480.0, "04: desce à rua perto da cratera")
	await _hop(1496.0)
	_check_floor(416.0, "04: escada de incêndio 1")
	await _run_to(1480.0)
	await _hop(1430.0)
	_check_floor(352.0, "04: escada de incêndio 2")
	await _run_to(1415.0)
	await _hop(1380.0)
	_check_floor(304.0, "04: escada de incêndio 3")
	await _hop(1330.0)
	_check_floor(256.0, "04: volta ao telhado")
	await _run_to(760.0)
	_check_floor(288.0, "04: volta até o prédio 3")
	await _hop(704.0)
	_check_floor(288.0, "04: pula na pedra de apoio")
	await _run_to(696.0)
	await _hop(620.0)
	_check_floor(224.0, "04: sobe no prédio 2")
	await _run_to(80.0)
	_check_at(80.0, 256.0, "04: volta até a saída da esquerda")
	# quem cai no vão 2 sobe pelas vigas
	await _place(Vector2(740, 480))
	await _wall_climb(-1, 270.0)
	await _hold_until_floor(1)
	_check_floor(288.0, "04: do vão 2, escala até o prédio 3")
	# quem cai no vão 1 sobe escalando as paredes
	await _place(Vector2(368, 480))
	await _wall_climb(1, 210.0)
	await _hold_until_floor(1)
	_check_floor(224.0, "04: do vão 1, escala até o prédio 2")
	await _close()

	# 05: túnel.
	await _open(ROOM_05, true)
	await _place(Vector2(112, 32), false)
	await _run_to(1180.0)
	_check_at(1180.0, 272.0, "05: cai da cratera e atravessa o túnel")
	await _run_to(60.0)
	_check_at(60.0, 272.0, "05: volta até a escada da rua")
	await _close()

	# 06: prédio da arena, subindo andar por andar.
	await _open(ROOM_06, true)
	await _place(Vector2(88, 560))
	await _run_to(640.0)
	await _hop(680.0, LATERAL_DELAY_FRAMES)
	_check_floor(496.0, "06: viga do térreo")
	await _run_to(664.0)
	await _hop(590.0)
	_check_floor(432.0, "06: 2º andar")
	await _run_to(128.0)
	await _hop(96.0, LATERAL_DELAY_FRAMES)
	_check_floor(368.0, "06: viga do 2º andar")
	await _hop(185.0)
	_check_floor(304.0, "06: 3º andar")
	await _run_to(640.0)
	await _hop(680.0, LATERAL_DELAY_FRAMES)
	_check_floor(240.0, "06: viga do 3º andar")
	await _run_to(664.0)
	await _hop(590.0)
	_check_floor(176.0, "06: último andar (farol e porta da selva)")
	await _run_to(80.0)
	_check_at(80.0, 176.0, "06: chega à porta da selva")
	# volta da arena: desce até a porta do túnel
	await _run_to(700.0, false)
	await _run_to(100.0, false)
	await _run_to(700.0, false)
	await _run_to(60.0, false)
	_check_at(60.0, 560.0, "06: desce de volta até o térreo")
	await _close()


# ---------------------------------------------------------------------------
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
			if child is SoldierWalker or child is Turret or child is PatrolDrone:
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


func _step(launch: int, target: int, row: int, dash: bool = false) -> void:
	await _run_to(launch, false)
	await _hop(target, 0, dash)
	_check_floor(row * 16., "03: pousa na fila %d" % row)


## Pulo cheio na hora, indo para `target_x` (solta a seta ao chegar no x).
## `lateral_delay`: quadros subindo reto antes de ir para o lado (para
## subir numa viga fina logo acima, sem bater a cabeça embaixo dela).
func _hop(target_x: float, lateral_delay: int = 0, dash: bool = false) -> void:
	_release_all()
	Input.action_press(&"jump")
	for frame: int in RUN_TIMEOUT_FRAMES:
		if dash and frame == 19:
			Input.action_press(&"dash")
		if frame == JUMP_HOLD_FRAMES:
			Input.action_release(&"dash")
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
