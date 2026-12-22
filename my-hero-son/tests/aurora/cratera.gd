extends SceneTree
## Isola a queda na Rua 01. Entrar, escapar e cair no mesmo motor com 2 PV.
const STREET := "res://levels/rooms/room_city_01.tscn"
var deaths := 0


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var state = root.get_node("GameState")
	state.save_path = "user://cratera_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	var room = load(STREET).instantiate()
	room.get_node("SoldierWalker1").free()
	root.add_child(room)
	current_scene = room
	root.get_node("EventBus").player_died.connect(func(): deaths += 1)
	var hero = room.player
	var hp = hero.get_health()
	hero.position = Vector2(540,350)
	hero.get_node("Camera2D").snap_to_player()
	await _frames(18)
	await _fall(hero)
	await _frames(60)
	var escaped: bool = deaths == 0 and hp.current_health == hp.max_health-2 and hero.is_on_floor() \
			and hero.position.x < 661 and hero.position.y > 380
	print("Impacto em ",hero.position," | vida ",hp.current_health," | apoio ",escaped)
	Input.action_press("move_left")
	Input.action_press("jump")
	await _frames(33)
	Input.action_release("move_left")
	Input.action_release("jump")
	await _frames(48)
	escaped = escaped and hero.is_on_floor() and hero.position.x < 608 and absf(hero.position.y-352) < 1.
	print("Retorno à margem ",hero.position," | ok ",escaped)
	hp.set_current(2)
	await _fall(hero)
	await _frames(310)
	var restored := false
	if current_scene and current_scene.scene_file_path == STREET:
		var after = current_scene.player
		var health = after.get_health()
		restored = deaths == 1 and after.is_on_floor() and health.current_health == health.max_health \
				and after.position.distance_to(Vector2(72,352)) < 1.
		print("Mortes ",deaths," | retorno ",after.position," | vida ",health.current_health," | ok ",restored)
	if current_scene:
		current_scene.queue_free()
	var audio := root.get_node("Audio")
	for id in audio.get_sound_ids():
		audio.stop(id)
	await create_timer(.5).timeout
	OS.delay_msec(250)
	await process_frame
	if FileAccess.file_exists(state.save_path):
		DirAccess.remove_absolute(state.save_path)
	quit(int(not (escaped and restored)))


func _fall(hero) -> void:
	Input.action_press("move_right")
	for tick in 40:
		if hero.position.x >= 582:
			break
		await physics_frame
	var before: int = hero.get_health().current_health
	Input.action_press("jump")
	for tick in 70:
		await physics_frame
		if hero.get_health().current_health < before:
			break
	Input.action_release("jump")
	Input.action_release("move_right")


func _frames(count: int) -> void:
	for tick in count:
		await physics_frame
		if DisplayServer.get_name() == "headless" and tick % 10 == 0:
			OS.delay_msec(18)
