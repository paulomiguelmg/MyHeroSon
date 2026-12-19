extends SceneTree
## Captura da entrada até o checkpoint, com inimigos e controles reais.
func _initialize():
	call_deferred("go")

func go():
	var room = load("res://levels/rooms/room_city_01.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	var hero = room.get_node("Player")
	var jumps := [217,316,545,604,720,844,925,1040,1220,1328]
	var full := OS.get_cmdline_user_args().has("--completa")
	if full:
		jumps.append_array([1630,1898,2000,2088,2446,2546,2710,2850,2980])
	for i in (1820 if full else 713):
		await physics_frame
		if current_scene != room:
			Input.action_release("move_right")
			Input.action_release("jump")
			Input.action_release("shoot")
			for tick in 60:
				if current_scene != null: break
				await physics_frame
			var next := current_scene.scene_file_path if current_scene else ""
			print("Destino ",next)
			await _finish(int(next != "res://levels/rooms/room_city_02.tscn"))
			return
		if i==22: Input.action_press("move_right")
		if hero.is_on_floor() and not jumps.is_empty() and hero.position.x>=jumps[0]:
			jumps.pop_front()
			Input.action_press("jump")
		if hero.velocity.y>0 and not hero.is_on_floor(): Input.action_release("jump")
		if i%20==0 and i>95: Input.action_press("shoot")
		if i%20==4: Input.action_release("shoot")
	var hp = hero.get_node("HealthComponent")
	print("Chegada ",hero.position," HP ", hp.current_health)
	await _finish(int(full or hero.position.x<1488 or hp.current_health<hp.max_health))

func _finish(status: int) -> void:
	if current_scene:
		current_scene.queue_free()
	var audio := root.get_node("Audio")
	for id in audio.get_sound_ids():
		audio.stop(id)
	await create_timer(.5).timeout
	quit(status)
