extends SceneTree

# Ensaio adversarial da campanha. Iniciar com perfil temporário e 60 passos/s.
func _initialize():
	call_deferred("audit")


func audit():
	var state = root.get_node("GameState")
	var bus = root.get_node("Audio")
	state.save_path = "user://audit_combat_%s.json" % OS.get_process_id()
	for action in InputMap.get_actions():
		InputMap.action_erase_events(action)
	var rooms = ["tiger", "giraffe", "bat", "eagle", "rhino", "police"]
	var args = OS.get_cmdline_user_args()
	var configs = [[3519, 12, 60], [176, 15, 72], [823, 10, 51]]
	var modes = ["shoot", "melee", "hop"]
	var entry := &"start"
	if args.has("--saltos") or args.has("--direita"):
		rooms = ["police"] if args.has("police") and not args.has("--direita") else ["tiger"]
		if args.has("--direita"):
			entry = &"from_giraffe"
		if args.has("--saltos"):
			modes = ["hop"]
			configs.clear()
			for shot_gap in [10, 12, 15]:
				for jump_gap in [42, 46, 49, 51, 54, 57, 60, 63, 66, 69, 72, 78, 84]:
					configs.append([3519, shot_gap, jump_gap])
	elif args.size() > 0:
		rooms = [args[0]]
	for config in configs:
		if args.has("--saltos"):
			print("CADENCIA tiro=", config[1], " salto=", config[2])
		for mode in modes:
			for id in rooms:
				state.reset()
				seed(config[0])
				var path = "res://levels/rooms/room_boss_" + id + ".tscn"
				state.pending_arrival = load("res://levels/room_arrival.gd").to_entry(path, entry)
				change_scene_to_file(path)
				await scene_changed
				var room = current_scene
				var hero = room.player
				var hp = hero.get_health()
				var enemies = room.get_bosses()
				var before = 0
				for b in enemies:
					before += b.health.current_health
				var t = 0
				var initial = hp.current_health
				var origin = hero.position
				while t < 2700 and not hp.is_dead() and not room.exit_hint.visible:
					var button = "shoot" if mode == "hop" else mode
					if t % config[1] == 0:
						Input.action_press(button)
					if t % config[1] == 4:
						Input.action_release(button)
					if mode == "hop":
						if t % config[2] == 0:
							Input.action_press("jump")
						if t % config[2] == 19:
							Input.action_release("jump")
					t += 1
					await physics_frame
					if room != current_scene:
						push_error("Troca de sala não prevista")
						quit(1)
						return
				for key in ["shoot", "melee", "jump"]:
					Input.action_release(key)
				var remaining = 0
				for b in enemies:
					if is_instance_valid(b):
						remaining += b.health.current_health
				print("RES ",config[0]," ",mode," ",id," ",t," ",initial," ",hp.current_health," ",remaining,"/",before," ",room.exit_hint.visible," ",origin," ",hero.position)
				room.queue_free()
				await process_frame
				for i in 90:
					await physics_frame
	bus.stop_music(0.)
	for id in bus.get_sound_ids():
		bus.stop(id)
	for i in 100:
		OS.delay_msec(12)
		await process_frame
	quit()
