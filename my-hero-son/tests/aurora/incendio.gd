extends SceneTree
## Percursos da primeira rua com inimigos e controles reais. Passo fixo de 60 Hz.
const NEXT := "res://levels/rooms/room_city_02.tscn"
const START := [194,306,462,582,845,1166,1750,1884,2040,2164,2406,2650,2788,3040,3320,3516,3770,3890,4018,4270,5440]
const DASH_DELAY := 17
const HESITATION := 10
const DASH_LAUNCHES := [582, 826, 2164, 2406, 2772, 2788, 3516, 4018, 4270, 5850, 6126, 6246, 8726, 8970, 4462, 4210, 3764, 3148, 2396]
const STREET := [5661,5794,6018,6246]
const BEAMS := [5516,5640,5748,5850,6126]
const EXIT := [6458,6536,6688,6804,6936,7460,7994,8726,9068]
const RETURN := [9160,8970,8166,7612,7030,6944,6782,6648,6464,6388,6110,5980,5886,5546,4462,4210,3986,3850,3764,3490,3148,2896,2772,2528,2396,2110,1946,1812,1316,940,826,578,453,286]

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
	var retry := args.has("--repetir") and not back
	var boosts: Array[int] = []
	if back:
		boosts.assign([4620])
	var boost_end := -1
	var paused := 0
	var dash_tick := -3
	var sliding := 0
	var landed_middle := false
	var crossed := false
	var damage := 0
	var broken := {}
	var slabs: Array = room.get_node("Viaduct").find_children("Slab*", "", false, false)
	var used_wall := false
	var on_beams := false
	var on_street := false
	var success := false
	for tick in 4300:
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

		for slab in slabs:
			if slab.phase == slab.Phase.FALLING:
				broken[slab.name] = true
		var hp = hero.get_health()
		damage = maxi(damage, hp.max_health - hp.current_health)
		if hero.is_on_floor() and hero.position.x > 5836 and hero.position.x < 5968:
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
		# Hesitar na primeira laje e retomar a corrida a tempo do primeiro salto.
		if retry and hero.position.x >= 1740 and paused < HESITATION:
			Input.action_release(action)
			paused += 1
		elif paused == HESITATION and not Input.is_action_pressed(action):
			Input.action_press(action)
		if machine.current_state.name == &"WallSlide" and hero.position.x > 1750 and hero.position.x < 2376:
			sliding += 1
			if sliding == 5:
				Input.action_press("jump")
		else:
			sliding = 0
		if machine.current_state.name == &"WallJump" and absf(hero.position.x-2368.) < 48.:
			used_wall = true
		if hero.is_on_floor():
			if hero.position.x > 1968 and hero.position.x < 2192 and absf(hero.position.y-192.) < 1.:
				landed_middle = true
			if landed_middle and (hero.position.x < 1728 if back else hero.position.x > 2368):
				crossed = true
		if not boosts.is_empty() and hero.is_on_floor() and (hero.position.x-boosts[0])*direction>=0:
			boosts.pop_front()
			Input.action_press("dash")
			boost_end = tick + 18
		if tick == boost_end:
			Input.action_release("dash")
		if tick == dash_tick:
			Input.action_press("dash")
		if tick == dash_tick + 2:
			Input.action_release("dash")
		if tick == (63 if back else 22):
			Input.action_press(action)
		if hero.is_on_floor() and not jumps.is_empty() and (hero.position.x-jumps[0])*direction >= 0:
			var launch: int = jumps.pop_front()
			if launch in DASH_LAUNCHES:
				# Na viga do Vigia, esperar o topo do salto para alcançar o apoio inferior.
				dash_tick = tick + (26 if launch == 5850 else DASH_DELAY)
			Input.action_press("jump")
		# Interromper os disparos antes da porta e deixar o áudio terminar.
		var in_combat: bool = hero.position.x <= 800 or (2260 < hero.position.x and hero.position.x < 4170) \
				or (hero.position.x >= 5546 and hero.position.x < 7108)
		if tick % 20 == 0 and tick > (48 if back else 95) and in_combat:
			Input.action_press("shoot")
		if tick % 20 == 4:
			Input.action_release("shoot")
	for key in [action,"jump","shoot","dash"]:
		Input.action_release(key)
	success = success and crossed and (back or used_wall) and (not retry or paused == HESITATION)
	# Os saltos poupam as peças sobrevoadas. Exigir ruptura nos três grupos.
	for prefix in ["Slab0_", "Slab2_", "Slab4_"]:
		success = success and broken.keys().any(func(id): return String(id).begins_with(prefix))
	print("Viaduto ", crossed, " | pausa ", paused, " | lajes ", broken.size())
	print("Concluído ",success," | dano ",damage," | vigas ",on_beams," | rua ",on_street)
	# Deixar o fade devolver o controle antes de parar o som da última laje.
	# Enquanto o jogo está pausado, o mixer também mantém a voz suspensa.
	for frame in 60:
		if not self.paused:
			break
		await process_frame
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
	quit(int(not (success and damage == 0 and jumps.is_empty() and boosts.is_empty())))
