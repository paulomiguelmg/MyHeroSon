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
	var first = {"city":"start","police":"from_city","airbase":"from_city","mine":"from_city_05","jungle":"from_city_06","tower":"from_tiger"}
	for mode in ["run","hop"]:
		for area in first:
			for ix in range(1, 7 if area=="city" else 6):
				var id=area+"_0"+str(ix)
				var path="res://levels/rooms/room_"+id+".tscn"
				var entry=first[area] if ix==1 else "from_"+area+"_0"+str(ix-1)
				state.reset()
				seed(3519)
				state.pending_arrival=load("res://levels/room_arrival.gd").to_entry(path,entry)
				change_scene_to_file(path)
				await scene_changed
				var room=current_scene
				var hero=room.player
				var hp=hero.get_health()
				var t=0
				var last=hp.current_health
				var pos=hero.position
				var far=pos.x
				var high=pos.y
				var start=pos
				var until=270
				Input.action_press("move_right")
				while t<3300 and t<until and not hp.is_dead() and current_scene==room and state.pending_arrival==null:
					if mode=="hop":
						if t%12==0:Input.action_press("shoot")
						if t%12==4:Input.action_release("shoot")
						if t%60==0:Input.action_press("jump")
						if t%60==19:Input.action_release("jump")
					t+=1
					last=hp.current_health
					pos=hero.position
					if pos.x>far+10 or pos.y<high-10:
						until=t+270
						far=max(far,pos.x)
						high=min(high,pos.y)
					await physics_frame
				for key in ["shoot","move_right","jump"]:Input.action_release(key)
				var to="."
				if state.pending_arrival!=null:to=state.pending_arrival.scene_path.get_file().get_basename().trim_prefix("room_")
				if is_instance_valid(hp):last=hp.current_health
				if load("res://levels/room_transition.gd").is_active():
					while load("res://levels/room_transition.gd").is_active():await physics_frame
				if current_scene!=null and current_scene!=room:
					to=current_scene.scene_file_path.get_file().get_basename().trim_prefix("room_")
				print("WALK ",mode," ",id," ",t," ",last," ",to," ",start," ",pos)
				if current_scene!=null:current_scene.queue_free()
				await process_frame
				for i in 65:await physics_frame
	bus.stop_music(0.)
	for id in bus.get_sound_ids():bus.stop(id)
	for i in 100:
		OS.delay_msec(12)
		await process_frame
	quit()
