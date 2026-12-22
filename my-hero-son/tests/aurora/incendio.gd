extends SceneTree
## Percursos da primeira rua com inimigos e controles reais. Passo fixo de 60 Hz.
const NEXT := "res://levels/rooms/room_city_02.tscn"
const START := [194,306,545,608,720,845,1732,2180,3392]
const DASH_DELAY := 17
const DASH_LAUNCHES := [1732, 2180, 2378, 1964]
const STREET := [3613,3746,3970,4198]
const BEAMS := [3468,3592,3724,3858,3992,4138]
const EXIT := [4410,4488,4640,4756,4888]
const RETURN := [4982,4896,4734,4600,4340,4062,3932,3838,3498,2378,1964,940,812,699,453,286]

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
	var missed := false
	var dash_tick := -3
	var sliding := 0
	var landed_middle := false
	var crossed := false
	var damage := 0
	var used_wall := false
	var on_beams := false
	var on_street := false
	var success := false
	for tick in 3100:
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
		damage = maxi(damage, hp.max_health - hp.current_health)
		if hero.is_on_floor() and hero.position.x > 3788 and hero.position.x < 3920:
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
		# Sem dash, Miguel cai sobre o fogo. O teste de recuperação volta pelo pilar.
		if retry and not missed and hero.is_on_floor() and Rect2(1890, 300, 46, 8).has_point(hero.position):
			missed = true
			Input.action_press("jump")
		if machine.current_state.name == &"WallSlide" and hero.position.x > 1750 and hero.position.x < 2360:
			sliding += 1
			if sliding == 5:
				Input.action_press("jump")
		else:
			sliding = 0
		if machine.current_state.name == &"WallJump" and absf(hero.position.x-2352.) < 48.:
			used_wall = true
		if hero.is_on_floor():
			if hero.position.x > 1936 and hero.position.x < 2208 and absf(hero.position.y-192.) < 1.:
				landed_middle = true
			if landed_middle and (hero.position.x < 1760 if back else hero.position.x > 2352):
				crossed = true
		if tick == dash_tick:
			Input.action_press("dash")
		if tick == dash_tick + 2:
			Input.action_release("dash")
		if tick == 22:
			Input.action_press(action)
		if hero.is_on_floor() and not jumps.is_empty() and (hero.position.x-jumps[0])*direction >= 0:
			var launch: int = jumps.pop_front()
			if launch in DASH_LAUNCHES and not (retry and launch == 1732):
				dash_tick = tick + DASH_DELAY
			Input.action_press("jump")
		# Interromper os disparos antes da porta e deixar o áudio terminar.
		var in_combat: bool = hero.position.x <= 800 or (hero.position.x >= 3498 and hero.position.x < 5060)
		if tick % 20 == 0 and tick > (48 if back else 95) and in_combat:
			Input.action_press("shoot")
		if tick % 20 == 4:
			Input.action_release("shoot")
	for key in [action,"jump","shoot","dash"]:
		Input.action_release(key)
	success = success and crossed and (back or used_wall) and (not retry or missed)
	print("Viaduto ", crossed, " | repetição ", missed)
	print("Concluído ",success," | dano ",damage," | vigas ",on_beams," | rua ",on_street)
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
	quit(int(not (success and damage == int(retry) and jumps.is_empty())))
