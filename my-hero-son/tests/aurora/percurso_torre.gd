extends Node

## Ensaio contínuo a 60 Hz, com comandos da Forma Base e o save separado.
## As portas reais trocam a sala. Não há correção de posição nem de vida.
const NAMES := ["room_tower_01", "room_tower_02", "room_tower_03",
	"room_tower_04", "room_tower_05", "room_boss_giraffe"]
const KEYS := [&"move_left", &"move_right", &"jump", &"shoot"]
const HEIGHTS := {1: [3,3,3,3,3,3], 2: [4,4,4,4,4,4], 5: [3,4,2,4,3,3,4]}
const STEPS := [256,304,384,464,528,448,368,288,256,288,368,448,528,448,368,288,256,304,384,464,384,288,369]
const HOLD := 22
const TIMEOUT := 390

var _player: Player
var _room: Room
var _ticks := 0
var _hits := 0
var _failed := false


func _ready() -> void:
	_play.call_deferred()


func _play() -> void:
	var tree := get_tree()
	tree.current_scene = null
	GameState.save_path = "user://test_tower_route_%d.json" % OS.get_process_id()
	GameState.reset()
	seed(3519)
	var campaign := OS.get_cmdline_user_args().has("--com-tigre")
	if campaign:
		GameState.unlock_form(preload("res://data/forms/tiger_form.tres"))
	for action: StringName in InputMap.get_actions():
		InputMap.action_erase_events(action)
	tree.change_scene_to_file("res://levels/rooms/room_tower_01.tscn")
	await tree.scene_changed
	for index in NAMES.size():
		_room = tree.current_scene as Room
		if not _room or _room.scene_file_path.get_file().get_basename() != NAMES[index]:
			_failed = true
			break
		_player = _room.player
		var hp := _player.get_health()
		if _player.form.id != &"base" or hp.is_dead():
			_failed = true
			break
		hp.damaged.connect(_hurt)
		print(NAMES[index], " PV ", hp.current_health, " passo ", _ticks, " farol ", GameState.checkpoint_entry)
		while RoomTransition.is_active():
			await _tick()
		if _room is BossArena:
			_failed = not is_instance_valid((_room as BossArena).boss)
			for i in 95:
				await _tick()
			break
		var stage := index+1
		if campaign and stage == 1:
			await _clutch()
		match stage:
			3: await _shaft()
			4: await _facade()
			_: await _stairs(stage)
		_release()
		if _failed:
			break
		if not tree.current_scene:
			await tree.scene_changed
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("FALHOU: " if _failed else "PASSOU: ", "Saguão à Girafa ", _ticks," passos, ", _hits," impactos")
	await TestExit.finish(tree, int(_failed))


func _clutch() -> void:
	await _walk(153)
	Input.action_press(&"form_next")
	await _tick()
	Input.action_release(&"form_next")
	_steer(1)
	Input.action_press(&"special")
	Input.action_press(&"move_up")
	for i in 185:
		await _tick()
		if GameState.has_flag(&"tower_lobby_clutch"):
			break
	_steer(0)
	Input.action_release(&"special")
	Input.action_release(&"move_up")
	for i in 60:
		await _tick()
	Input.action_press(&"form_prev")
	await _tick()
	Input.action_release(&"form_prev")
	await _tick()
	if not GameState.has_flag(&"tower_lobby_clutch") or _player.form.id != &"base":
		_fail("embreagem")


func _stairs(stage: int) -> void:
	var side := -1 if stage == 2 else 1
	var edge := 416 if stage == 2 else 448
	var y := roundi(_player.position.y)
	var lift := _room.get_node("Lift") as TowerLift
	for rise: int in HEIGHTS[stage]:
		if _failed:
			return
		if absf(lift.position.y-y)<1 and lift.ride == TowerLift.Ride.BOARD:
			await _walk(lift.position.x,true)
			for tick in 240:
				if lift.ride == TowerLift.Ride.LAND:
					break
				await _tick()
			y -= 64*rise
			if absf(y-_player.position.y)>4:
				_fail("elevador")
				return
			side *= -1
			continue
		var lip := edge if side > 0 else 640-edge
		for step in range(1,rise):
			var x := lip+side*(32 if step == rise-1 else 66)
			await _walk(x, step == 1)
			await _wait_blade(x,y-64)
			await _hop(x, y-64)
			y -= 64
		await _hop(lip-side*14, y-64, 12)
		y -= 64
		side *= -1
	await _walk(590 if stage == 1 else 50, true, true)


func _wait_blade(x: float, y: float) -> void:
	if _failed:
		return
	for child in _room.get_children():
		var saw := child as TowerTrap
		if not saw or saw.kind != TowerTrap.Kind.SAW:
			continue
		if absf(saw.position.x-x) < saw.travel+12 and absf(saw.position.y+22-y) < 71 and saw.position.y < y:
			var hold_x := _player.position.x
			for i in 160:
				var drift := hold_x - _player.position.x
				_steer(signf(drift) if absf(drift) > 2 else 0)
				if (saw.phase == TowerTrap.Phase.RETRACT and saw.elapsed > 0.17) or (saw.phase == TowerTrap.Phase.REST and saw.elapsed < 0.65):
					break
				await _tick()
			return


func _shaft() -> void:
	await _walk(42)
	var camera := _player.get_node("Camera2D") as Camera2D
	var saws: Array[TowerTrap] = []
	for child in _room.get_children():
		if child is TowerTrap and child.kind == TowerTrap.Kind.SAW:
			saws.append(child)
	var seen := {}
	var side := -1
	var jump := HOLD
	Input.action_press(&"jump")
	for frame in 1080:
		if _failed:
			return
		if _player.position.y <= 170:
			break
		var half := camera.get_viewport_rect().size / camera.zoom * 0.5
		var view := Rect2(camera.get_screen_center_position() - half, half * 2)
		for saw in saws:
			if saw.phase != TowerTrap.Phase.WARN or seen.has(saw):
				continue
			seen[saw] = true
			var space := saw.global_position.y - view.position.y
			print(saw.name, " começou a girar a ", roundi(space), " px do topo")
			if space < TowerTrap.BLADE_RADIUS or not view.has_point(saw.global_position):
				_fail("serra fora de quadro no início do giro")
				return
		_steer(side)
		jump -= 1
		if jump == 0:
			Input.action_release(&"jump")
		if jump < -1 and (_player.get_state_name() == PlayerState.WALL_SLIDE or _player.is_on_floor()):
			if not _player.is_on_floor():
				side *= -1
			Input.action_press(&"jump")
			jump = HOLD
		await _tick()
	_release()
	if seen.size() != saws.size() or saws.is_empty():
		_fail("passagem sem conferir todas as serras do poço")
		return
	await _walk(344,true)
	await _hop(391,160,12)
	await _walk(590,true,true)


func _facade() -> void:
	for i in STEPS.size():
		if _failed:
			return
		var x: int = STEPS[i]
		var side := signf(x-_player.position.x)
		var last := i == STEPS.size()-1
		await _walk(x-side*(44 if last else 48))
		await _wait_blade(x,1568-64*i)
		await _hop(x,1568-64*i,12 if last else 0)
	await _walk(590,false,true)


func _walk(x: float, armed := false, exit := false) -> void:
	if _failed:
		return
	_release()
	for frame in TIMEOUT:
		if _failed:
			return
		if exit and (RoomTransition.is_active() or get_tree().current_scene != _room):
			_release()
			while is_instance_valid(_room) and get_tree().current_scene == _room:
				await _tick()
			return
		var dx := x - _player.position.x
		if absf(dx) < 3 and _player.is_on_floor() and not exit:
			_release()
			return
		var wait := false
		if armed:
			for child in _room.get_children():
				var trap := child as TowerTrap
				if trap and trap.kind == TowerTrap.Kind.DOOR and trap.phase == TowerTrap.Phase.WARN:
					wait = true
			if frame % 17 == 4:
				Input.action_press(&"shoot")
			if frame % 17 == 7:
				Input.action_release(&"shoot")
		_steer(0 if wait else signf(dx))
		await _tick()
	_fail("caminho x %.0f" % x)


func _hop(x: float, y: float, delay := 0) -> void:
	if _failed:
		return
	_release()
	Input.action_press(&"jump")
	for frame in 100:
		if _failed:
			return
		if frame == HOLD:
			Input.action_release(&"jump")
		if frame >= delay:
			var dx := x-_player.position.x
			_steer(signf(dx) if absf(dx)>2 else 0)
		await _tick()
		if frame > 3 and _player.is_on_floor():
			_release()
			if absf(y-_player.position.y) > 2:
				_fail("salto até %.0f,%.0f" % [x,y])
			return
	_fail("pouso")


func _tick() -> void:
	_ticks += 1
	await get_tree().physics_frame
	if is_instance_valid(_player) and _player.get_health().is_dead():
		_fail("morte")


func _fail(label: String) -> void:
	if not _failed:
		print("Falha ",label, " em ", _player.position.round(), " passo ",_ticks)
		_failed = true
		_release()


func _hurt(damage: int, source: Vector2) -> void:
	_hits += 1
	print("Dano ", damage, " em ",_player.position.round()," de ",source.round()," passo ",_ticks)


func _steer(side: float) -> void:
	for dir in [-1,1]:
		var key := &"move_left" if dir < 0 else &"move_right"
		if side == dir:
			Input.action_press(key)
		else:
			Input.action_release(key)


func _release() -> void:
	for key: StringName in KEYS:
		Input.action_release(key)
