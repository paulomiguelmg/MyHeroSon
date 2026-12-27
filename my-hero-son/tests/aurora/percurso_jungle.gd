extends Node

## Ensaio opcional da campanha. A árvore troca as salas originais e preserva
## os PV de uma para outra. O robô só envia comandos, inclusive na Rainha.
## godot --headless --fixed-fps 60 --path my-hero-son res://tests/aurora/percurso_jungle.tscn

const ROOMS := [
	"room_jungle_01", "room_jungle_02", "room_jungle_03",
	"room_jungle_04", "room_jungle_05", "room_boss_tiger",
]
const KEYS := [&"move_right", &"jump", &"dash", &"shoot"]
const ROUTE_SEED := 3519
const ROOM_LIMIT := 6500
const STUCK_LIMIT := 230
const LEDGES := {
	1: [155],
	2: [762, 932, 3562, 3710, 5700, 5848, 7048, 7186, 7330],
	3: [1075, 1228, 3160, 4998, 5140],
	5: [1550],
}
const SLOT_STOPS := ["JackpotVIP", "JackpotFinal", "JackpotCofre"]
const SAFE_GAP := 157.0
const QUEEN_RANGE := 830.0

var _ticks := 0
var _hits := 0
var _jump := 0
var _dashed := false
var _player: Player


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var tree := get_tree()
	# Este nó permanece na raiz durante as transições reais da campanha.
	tree.current_scene = null
	GameState.save_path = "user://test_jungle_route_%d.json" % OS.get_process_id()
	GameState.reset()
	seed(ROUTE_SEED)
	for action: StringName in InputMap.get_actions():
		InputMap.action_erase_events(action)
	tree.change_scene_to_file("res://levels/rooms/room_jungle_01.tscn")
	await tree.scene_changed
	var passed := await _play()
	_release()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("PASSOU: " if passed else "FALHOU: ", "Recepção ao Santuário em %d passos, %d impactos" % [_ticks, _hits])
	await TestExit.finish(tree, 0 if passed else 1)


func _play() -> bool:
	var tree := get_tree()
	for index in ROOMS.size():
		var room := tree.current_scene as Room
		if not room or room.scene_file_path.get_file().get_basename() != ROOMS[index]:
			return false
		_player = room.player
		var health := _player.get_health()
		if _player.form.id != &"base" or health.is_dead():
			return false
		health.damaged.connect(_hurt)
		print("%s   %d PV   %.1f s   farol %s" % [ROOMS[index], health.current_health,
				float(_ticks) / Engine.physics_ticks_per_second, GameState.checkpoint_entry])
		if room is BossArena:
			# Espera o fade para não fechar a árvore no meio da troca.
			while RoomTransition.is_active():
				await tree.physics_frame
			return GameState.has_flag(&"subboss_jungle_mother") and not room.exit_door.active \
					and GameState.is_checkpoint(room.scene_file_path, &"start")
		if not await _cross(room, index + 1):
			return false
		_release()
		if not tree.current_scene:
			await tree.scene_changed
	return false


func _cross(room: Room, number: int) -> bool:
	_jump = 0
	_dashed = false
	var queen := room.get_node_or_null("JungleMother") as BossJungleMother
	var last := -1.0
	var stuck := 0
	for tick in ROOM_LIMIT:
		_ticks += 1
		if get_tree().current_scene != room:
			return true
		if _player.get_health().is_dead():
			return false
		var x := _player.position.x
		stuck = stuck + 1 if absf(x - last) < 0.01 else 0
		last = x
		if stuck > STUCK_LIMIT and number != 4:
			print("Sem avanço em ", _player.position)
			return false
		if is_instance_valid(queen) and x >= QUEEN_RANGE and not queen.health.is_dead():
			# Acertar o coração alto em saltos curtos, sem desativar o escudo.
			Input.action_release(&"move_right")
			if tick % 45 == 0:
				Input.action_press(&"jump")
			if tick % 45 >= 16:
				Input.action_release(&"jump")
			if tick % 4 == 0:
				Input.action_press(&"shoot")
			if tick % 4 == 2:
				Input.action_release(&"shoot")
		else:
			_advance(room, number, tick, x)
		await get_tree().physics_frame
	return false


func _advance(room: Room, number: int, tick: int, x: float) -> void:
	if tick > 12 and not _waiting(room, x):
		Input.action_press(&"move_right")
	else:
		Input.action_release(&"move_right")
	if tick % 85 == 5:
		Input.action_press(&"shoot")
	if tick % 85 == 79:
		Input.action_release(&"shoot")
	if _jump > 0:
		_jump -= 1
		if _jump == 0:
			Input.action_release(&"jump")
	elif _player.is_on_floor() and _should_jump(number, x):
		_jump = 23
		Input.action_press(&"jump")
	if number == 3 and x > 2515 and not _dashed:
		Input.action_press(&"dash")
		_dashed = true
	if _dashed and x > 2656:
		Input.action_release(&"dash")


func _waiting(room: Room, x: float) -> bool:
	var sign_post := room.get_node_or_null("Letreiro")
	if sign_post and x >= sign_post.position.x - 105 and x < sign_post.position.x \
			and sign_post.state != sign_post.State.LANDED:
		return true
	for path: String in SLOT_STOPS:
		var box := room.get_node_or_null(path)
		if box and box.position.x - x < SAFE_GAP and box.position.x > x and box.state != box.Roll.SCRAP:
			return true
	return false


func _should_jump(number: int, x: float) -> bool:
	if _player.test_move(_player.global_transform, Vector2(4, 0)):
		return true
	if number == 3 and x > 2492 and x < 2556:
		return true
	for ledge: int in LEDGES.get(number, []):
		if x > ledge and x < ledge + 15:
			return true
	return false


func _hurt(amount: int, _source: Vector2) -> void:
	_hits += 1
	print("Impacto em ", _player.position.round(), "   -", amount, " PV")


func _release() -> void:
	for action: StringName in KEYS:
		Input.action_release(action)
