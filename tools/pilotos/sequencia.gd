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
	var first={"police":"from_city","mine":"from_city_05","airbase":"from_city"}
	for area in first:
		for interval in [60,52,70]:
			state.reset()
			seed(3519)
			var path="res://levels/rooms/room_"+area+"_01.tscn"
			state.pending_arrival=load("res://levels/room_arrival.gd").to_entry(path, first[area])
			change_scene_to_file(path)
			await scene_changed
			var room=current_scene
			var t=0
			var end=1900
			var rooms=[]
			Input.action_press("move_right")
			while t<end:
				if load("res://levels/room_transition.gd").is_active() or not current_scene:
					await physics_frame
					continue
				room=current_scene
				var hero=room.player
				var id=room.scene_file_path.get_file().get_basename()
				var hp=hero.get_health()
				if not id in rooms:
					rooms.append(id)
					print("PATH ",area," ",interval," ",id," ",hp.current_health," ",t," ",state.rescued_hostage_count())
					end=t+1900
				if id.contains("boss") or hp.is_dead() or not id.contains(area):break
				if t%12==0:Input.action_press("shoot")
				if t%12==4:Input.action_release("shoot")
				if t%interval==0:Input.action_press("jump")
				if t%interval==19:Input.action_release("jump")
				t+=1
				await physics_frame
			for key in ["shoot","move_right","jump"]:Input.action_release(key)
			if current_scene:current_scene.queue_free()
			await process_frame
			for i in 60:await physics_frame
	bus.stop_music(0.)
	for id in bus.get_sound_ids():
		bus.stop(id)
	for i in 100:
		OS.delay_msec(12)
		await process_frame
	quit()
