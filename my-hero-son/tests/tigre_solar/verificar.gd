extends Node
## Confere a escala aprovada, o combo, o apoio e o recuo nas duas direções.
const AVENIDA := preload("res://tests/tigre_solar/avenida.tscn")
const TIGRE := preload("res://tests/tigre_solar/tigre_anterior.tres")
var failures := 0


func _ready() -> void:
	await _campaign()
	for direction in [1, -1]:
		await _fight(direction)
		await _shoot(direction, false)
		await _shoot(direction, true)
		await _air_shots(direction)
		await _air_cut(direction)
	await _climb()
	await _wall_recoil()
	await _interrupt()
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	# O mixer de áudio usa tempo real, mesmo com --fixed-fps.
	await get_tree().create_timer(0.25).timeout
	OS.delay_msec(200)
	await get_tree().process_frame
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "FALHOU")
	get_tree().quit(int(failures > 0))


func _campaign() -> void:
	# Um save da Forma anterior deve retomar com o Solar na sala de campanha.
	var original_path := GameState.save_path
	GameState.save_path = "user://test_solar_legacy_save.json"
	GameState.reset()
	GameState.unlock_form(TIGRE)
	GameState.checkpoint_scene = "res://levels/rooms/room_city_02.tscn"
	GameState.checkpoint_entry = &"from_city_01"
	GameState.hero_form_id = TIGRE.id
	_check(GameState.save_game(), "grava o checkpoint com a Forma antiga")
	GameState.reset()
	var path := GameState.continue_game()
	if path != "res://levels/rooms/room_city_02.tscn":
		_check(false, "restaura a Avenida da campanha")
	else:
		var room := (load(path) as PackedScene).instantiate() as Room
		add_child(room)
		await _ticks(8)
		var hero := room.player
		var solar: FormData = preload("res://data/forms/tiger_form.tres")
		var gun := hero.get_node("Buster") as BusterComponent
		_check(hero.form == solar and GameState.is_form_unlocked(solar)
				and hero.form.sprite_frames.has_animation(&"brace"), "Continuar preserva o Tigre e equipa o Solar")
		Input.action_press("form_prev")
		await _ticks(2)
		Input.action_release("form_prev")
		_check(hero.form == hero.get_form_component().forms[0] and gun.get_data() != solar.buster,
				"voltar à Forma Base devolve o canhão padrão")
		Input.action_press("form_next")
		await _ticks(2)
		Input.action_release("form_next")
		_check(hero.form == solar and gun.get_data() == solar.buster,
				"o ciclo normal equipa o Tigre Solar na campanha")
		room.queue_free()
		await get_tree().process_frame
	GameState.reset()
	GameState.save_path = original_path


func _fight(direction: int) -> void:
	var room := AVENIDA.instantiate() as Room
	add_child(room)
	var hero: Player = room.get_node("Player")
	var guard: Node2D = room.get_node("SoldierWalker1")
	var melee: MeleeComponent = hero.get_node("Melee")
	var health := hero.get_health().current_health
	var hits: Array[int] = []
	melee.impact.connect(func(attack: MeleeAttackData) -> void: hits.append(attack.damage))
	for tick in 8:
		await get_tree().physics_frame
	if direction == 1:
		_check_back(hero)
		_check_paws(hero.form.sprite_frames)
		var texture := hero.form.sprite_frames.get_frame_texture(&"idle", 0)
		var rect := texture.get_image().get_used_rect()
		_check(rect.size.y >= 125 and rect.size.y <= 133 and abs(rect.end.y - 152) <= 2,
				"Solar na escala aprovada e com os pés no chão")
		var toggle := InputEventKey.new()
		toggle.keycode = KEY_T
		toggle.pressed = true
		room._unhandled_key_input(toggle)
		_check(hero.form == TIGRE and TIGRE.melee_combo.size() == 3, "T recupera o Tigre original")
		room._unhandled_key_input(toggle)
	hero.position.x = guard.position.x - direction * 68.0
	hero.set_facing(direction)
	Input.action_press("melee")
	await get_tree().physics_frame
	Input.action_release("melee")
	for tick in 122:
		await get_tree().physics_frame
	_check(hits == [1, 2, 4] and not is_instance_valid(guard),
			"um toque derrota o Vigia em três impactos, direção %d" % direction)
	_check(hero.get_health().current_health == health and not melee.is_swinging(),
			"Miguel recupera o controle sem perder vida, direção %d" % direction)
	room.queue_free()
	await get_tree().process_frame


func _check_back(hero: Player) -> void:
	# Pontos de referência projetados da bacia à nuca no modelo aprovado.
	# A garrada dupla inverte a inclinação do tronco entre os quadros 12 e 21.
	var sprite: AnimatedSprite2D = hero.get_node("Sprite")
	var gun: BusterComponent = hero.get_node("Buster")
	var aligned := true
	for sample in [[&"idle", 0, Vector2(-6.8, -59.4)], [&"run", 7, Vector2(-2.0, -61.8)],
			[&"claw_3", 12, Vector2(-15.9, -58.3)], [&"claw_3", 21, Vector2(9.8, -53.2)]]:
		sprite.animation = sample[0]
		sprite.frame = sample[1]
		aligned = aligned and gun.get_muzzle_position().distance_to(sample[2]) < 1.0
	sprite.play(&"idle")
	_check(aligned, "canhão recolhido segue a coluna em guarda, na corrida e na garrada")


func _check_paws(frames: SpriteFrames) -> void:
	# Os quatro apoios devem continuar tocando o piso durante a compressão.
	# As coordenadas vêm da folha 2x, com origem dos pés em (128, 152).
	var grounded := true
	for frame in range(26, 45):
		var image := frames.get_frame_texture(&"brace", frame).get_image()
		for center in [77, 105, 142, 164]:
			var opaque := 0
			for x in range(center - 4, center + 5):
				for y in range(151, 154):
					if image.get_pixel(x, y).a > 0.6:
						opaque += 1
						break
			grounded = grounded and opaque >= 7
	_check(grounded, "solas e palmas em contato amplo do apoio ao fim do recuo")


func _shoot(direction: int, elevated: bool) -> void:
	var room := AVENIDA.instantiate() as Room
	add_child(room)
	var hero: Player = room.get_node("Player")
	var guard: Node2D = room.get_node("SoldierWalker1")
	var gun: BusterComponent = hero.get_node("Buster")
	var sprite: AnimatedSprite2D = hero.get_node("Sprite")
	var levels: Array[int] = []
	var muzzles: Array[Vector2] = []
	gun.fired.connect(func(level: int) -> void: levels.append(level))
	# Medir a origem real antes do recuo do cano, não a posição pós-disparo.
	room.child_entered_tree.connect(func(node: Node) -> void:
		if node is Projectile and node.scene_file_path == hero.form.buster.shot_scene.resource_path:
			muzzles.append(node.global_position - hero.global_position))
	await _ticks(8)
	if direction < 0:
		hero.position.x = guard.position.x + (guard.position.x - hero.position.x)
		hero.set_facing(-1)
		await _ticks(4)
	var origin := hero.position
	var choice := InputEventKey.new()
	choice.keycode = KEY_2 if elevated else KEY_1
	choice.pressed = true
	gun._unhandled_key_input(choice)
	await _ticks(20)
	var aligned := gun.get_muzzle_position()
	var target_height := -62.75 if elevated else -46.1
	_check(absf(aligned.y - target_height) < 0.5 and levels.is_empty(),
			"a tecla %d posiciona o cano sem disparar" % (2 if elevated else 1))
	await _ticks(70)
	var rest := gun.get_muzzle_position()
	_check(absf(rest.x * direction + 6.8) < 1.4 and absf(rest.y + 59.4) < 1.0,
			"em repouso, cano para cima junto à nuca e abaixo do topo do capacete")
	Input.action_press("shoot")
	await _ticks(2)
	Input.action_release("shoot")
	await _ticks(3)
	_check(levels.is_empty(), "o tiro espera o cano girar")
	await _ticks(40)
	_check(levels == [0] and muzzles.size() == 1 and muzzles[0].is_equal_approx(aligned)
			and absf(muzzles[0].x * direction - 22.0) < 2.0,
			"tiro acima do peito e alinhado à ponta do cano curto")
	_check(is_instance_valid(guard) and guard.get_node("HealthComponent").current_health == 3,
			"o tiro normal tira um ponto do Vigia à distância inicial")
	Input.action_press("shoot")
	await _ticks(165)
	_check(gun.get_charge_level() == 1 and levels == [0], "sem supertiro antes de 3 s")
	await _ticks(22)
	_check(gun.get_charge_level() == 2 and sprite.animation == &"idle" and hero.is_physics_processing(),
			"Miguel continua de pé e livre para pular mesmo com carga cheia")
	Input.action_release("shoot")
	await _ticks(6)
	_check(sprite.animation == &"brace" and sprite.frame == 26 and levels == [0]
			and hero.position.is_equal_approx(origin), "palmas no piso em 0,10 s antes do disparo")
	await _ticks(2)
	_check(levels == [0, 2] and sprite.frame == 30 and hero.position.is_equal_approx(origin),
			"Rugido no oitavo quadro depois de soltar, antes de recuar")
	await _ticks(60)
	var recoil := (origin.x - hero.position.x) * direction
	_check(levels == [0, 2] and muzzles.size() == 2 and absf(muzzles[1].x * direction - 23.0) < 2.0
			and absf(muzzles[1].y + 43.0) < 1.0 and not is_instance_valid(guard),
			"um único Rugido Solar sai do canhão e derrota o Vigia")
	_check(recoil > 26.0 and recoil < 30.0 and absf(hero.position.y - origin.y) < 0.2
			and hero.is_physics_processing() and sprite.animation != &"brace",
			"recuo de %.1f no piso e controle devolvido, direção %d" % [recoil, direction])
	room.queue_free()
	await get_tree().process_frame


func _air_shots(direction: int) -> void:
	# O primeiro salto, sem disparo, serve de referência para o movimento vertical.
	var reference: Array[float] = []
	for level in [-1, 0, 1, 2]:
		var room := AVENIDA.instantiate() as Room
		add_child(room)
		var hero: Player = room.get_node("Player")
		var gun: BusterComponent = hero.get_node("Buster")
		var sprite: AnimatedSprite2D = hero.get_node("Sprite")
		var shots: Array[int] = []
		gun.fired.connect(func(value: int) -> void: shots.append(value))
		await _ticks(8)
		# Salto em área aberta, junto à torre de treino.
		hero.position.x = 1332.0
		hero.set_facing(direction)
		var start := hero.position
		if level > 0:
			Input.action_press("shoot")
			await _ticks(185 if level == 2 else 34)
		Input.action_press("jump")
		await _ticks(3)
		if level == 0:
			Input.action_press("shoot")
		await _ticks(2)
		Input.action_release("shoot")
		var airborne := true
		for tick in 24:
			await _ticks(1)
			if level < 0:
				reference.append(hero.position.y)
			else:
				airborne = airborne and not hero.is_on_floor() and sprite.animation != &"brace" \
						and is_equal_approx(hero.position.y, reference[tick])
		Input.action_release("jump")
		if level >= 0:
			var recoil := (start.x - hero.position.x) * direction
			_check(shots == [level] and airborne and absf(recoil - [24, 42, 72][level]) < 0.2,
					"tiro aéreo %d recua %.1f sem mudar o salto, direção %d" % [level, recoil, direction])
			await _ticks(22)
			_check(hero.is_on_floor() and absf(hero.position.y - start.y) < 0.2
					and absf((start.x - hero.position.x) * direction - recoil) < 0.2,
					"pouso sem deslizar depois do tiro aéreo")
		room.queue_free()
		await get_tree().process_frame


func _air_cut(direction: int) -> void:
	var room := AVENIDA.instantiate() as Room
	add_child(room)
	var hero: Player = room.get_node("Player")
	var guard: Node2D = room.get_node("SoldierWalker1")
	var sprite: AnimatedSprite2D = hero.get_node("Sprite")
	await _ticks(8)
	hero.position.x = guard.position.x - 56.0 * direction
	hero.set_facing(direction)
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("jump")
	Input.action_press("melee")
	await _ticks(1)
	Input.action_release("melee")
	await _ticks(10)
	_check(sprite.animation == &"claw_air" and hero.form.melee_air_attack.hitbox_size.x >= 48,
			"corte em X durante o salto, direção %d" % direction)
	await _ticks(22)
	_check(is_instance_valid(guard) and guard.get_node("HealthComponent").current_health == 1,
			"o X atinge o Vigia só uma vez a 56 unidades")
	room.queue_free()
	await get_tree().process_frame


func _climb() -> void:
	var room := AVENIDA.instantiate() as Room
	add_child(room)
	var hero: Player = room.get_node("Player")
	var sprite: AnimatedSprite2D = hero.get_node("Sprite")
	await _ticks(8)
	var event := InputEventKey.new()
	event.keycode = KEY_3
	event.pressed = true
	room._unhandled_key_input(event)
	Input.action_press("move_right")
	await _ticks(19)
	_check(sprite.animation == &"run" and absf(hero.position.x - 1389.0) < 1.0,
			"corrida segue o deslocamento no trecho de treino")
	Input.action_press("special")
	Input.action_press("move_up")
	await _ticks(45)
	Input.action_release("move_right")
	Input.action_release("move_up")
	await _ticks(3)
	# A 2x, a face da torre está em x = 128 - 2 * 10 no quadro sem espelhamento.
	var contact := true
	for index in 24:
		var image := sprite.sprite_frames.get_frame_texture(&"wall_climb", index).get_image()
		for band: Rect2i in [Rect2i(64, 20, 66, 68), Rect2i(64, 96, 66, 64)]:
			var edge := band.position.x + image.get_region(band).get_used_rect().position.x
			contact = contact and edge >= 103 and edge <= 109
	_check(contact, "uma garra e uma bota junto à parede em todos os quadros da escalada")
	var grip := hero.position
	var hold := sprite.frame
	await _ticks(13)
	_check(sprite.animation == &"wall_climb" and sprite.frame == hold and grip.y < 248.0
			and absf(hero.position.y - grip.y) < 0.1, "garras imóveis enquanto segura L")
	Input.action_press("move_down")
	await _ticks(6)
	Input.action_release("move_down")
	_check(sprite.frame != hold and hero.position.y > grip.y + 6, "desce alternando as garras")
	Input.action_press("move_up")
	await _ticks(152)
	Input.action_release("move_up")
	Input.action_release("special")
	await _ticks(10)
	_check(hero.is_on_floor() and absf(hero.position.y - 112.0) < 0.5, "sobe até o topo da torre")
	room.queue_free()
	await get_tree().process_frame


func _wall_recoil() -> void:
	var room := AVENIDA.instantiate() as Room
	add_child(room)
	var hero: Player = room.get_node("Player")
	await _ticks(8)
	hero.position.x = 350.0
	Input.action_press("shoot")
	await _ticks(15)
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("shoot")
	await _ticks(5)
	Input.action_release("jump")
	_check(not hero.is_on_floor() and hero.position.x >= 346.0 and hero.position.x < 347.0,
			"a torre bloqueia o recuo no ar em x = %.2f" % hero.position.x)
	room.queue_free()
	await get_tree().process_frame


func _interrupt() -> void:
	var room := AVENIDA.instantiate() as Room
	add_child(room)
	var hero: Player = room.get_node("Player")
	var gun: BusterComponent = hero.get_node("Buster")
	await _ticks(8)
	Input.action_press("shoot")
	await _ticks(125)
	hero.get_health().take_damage(1, hero.position + Vector2.RIGHT)
	await _ticks(6)
	Input.action_release("shoot")
	_check(hero.is_physics_processing() and hero.get_node("Melee").is_physics_processing()
			and gun.get_charge_level() == 0, "dano cancela carga e libera o controle")
	room.queue_free()
	await get_tree().process_frame


func _ticks(count: int) -> void:
	for tick in count:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
