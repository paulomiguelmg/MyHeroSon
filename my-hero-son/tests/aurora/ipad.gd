extends SceneTree
## Teste gráfico de redimensionamento, controles e pausa. Rode com -- --ipad.
## Passe outro argumento com uma pasta existente para gravar as capturas.

var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if "--ipad" not in OS.get_cmdline_user_args():
		push_error("Use -- --ipad no fim do comando")
		quit(1)
		return
	root.size = Vector2i(1024, 768)
	var intro := await _scene("ui/menus/intro_screen")
	var video: VideoStreamPlayer = intro.get_node("Video")
	_check(intro.scene_file_path == ProjectSettings.get_setting("application/run/main_scene"), "campanha inicia na abertura")
	_check(video.is_playing() and video.stream_position > 0., "reprodução da abertura")
	_check(video.bus == &"Music", "abertura respeita o volume de música")
	_check(is_equal_approx(video.size.aspect(), 16. / 9.), "proporção da abertura")
	_check(video.get_rect().grow(1).encloses(root.get_visible_rect()), "abertura cobre a janela")
	await _shot("intro")
	await _remove(intro)
	var title := await _scene("ui/menus/title_screen")
	await _frames(32)
	_check(title.get_node("UI/Fade").size == root.get_visible_rect().size, "fade do título")
	await _shot("menu")
	await _remove(title)
	var street := await _scene("levels/rooms/room_city_01")
	var pad: TouchControls = street.get_node("Hud/TouchControls")
	_check(pad.visible and not street.get_node("Hud/ControlsHint").visible, "modo toque")
	for resolution in [Vector2i(1024,768), Vector2i(1194,834), Vector2i(1280,720), Vector2i(1112,834)]:
		root.size = resolution
		await _frames(5)
		var area := root.get_visible_rect()
		var physical := root.get_stretch_transform() * area
		_check(absf(area.size.x-640.) < 1 and physical.size.distance_to(Vector2(root.size)) < 2,
				"tela cheia %s" % resolution)
		_check(pad.size.is_equal_approx(area.size), "HUD acompanha a janela")
		var feet: Vector2 = street.get_node("Player").get_global_transform_with_canvas().origin
		_check(absf(area.end.y - feet.y - 64.) <= 1., "piso da rua a 64 px da base")
		var crater = street.get_node("Crater")
		var bottom := 0.
		for vertex: Vector2 in crater.PROFILE:
			bottom = maxf(bottom, (crater.get_global_transform_with_canvas() * vertex).y)
		_check(bottom <= area.end.y + 1., "apoios da cratera inteiros no enquadramento")
		for button: TouchButton in pad.get_buttons():
			_check(area.grow(-button.hit_radius + 1).has_point(button.global_position), str(button.name))
			_check(button.global_position.y - button.hit_radius >= feet.y, "ações abaixo da rua")
		await _shot("rua_%d" % resolution.x)
	# A janela pode ficar estreita no multitarefa e depois voltar à tela cheia.
	root.size = Vector2i(700, 760)
	await _frames(5)
	_check(root.get_visible_rect().size == Vector2(640, 512), "janela estreita sem distorção")
	root.size = Vector2i(1024, 768)
	await _frames(5)
	_check(root.get_visible_rect().size == Vector2(640, 480), "retorno a 4:3")
	var special: TouchButton = pad.get_node("Right/Special")
	var radius := special.hit_radius
	var initial: Vector2 = street.player.position
	street.player.position = Vector2(572,350)
	street.player.get_node("Camera2D").snap_to_player()
	await _frames(6)
	_check(special.background_alpha < .5 and special.hit_radius == radius, "fogo visível sob o botão")
	await _shot("cratera")
	street.player.position = initial
	street.player.get_node("Camera2D").snap_to_player()
	await _frames(6)
	_check(is_equal_approx(special.background_alpha,1.), "fundo do botão restaurado")
	var dpad: TouchDpad = pad.get_node("Left/Dpad")
	var form: Vector2 = pad.get_node("Right/FormNext").global_position
	_touch(4, form, true)
	await _frames(3)
	_check(Input.is_action_pressed("form_next") and not dpad.is_active, "Forma separada do direcional")
	_touch(4, form, false)
	await _frames(3)
	var move := dpad.get_home() + Vector2(20, 0)
	var jump: Vector2 = pad.get_node("Right/Jump").global_position
	var shot: Vector2 = pad.get_node("Right/Shoot").global_position
	_touch(0, move, true)
	_touch(1, jump, true)
	_touch(2, shot, true)
	await _frames(4)
	_check(Input.is_action_pressed("move_right") and Input.is_action_pressed("jump")
			and Input.is_action_pressed("shoot"), "andar, pular e atirar juntos")
	root.size = Vector2i(1194,834)
	await _frames(5)
	_check(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("jump")
			and not Input.is_action_pressed("shoot"), "redimensionar solta os comandos")
	_touch(0, move, false)
	_touch(1, jump, false)
	_touch(2, shot, false)
	_touch(3, pad.get_node("Top/Pause").global_position, true)
	await _frames(5)
	_check(paused and street.get_node("Hud/PauseMenu").visible, "pausa pelo toque")
	await _shot("pausa")
	_touch(3, pad.get_node("Top/Pause").global_position, false)
	paused = false
	await _remove(street)
	var second := await _scene("levels/rooms/room_city_02")
	_check(second.get_node("Player/Camera2D").limit_bottom == 368, "segunda sala sem piso adicional")
	await _shot("segunda")
	await _remove(second)
	var arena := await _scene("levels/rooms/room_boss_police")
	var camera: Camera2D = arena.get_node("Player/Camera2D")
	_check(camera.limit_right - camera.limit_left == 960, "largura da arena da dupla")
	_check(camera.limit_bottom - camera.limit_top >= root.get_visible_rect().size.y, "altura da arena")
	_check(camera.limit_bottom == 248 + 102, "margem da arena da dupla")
	await _frames(90)
	var bar: Control = arena.get_node("Hud/BossBar")
	var second_bar: Control = arena.get_node("Hud/BossBar2")
	_check(bar.visible and second_bar.visible and bar.get_rect().end.y < second_bar.position.y,
		"as duas barras ficam separadas após a apresentação")
	await _shot("dupla")
	await _remove(arena)
	await _frames(60)
	print("iPad: ", "FALHOU" if _failed else "OK")
	quit(int(_failed))


func _scene(path: String) -> Node:
	var scene: Node = load("res://" + path + ".tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(10)
	return scene


func _remove(scene: Node) -> void:
	scene.queue_free()
	var audio := root.get_node("Audio")
	audio.stop_music(0.)
	for id in audio.get_sound_ids():
		audio.stop(id)
	await _frames(3)


func _frames(count: int) -> void:
	for tick in count:
		await process_frame


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_screen_transform() * point
	event.pressed = pressed
	Input.parse_input_event(event)


func _shot(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and DirAccess.dir_exists_absolute(args[1]):
		await RenderingServer.frame_post_draw
		var path := args[1].path_join(label + ".jpg")
		_check(root.get_texture().get_image().save_jpg(path, .95) == OK, label)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failed = true
		push_error(label)
