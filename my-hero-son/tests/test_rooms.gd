extends Node

## Teste automático das salas, checkpoint e save:
##   godot --headless --path my-hero-son res://tests/test_rooms.tscn
## Confere: novo jogo começa na entrada `start`; o checkpoint acende, vira o
## ponto de retorno e grava; morrer volta ao checkpoint com a vida cheia;
## a porta leva para a entrada certa da sala certa, com fade, jogo pausado
## no meio, câmera já presa na sala nova e a Forma e a vida mantidas;
## entrada de borda mantém o movimento no ar; morrer na arena recomeça a
## luta na entrada; o save escreve e lê de volta (arquivo de teste próprio).

const CITY: String = "res://levels/rooms/room_city_01.tscn"
const TIGER: String = "res://levels/rooms/room_boss_tiger.tscn"
const GIRAFFE: String = "res://levels/rooms/room_boss_giraffe.tscn"
const BAT: String = "res://levels/rooms/room_boss_bat.tscn"
## Arena da Águia (base aérea; a porta de volta leva à room_airbase_05).
const EAGLE: String = "res://levels/rooms/room_boss_eagle.tscn"
## Área do Tigre (entre a fase e a arena): a cidade (02 a 06) e a selva.
const AREA_FIRST: String = "res://levels/rooms/room_city_02.tscn"
const AREA_LAST: String = "res://levels/rooms/room_jungle_05.tscn"
## Entrada da última sala usada para pular o meio da área.
const AREA_LAST_ENTRY: StringName = &"from_jungle_04"
const AREA: Array[String] = [
	"res://levels/rooms/room_city_02.tscn", "res://levels/rooms/room_city_03.tscn",
	"res://levels/rooms/room_city_04.tscn", "res://levels/rooms/room_city_05.tscn",
	"res://levels/rooms/room_city_06.tscn", "res://levels/rooms/room_city_secret.tscn",
	"res://levels/rooms/room_jungle_01.tscn", "res://levels/rooms/room_jungle_02.tscn",
	"res://levels/rooms/room_jungle_03.tscn", "res://levels/rooms/room_jungle_04.tscn",
	"res://levels/rooms/room_jungle_05.tscn",
]
## Arranha-céu (entre a arena do Tigre e a cobertura da Girafa).
const TOWER: Array[String] = [
	"res://levels/rooms/room_tower_01.tscn", "res://levels/rooms/room_tower_02.tscn",
	"res://levels/rooms/room_tower_03.tscn", "res://levels/rooms/room_tower_04.tscn",
	"res://levels/rooms/room_tower_05.tscn",
]
## Mina (área do Rinoceronte, entra-se pelo poço da room_city_05).
const MINE: Array[String] = [
	"res://levels/rooms/room_mine_01.tscn", "res://levels/rooms/room_mine_02.tscn",
	"res://levels/rooms/room_mine_03.tscn", "res://levels/rooms/room_mine_04.tscn",
	"res://levels/rooms/room_mine_05.tscn", "res://levels/rooms/room_boss_rhino.tscn",
]
## Base aérea (área da Águia, entra-se pela porta no alto da room_city_04).
const AIRBASE: Array[String] = [
	"res://levels/rooms/room_airbase_01.tscn", "res://levels/rooms/room_airbase_02.tscn",
	"res://levels/rooms/room_airbase_03.tscn", "res://levels/rooms/room_airbase_04.tscn",
	"res://levels/rooms/room_airbase_05.tscn", "res://levels/rooms/room_boss_eagle.tscn",
]
## Central da Polícia (área da dupla, entra-se pela sacada da room_city_02).
const POLICE: Array[String] = [
	"res://levels/rooms/room_police_01.tscn", "res://levels/rooms/room_police_02.tscn",
	"res://levels/rooms/room_police_03.tscn", "res://levels/rooms/room_police_04.tscn",
	"res://levels/rooms/room_police_05.tscn", "res://levels/rooms/room_boss_police.tscn",
]
## Save só deste teste (nunca o do dono).
const TEST_SAVE_PATH: String = "user://test_rooms_save.json"
const BAT_FORM: FormData = preload("res://data/forms/bat_form.tres")
## Limite de quadros esperando uma troca de sala.
const TRANSITION_TIMEOUT_FRAMES: int = 600
const SETTLE_FRAMES: int = 10

var _failures: int = 0
## Durante a última troca: o jogo ficou pausado e a tela ficou preta?
var _saw_paused: bool = false
var _max_fade: float = 0.0


func _ready() -> void:
	# o teste roda mesmo com o jogo pausado (a troca de sala pausa)
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.save_path = TEST_SAVE_PATH
	GameState.delete_save()
	await get_tree().process_frame
	# A cena atual vira um nó vazio: trocar de sala troca ele, não o teste.
	var placeholder: Node = Node.new()
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder
	await _run()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	await _test_new_game_and_checkpoint()
	await _test_death_returns_to_checkpoint()
	await _test_door_to_tiger()
	await _test_arena_retry()
	await _test_air_entry()
	_test_save_round_trip()
	_test_links()
	await _test_doors_after_victory()


func _test_new_game_and_checkpoint() -> void:
	GameState.reset()
	GameState.new_game(CITY)
	get_tree().change_scene_to_file(CITY)
	await get_tree().scene_changed
	await _physics_frames(SETTLE_FRAMES)
	var room: Room = get_tree().current_scene as Room
	var player: Player = room.player
	var start: RoomEntry = room.find_entry(&"start")
	_check(start != null and player.global_position.distance_to(start.global_position) < 2.0,
		"novo jogo: o herói nasce na entrada start da fase")
	_check(GameState.is_room_visited(CITY), "a fase fica marcada como visitada")

	var checkpoint: Checkpoint = room.get_node("Checkpoint") as Checkpoint
	_check(not checkpoint.is_lit(), "checkpoint começa apagado")
	_check(not GameState.has_save(), "ainda não há save")
	player.global_position = checkpoint.global_position
	await _physics_frames(SETTLE_FRAMES)
	_check(checkpoint.is_lit(), "checkpoint acende ao encostar")
	_check(GameState.is_checkpoint(CITY, checkpoint.entry_id), "checkpoint vira o ponto de retorno")
	_check(GameState.has_save(), "ativar o checkpoint grava o save")
	# Anda para longe do checkpoint antes do próximo teste.
	player.global_position = start.global_position


func _test_death_returns_to_checkpoint() -> void:
	var player: Player = (get_tree().current_scene as Room).player
	var health: HealthComponent = player.get_health()
	health.invulnerable = false
	health.take_damage(health.max_health, player.global_position)
	_check(health.is_dead(), "o herói morre")
	await _wait_transition()
	var room: Room = get_tree().current_scene as Room
	player = room.player
	var checkpoint: Checkpoint = room.get_node("Checkpoint") as Checkpoint
	_check(room.scene_file_path == CITY, "morrer volta para a sala do checkpoint")
	_check(player.global_position.distance_to(checkpoint.global_position) < 2.0,
		"morrer volta no ponto do checkpoint")
	_check(player.get_health().current_health == player.get_health().max_health, "volta com a vida cheia")
	_check(checkpoint.is_lit(), "o checkpoint continua aceso ao voltar")


func _test_door_to_tiger() -> void:
	var room: Room = get_tree().current_scene as Room
	var player: Player = room.player
	_check(player.get_form_component().switch_to(BAT_FORM), "troca para a Forma Morcego antes da porta")
	player.get_health().set_current(5)
	var door: SceneDoor = room.get_node("ExitDoor") as SceneDoor
	player.global_position = door.global_position
	await _wait_transition()
	_check(_saw_paused, "troca de sala: o jogo fica pausado no meio (ninguém age)")
	_check(_max_fade >= 0.99, "troca de sala: a tela escurece (fade)")
	var area_room: Room = get_tree().current_scene as Room
	_check(area_room != null and area_room.scene_file_path == AREA_FIRST, "a porta da fase leva à área do Tigre")
	_check(area_room.player.global_position.distance_to(area_room.find_entry(&"from_city_01").global_position) < 2.0,
		"chega na entrada from_city_01")
	_check(area_room.player.form.id == BAT_FORM.id and area_room.player.get_health().current_health == 5,
		"Forma e vida mantidas na área")
	# Pula o meio da área: vai direto ao portão da selva e usa a porta do Tigre.
	RoomTransition.go(get_tree(), RoomArrival.from_player(area_room.player, AREA_LAST, AREA_LAST_ENTRY))
	await _wait_transition()
	room = get_tree().current_scene as Room
	player = room.player
	door = room.get_node("DoorToTiger") as SceneDoor
	player.global_position = door.global_position
	await _wait_transition()
	var arena: BossArena = get_tree().current_scene as BossArena
	_check(arena != null and arena.scene_file_path == TIGER, "a porta do portão da selva leva à arena do Tigre")
	player = arena.player
	var entry: RoomEntry = arena.find_entry(&"start")
	_check(player.global_position.distance_to(entry.global_position) < 2.0, "o herói chega na entrada certa")
	_check(player.facing == entry.facing, "o herói chega virado para dentro da sala")
	_check(player.form.id == BAT_FORM.id, "a Forma é mantida entre as salas")
	_check(player.get_health().current_health == 5, "a vida é mantida entre as salas")
	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	_check(camera.limit_right == arena.fight_camera_limits.end.x, "câmera presa nos limites da arena")
	_check(GameState.is_checkpoint(TIGER, &"start"), "a entrada da arena vira o ponto de retorno")
	var back: SceneDoor = arena.get_node("DoorToJungle") as SceneDoor
	_check(not back.active and not arena.exit_door.active, "portas da arena fechadas durante a luta")


func _test_arena_retry() -> void:
	var arena: BossArena = get_tree().current_scene as BossArena
	var player: Player = arena.player
	player.global_position = Vector2(300, 240)
	await _physics_frames(2)
	var health: HealthComponent = player.get_health()
	health.invulnerable = false
	health.take_damage(health.max_health, player.global_position)
	await _wait_transition()
	arena = get_tree().current_scene as BossArena
	_check(arena.scene_file_path == TIGER, "morrer na arena recomeça a luta na própria arena")
	_check(arena.player.global_position.distance_to(arena.find_entry(&"start").global_position) < 2.0,
		"recomeça na entrada da arena")
	_check(arena.player.get_health().current_health == arena.player.get_health().max_health,
		"recomeça a luta com a vida cheia")
	_check(arena.player.form.id == BAT_FORM.id, "recomeça com a mesma Forma")


## Entrada de borda: quem sai pulando entra no ar, subindo.
func _test_air_entry() -> void:
	var scene: PackedScene = load(CITY) as PackedScene
	var room: Room = scene.instantiate() as Room
	var entry: RoomEntry = RoomEntry.new()
	entry.entry_id = &"test_air"
	entry.keep_air_motion = true
	entry.facing = -1
	entry.position = Vector2(400, 200)
	room.add_child(entry)
	var arrival: RoomArrival = RoomArrival.to_entry(CITY, &"test_air")
	arrival.velocity = Vector2(150, -250)
	GameState.pending_arrival = arrival
	add_child(room)
	var player: Player = room.player
	_check(player.global_position.distance_to(entry.global_position) < 1.0, "borda: chega no marcador")
	_check(is_equal_approx(player.velocity.y, -250.0), "borda: mantém a velocidade vertical")
	_check(player.facing == -1, "borda: virado para o lado da entrada")
	await _physics_frames(3)
	_check(not player.is_on_floor() and player.global_position.y < entry.global_position.y,
		"borda: continua subindo no ar")
	room.queue_free()
	await _physics_frames(2)


func _test_save_round_trip() -> void:
	GameState.reset()
	GameState.save_path = TEST_SAVE_PATH
	GameState.unlock_form(BAT_FORM)
	GameState.mark_boss_defeated(&"tiger")
	GameState.mark_room_visited(CITY)
	GameState.checkpoint_scene = GIRAFFE
	GameState.checkpoint_entry = &"start"
	GameState.hero_form_id = BAT_FORM.id
	_check(GameState.save_game(), "save: grava o arquivo")
	GameState.reset()
	_check(not GameState.is_boss_defeated(&"tiger"), "save: reset apaga a memória")
	var scene: String = GameState.continue_game()
	_check(scene == GIRAFFE, "save: continuar leva à sala do checkpoint")
	_check(GameState.is_boss_defeated(&"tiger") and GameState.is_form_unlocked(BAT_FORM),
		"save: chefes vencidos e Formas voltam")
	_check(GameState.is_room_visited(CITY), "save: salas visitadas voltam")
	var arrival: RoomArrival = GameState.pending_arrival
	_check(arrival != null and arrival.entry_id == &"start" and arrival.form_id == BAT_FORM.id,
		"save: chega no checkpoint com a Forma salva")
	var text: String = FileAccess.get_file_as_string(TEST_SAVE_PATH)
	var data: Dictionary = JSON.parse_string(text)
	_check(int(data["version"]) == GameState.SAVE_VERSION, "save: o arquivo tem a versão")
	# Save de uma versão mais nova do jogo: não carrega.
	data["version"] = GameState.SAVE_VERSION + 1
	var file: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_check(not GameState.load_game(), "save: recusa versão mais nova")
	GameState.delete_save()
	_check(not GameState.has_save(), "save: apagar funciona")


## As portas ligam as salas na ordem Fase -> área do Tigre -> Tigre ->
## Girafa -> Morcego (e de volta), e cada porta aponta para uma entrada que existe.
func _test_links() -> void:
	for path: String in [CITY, TIGER, GIRAFFE, BAT] + AREA + TOWER + MINE + AIRBASE + POLICE:
		var room: Node = (load(path) as PackedScene).instantiate()
		for door: Node in room.find_children("*", "SceneDoor", true, false):
			var scene_door: SceneDoor = door as SceneDoor
			var target: Node = (load(scene_door.target_scene) as PackedScene).instantiate()
			var found: bool = false
			for node: Node in target.find_children("*", "Marker2D", true, false):
				var entry: RoomEntry = node as RoomEntry
				found = found or (entry != null and entry.entry_id == scene_door.target_entry)
			_check(found, "%s/%s leva a uma entrada que existe (%s)" % [
				path.get_file(), door.name, scene_door.target_entry])
			target.free()
		room.free()


## Chefe já vencido: a arena começa aberta (porta da frente e de volta).
func _test_doors_after_victory() -> void:
	GameState.reset()
	GameState.mark_boss_defeated(&"giraffe")
	var arena: BossArena = (load(GIRAFFE) as PackedScene).instantiate() as BossArena
	add_child(arena)
	await _physics_frames(2)
	var back: SceneDoor = arena.get_node("DoorToTower") as SceneDoor
	_check(arena.exit_door.active and back.active, "chefe vencido: as portas da arena ficam abertas")
	arena.queue_free()
	await _physics_frames(2)
	GameState.reset()


## Espera a troca de sala acabar, anotando se pausou e se escureceu.
func _wait_transition() -> void:
	_saw_paused = false
	_max_fade = 0.0
	var frames: int = 0
	while not RoomTransition.is_active() and frames < TRANSITION_TIMEOUT_FRAMES:
		await get_tree().process_frame
		frames += 1
	while RoomTransition.is_active() and frames < TRANSITION_TIMEOUT_FRAMES:
		_saw_paused = _saw_paused or get_tree().paused
		for child: Node in get_tree().root.get_children():
			if child is RoomTransition:
				_max_fade = maxf(_max_fade, (child.get_node("Fade") as ColorRect).color.a)
		await get_tree().process_frame
		frames += 1
	_check(frames < TRANSITION_TIMEOUT_FRAMES, "a troca de sala termina")
	await _physics_frames(SETTLE_FRAMES)


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASSOU: " + label)
	else:
		_failures += 1
		print("FALHOU: " + label)
