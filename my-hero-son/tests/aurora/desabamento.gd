extends SceneTree
## Atravessa o sensor do farol e testa avançar sem saltar e esperar parado.
## Testa a troca de cena real, inclusive a morte com vida cheia.
var deaths := 0


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var state = root.get_node("GameState")
	state.save_path = "user://queda_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	var room = load("res://levels/rooms/room_city_01.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	root.get_node("EventBus").player_died.connect(func(): deaths += 1)
	var success := true
	for i in [1,2]:
		var marker = current_scene.get_node("NorthCheckpoint%d" % i)
		var expected: Vector2 = marker.position
		var hero = current_scene.player
		hero.position = expected - Vector2(0,2)
		hero.get_node("Camera2D").snap_to_player()
		for tick in 30:
			await physics_frame
		var saved: bool = marker.is_lit() and hero.is_on_floor()
		if i == 1:
			Input.action_press("move_right")
		else:
			hero.position = current_scene.get_node("Viaduct/Slab4_2").position - Vector2(0,2)
			hero.get_node("Camera2D").snap_to_player()
		for tick in 370:
			await physics_frame
			if i == 1 and deaths > 0 and Input.is_action_pressed("move_right"):
				Input.action_release("move_right")
			if DisplayServer.get_name() == "headless" and tick % 10 == 0:
				OS.delay_msec(18)
		Input.action_release("move_right")
		if not current_scene or current_scene.scene_file_path != "res://levels/rooms/room_city_01.tscn":
			success = false
			break
		var after = current_scene.player
		var hp = after.get_health()
		var ok: bool = saved and deaths == i and after.position.distance_to(expected) < 1. \
				and after.is_on_floor() and hp.current_health == hp.max_health
		print("Queda ", i, " | mortes ", deaths, " | retorno ", after.position, " | vida ", hp.current_health, " | ok ", ok)
		success = success and ok
	if current_scene:
		current_scene.queue_free()
	var audio := root.get_node("Audio")
	for id in audio.get_sound_ids():
		audio.stop(id)
	await create_timer(.5).timeout
	OS.delay_msec(300)
	await process_frame
	if FileAccess.file_exists(state.save_path):
		DirAccess.remove_absolute(state.save_path)
	quit(int(not success))
