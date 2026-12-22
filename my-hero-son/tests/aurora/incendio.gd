extends SceneTree
## Percursos da primeira rua com inimigos e controles reais. Passo fixo de 60 Hz.
const NEXT := "res://levels/rooms/room_city_02.tscn"
const START := [194,306,545,608,720,845,1076]
const WALL_CONTACT_TICKS := 6
const STREET := [1565,1698,1922,2150]
const BEAMS := [1420,1544,1676,1810,1944,2090]
const EXIT := [2440,2592,2708,2840]
const RETURN := [2934,2848,2686,2552,2292,2014,1884,1790,1450,1342,940,812,699,453,286]

func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var state = root.get_node("GameState")
	state.save_path = "user://rua_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	var args := OS.get_cmdline_user_args()
	var back := args.has("--volta")
	var high := args.has("--vigas")
	var full := args.has("--completa") or high
	var direction := -1 if back else 1
	var action := "move_left" if back else "move_right"
	var jumps := RETURN.duplicate() if back else START.duplicate()
	if full and not back:
		jumps.append_array(BEAMS if high else STREET)
		jumps.append_array(EXIT)
	var room = load("res://levels/rooms/room_city_01.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	var hero = room.get_node("Player")
	var machine = hero.get_node("StateMachine")
	if back:
		hero.position = room.get_node("EntryFromCity02").position
		hero.set_facing(-1)
	var retry := args.has("--repetir")
	var missed := false
	var waiting_for_floor := false
	var sliding := 0
	var kicked := false
	var crossed := false
	var clean := true
	var on_beams := false
	var on_street := false
	var success := false
	for tick in 1880:
		# O mixer de áudio do modo sem janela acompanha o relógio real.
		if DisplayServer.get_name() == "headless":
			OS.delay_msec(8)
		await physics_frame
		if current_scene != room:
			for delay in 60:
				if current_scene != null:
					break
				await physics_frame
			var next := current_scene.scene_file_path if current_scene else ""
			print("Destino ",next)
			success = full and not back and next == NEXT and (on_beams if high else on_street)
			break

		var hp = hero.get_health()
		if hp.current_health < hp.max_health:
			clean = false
		if hero.is_on_floor() and hero.position.x > 1740 and hero.position.x < 1872:
			on_beams = on_beams or absf(hero.position.y-176.) < 1.
			on_street = on_street or absf(hero.position.y-320.) < 1.
		if back and hero.position.x < 90:
			success = on_street
			break
		if not full and not back and room.get_node("Checkpoint").is_lit():
			success = true
			break
		if machine.current_state.name == &"Fall":
			Input.action_release("jump")
		# A mesma técnica precisa funcionar nos dois lados do viaduto.
		if hero.position.x > 1100 and hero.position.x < 1330:
			if hero.is_on_floor() and absf(hero.position.y-224.) < 1.:
				crossed = kicked
			elif waiting_for_floor and hero.is_on_floor():
				missed = true
				waiting_for_floor = false
				sliding = 0
				Input.action_press("jump")
			elif not kicked and machine.current_state.name == &"WallSlide":
				sliding += 1
				if retry and not missed:
					waiting_for_floor = true
				elif sliding == WALL_CONTACT_TICKS:
					Input.action_press("jump")
					kicked = true
		if tick == 22:
			Input.action_press(action)
		if hero.is_on_floor() and not jumps.is_empty() and (hero.position.x-jumps[0])*direction >= 0:
			jumps.pop_front()
			Input.action_press("jump")
		if tick % 20 == 0 and tick > (48 if back else 95) and not (800 < hero.position.x and hero.position.x < 1450):
			Input.action_press("shoot")
		if tick % 20 == 4:
			Input.action_release("shoot")
	for key in [action,"jump","shoot"]:
		Input.action_release(key)
	success = success and crossed and (not retry or missed)
	print("Viaduto ", crossed, " | repetição ", missed)
	print("Concluído ",success," | sem dano ",clean," | vigas ",on_beams," | rua ",on_street)
	if current_scene:
		current_scene.queue_free()
	var audio := root.get_node("Audio")
	for id in audio.get_sound_ids():
		audio.stop(id)
	await create_timer(.5).timeout
	# O mixer continua em tempo real durante uma simulação com passo fixo.
	OS.delay_msec(200)
	await process_frame
	if FileAccess.file_exists(state.save_path):
		DirAccess.remove_absolute(state.save_path)
	quit(int(not (success and clean and jumps.is_empty())))
