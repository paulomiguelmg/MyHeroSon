extends SceneTree
## Percursos com a IA e a entrada de jogo habilitadas, a 60 Hz.
const STREET := "res://levels/rooms/room_city_02.tscn"
const EAST := [132,240,324,555,665,808,932,1063,1177,1263]
const WEST := [1394,1283,1173,1066,982,895,799,704,407,295,181]
const STATION := [132,240,324,414]
const START_FRAME := 14
const DASH_DELAY := 17


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var back := args.has("--volta")
	var police := args.has("--policia")
	var path := "res://levels/rooms/room_city_01.tscn" if back else "res://levels/rooms/room_city_03.tscn"
	var jumps := WEST.duplicate() if back else EAST.duplicate()
	if police:
		path = "res://levels/rooms/room_police_01.tscn"
		jumps = STATION.duplicate()
	var action := "move_left" if back else "move_right"
	var direction := -1 if back else 1
	var state := root.get_node("GameState")
	state.save_path = "user://avenida_%d.save" % OS.get_process_id()
	var room := (load(STREET) as PackedScene).instantiate()
	root.add_child(room)
	current_scene = room
	var hero = room.get_node("Player")
	if back:
		hero.position = room.get_node("EntryFromCity03").position
		hero.set_facing(-1)
		hero.get_node("Camera2D").snap_to_player()
	var hp: int = hero.get_health().current_health
	var dash := -10
	var ok := false
	for tick in 870:
		await physics_frame
		if current_scene != room:
			Input.action_release(action)
			for frame in 48:
				await physics_frame
			var destination := current_scene
			if destination:
				var remaining: int = destination.get_node("Player").get_health().current_health
				print("Destino ",destination.scene_file_path," | PV ", remaining)
				ok = destination.scene_file_path == path and hp == remaining and jumps.is_empty()
			break
		if tick == START_FRAME:
			Input.action_press(action)
		if hero.is_on_floor() and not jumps.is_empty() and (hero.position.x-jumps[0])*direction >= 0:
			var launch: int = jumps.pop_front()
			Input.action_press("jump")
			if launch in [555,704]:
				dash = tick + DASH_DELAY
		if hero.velocity.y > 0:
			Input.action_release("jump")
		if tick == dash:
			Input.action_press("dash")
		if tick == dash + 2:
			Input.action_release("dash")
	for key in [action,"jump","dash"]:
		Input.action_release(key)
	paused = false
	if current_scene:
		current_scene.queue_free()
	var audio := root.get_node("Audio")
	audio.stop_music(0.)
	for id in audio.get_sound_ids():
		audio.stop(id)
	OS.delay_msec(240)
	await process_frame
	if FileAccess.file_exists(state.save_path):
		DirAccess.remove_absolute(state.save_path)
	print("RESULTADO: ", "TUDO PASSOU" if ok else "FALHOU")
	quit(int(not ok))
