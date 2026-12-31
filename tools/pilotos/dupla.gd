extends SceneTree

## Comparação, sem definir resultado esperado nem modificar o save pessoal.
## godot --headless --fixed-fps 60 --path my-hero-son --script ../tools/pilotos/dupla.gd
const ARENA := "res://levels/rooms/room_boss_police.tscn"
const COMMANDS := ["shoot", "jump", "dash", "move_left", "move_right"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arrival = load("res://levels/room_arrival.gd")
	var state = root.get_node("GameState")
	state.save_path = "user://ensaio_dupla_%s.json" % OS.get_process_id()
	for action in InputMap.get_actions():
		InputMap.action_erase_events(action)
	print("semente,apoio,estratégia,passos,vida,dupla,vitória")
	for config in [[3519, 12, 60], [176, 15, 72], [823, 10, 51]]:
		for count in [0, 1, 3, 5]:
			for mode in ["tiro", "pulo", "móvel", "degrau"]:
				if OS.get_cmdline_user_args().has("--degrau") and mode != "degrau":
					continue
				if count > 0 and mode == "tiro":
					continue
				state.reset()
				for i in count:
					state.rescue_hostage(str(i))
				seed(config[0])
				state.pending_arrival = arrival.to_entry(ARENA, &"start")
				change_scene_to_file(ARENA)
				await scene_changed
				var room = current_scene
				var hp = room.player.get_health()
				var enemies = room.get_bosses()
				var t := 0
				while t < 2700 and not hp.is_dead() and not room.exit_hint.visible:
					if mode == "degrau" and _can_climb(room):
						_climb(room, t)
					elif mode in ["móvel", "degrau"]:
						_move(room, t)
					else:
						_pulse("shoot", t % config[1], 4)
						if mode == "pulo":
							_pulse("jump", t % config[2], 19)
					t += 1
					await physics_frame
					if room != current_scene:
						push_error("Troca de sala inesperada")
						quit(1)
						return
				for action in COMMANDS:
					Input.action_release(action)
				var remaining := 0
				for boss in enemies:
					if is_instance_valid(boss):
						remaining += boss.health.current_health
				print("%d,%d,%s,%d,%d,%d,%s" % [config[0], count, mode, t, hp.current_health, remaining, room.exit_hint.visible])
				room.queue_free()
				await process_frame
				for frame in 90:
					await physics_frame
	var bus = root.get_node("Audio")
	bus.stop_music(0.0)
	for id in bus.get_sound_ids():
		bus.stop(id)
	for frame in 100:
		OS.delay_msec(12)
		await process_frame
	quit()


func _pulse(action: StringName, tick: int, hold: int) -> void:
	if tick == 0:
		Input.action_press(action)
	if tick == hold:
		Input.action_release(action)


## Avança em ciclos e se vira antes de atirar. Não consulta o ataque do chefe.
func _move(room: Node, t: int) -> void:
	_pulse("shoot", t % 12, 4)
	_pulse("jump", t % 54, 18)
	_pulse("dash", posmod(t - 5, 108), 10)
	var focus := room.get_node_or_null("BossSamuraiPig")
	if not is_instance_valid(focus) or focus.health.is_dead():
		focus = room.get_node_or_null("BossNinjaMonkey")
	Input.action_release("move_left")
	Input.action_release("move_right")
	if is_instance_valid(focus):
		var dx: float = focus.position.x - room.player.position.x
		if absf(dx) > 105 or t % 108 < 35 or t % 12 == 10:
			Input.action_press("move_left" if dx < 0 else "move_right")


## O mesmo avanço, mas usa o degrau sob o ninja quando ele está no alto.
func _can_climb(room: Node) -> bool:
	var ninja = room.get_node_or_null("BossNinjaMonkey")
	return is_instance_valid(ninja) and not ninja.health.is_dead() and ninja.position.y < 25


func _climb(room: Node, t: int) -> void:
	var ninja = room.get_node("BossNinjaMonkey")
	var hero = room.player
	_pulse("shoot", t % 12, 4)
	Input.action_release("dash")
	Input.action_release("move_left")
	Input.action_release("move_right")
	var step := 181.0 if ninja.position.x < 320.0 else 459.0
	var dx: float = step - hero.position.x
	if absf(dx) > 18.0:
		Input.action_press("move_right" if dx > 0 else "move_left")
	elif t % 12 == 10:
		Input.action_press("move_right" if ninja.position.x > step else "move_left")
	if hero.is_on_floor():
		Input.action_press("jump")
	elif hero.velocity.y > 0.0:
		Input.action_release("jump")
