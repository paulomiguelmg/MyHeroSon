extends SceneTree
## Sonda de projeto, sem salvar nem alterar a sala da campanha.
## A distância é o vão entre bordas. A altura é o desnível do piso de chegada.

const EDGE := 320.0
const FLOOR_Y := 320.0


func _initialize() -> void:
	call_deferred("_measure")


func _measure() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].is_valid_int() or not args[1].is_valid_int():
		printerr("Informe vão e desnível em pixels após --")
		quit(2)
		return
	var gap := int(args[0])
	var rise := int(args[1])
	if gap < 0 or rise < 0 or gap + rise == 0:
		quit(2)
		return
	var layout := GreyboxLayout.new()
	layout.blocks = [Rect2(0, FLOOR_Y, EDGE, 320),
		Rect2(EDGE + gap, FLOOR_Y - rise, 640, 320 + rise)]
	root.add_child(layout)
	print("Vão %d px, subida %d px, %d Hz" % [gap, rise, Engine.physics_ticks_per_second])
	for style in ["pulo", "dash no ar", "dash com pulo", "pulo na parede"]:
		if style == "pulo na parede" and rise == 0:
			continue
		for margin in [32, 16, 12]:
			await _attempt(style, margin, gap, rise)
	layout.queue_free()
	var audio := root.get_node("Audio")
	for id in audio.get_sound_ids():
		audio.stop(id)
	await process_frame
	OS.delay_msec(150)
	await process_frame
	quit()


func _attempt(style: String, margin: int, gap: int, rise: int) -> void:
	var hero = load("res://entities/player/player.tscn").instantiate()
	hero.position = Vector2(EDGE - margin, FLOOR_Y)
	root.add_child(hero)
	for i in 8:
		await physics_frame
	var result := "sem pouso no alvo"
	var kick := false
	Input.action_press("move_right")
	Input.action_press("dash" if style == "dash com pulo" else "jump")
	for tick in 135:
		await physics_frame
		if style == "dash com pulo" and tick == 1:
			Input.action_press("jump")
		if style == "dash no ar" and tick == 20:
			Input.action_press("dash")
		if style == "pulo na parede" and not kick:
			if hero.velocity.y >= 0.0 and tick > 8:
				Input.action_release("jump")
			if hero.is_on_wall() and not hero.is_on_floor() and hero.velocity.y >= 0.0:
				Input.action_press("jump")
				kick = true
		if hero.position.y > FLOOR_Y + 100.0:
			break
		if hero.is_on_floor() and hero.position.y <= FLOOR_Y - rise + 1.0 \
				and hero.position.x >= EDGE + gap:
			result = "pouso"
			break
	for action in ["move_right", "jump", "dash"]:
		Input.action_release(action)
	print("%s a %d px da borda | %s | posição %s" % [style, margin, result, hero.position])
	hero.queue_free()
	await process_frame
