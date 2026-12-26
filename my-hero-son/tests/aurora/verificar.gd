extends Node

func _ready() -> void:
	call_deferred("check_room")

func check_room() -> void:
	var base: FormData = load("res://data/forms/base_form.tres")
	var room := preload("res://levels/rooms/room_city_01.tscn").instantiate()
	add_child(room)
	for tick in 8:
		await get_tree().physics_frame
	var hero: Player = room.get_node("Player")
	var forms: FormComponent = hero.get_node("FormComponent")
	var frames := hero.form.sprite_frames
	assert(hero.is_on_floor() and absf(hero.position.y-352.)<1.)
	assert(hero.form == base and frames == base.sprite_frames)
	assert(hero.form.run_speed == 135. and hero.form.jump_velocity == 480.)
	assert(hero.get_node("CollisionShape2D").shape.size == base.body_size)
	assert(hero.get_node("Hurtbox/CollisionShape2D").shape.size == base.hurtbox_size)
	var sprite: AnimatedSprite2D = hero.get_node("Sprite")
	assert(base.sprite_density == 4 and sprite.scale == Vector2.ONE / 4)
	assert(sprite.offset * sprite.scale == Vector2(0, -32))
	assert(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
	assert(frames.get_animation_names().size()==16)
	for anim in frames.get_animation_names():
		assert(frames.has_animation(anim))
		for i in frames.get_frame_count(anim):
			var frame := frames.get_frame_texture(anim, i) as AtlasTexture
			assert(frame.get_size() * sprite.scale == Vector2(192, 192))
			assert(Rect2(Vector2.ZERO, frame.atlas.get_size()).encloses(frame.region))
			assert(Rect2(Vector2.ZERO, frame.get_size()).encloses(Rect2(frame.margin.position, frame.region.size)))
	assert(frames.get_frame_count("run")==32 and frames.get_frame_count("shoot_run")==32)
	assert(frames.get_frame_count("dash") == 27)
	assert(frames.get_frame_count("slash_air") == 22)
	assert(is_equal_approx(27.0 / frames.get_animation_speed("dash"), base.dash_duration))
	assert(is_equal_approx(22.0 / frames.get_animation_speed("slash_air"), hero.get_node("Melee").air_attack.duration))
	for i in 3:
		var hit: MeleeAttackData = hero.form.melee_combo[i]
		assert(hit.swing_sound == [&"aurora_cut",&"aurora_rise",&"aurora_finish"][i])
		assert(hit.hit_sound == &"aurora_hit")
		var old: MeleeAttackData = hero.get_node("Melee").ground_combo[i]
		assert(hit.damage == old.damage and hit.hitbox_size.y == old.hitbox_size.y)
		assert(hit.hitbox_offset.x - hit.hitbox_size.x*.5 >= 8.)
		var reach := hit.hitbox_offset.x + hit.hitbox_size.x*.5
		if i == 2:
			assert(reach == 71. and frames.get_frame_count(hit.animation) == 32)
			assert(hit.step_peak_time > 0. and hit.step_peak_time < hit.startup_time)
		else:
			assert(reach == old.hitbox_offset.x + old.hitbox_size.x*.5)
			assert(hit.active_time + hit.startup_time <= .18)
		# O giro do fio e a retomada pelo ombro ocorrem antes do contato.
		var fps := frames.get_animation_speed(hit.animation)
		assert(ceili(hit.startup_time * fps) == [6, 4, 11][i])
		assert(ceili((hit.startup_time + hit.active_time) * fps) == [11, 10, 16][i])
		assert(is_equal_approx(hit.duration,frames.get_frame_count(hit.animation)/frames.get_animation_speed(hit.animation)))
	assert(forms.switch_to(forms.forms[1]))
	assert(hero.form.id != &"base")
	# O Tigre Solar usa duas amostras por unidade. Conferir também uma Forma 1x.
	assert(hero.form.sprite_density == 2)
	assert(sprite.scale == Vector2.ONE / 2 and sprite.offset * sprite.scale == Vector2(0, -32))
	assert(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
	assert(forms.switch_to(forms.forms[2]))
	assert(sprite.scale == Vector2.ONE and sprite.offset == Vector2(0, -32))
	assert(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE)
	assert(forms.switch_to(forms.forms[0]))
	assert(sprite.sprite_frames == frames)
	assert(sprite.scale == Vector2.ONE / 4 and sprite.offset * sprite.scale == Vector2(0, -32))
	var trail := Afterimage.new()
	trail.setup(sprite, base.trail_color)
	assert(trail.offset == sprite.offset and trail.scale == sprite.scale)
	assert(trail.texture_filter == sprite.texture_filter)
	trail.free()
	hero.hit_stop_enabled = false
	for side in [1,-1]:
		await _check_hits(hero,side)
	await _check_saber(hero, forms)
	for id in [&"aurora_on", &"aurora_off"]:
		Audio.stop(id)
	for attack in hero.form.melee_combo:
		Audio.stop(attack.swing_sound)
		Audio.stop(attack.hit_sound)
	await get_tree().create_timer(.12).timeout
	print("OK Aurora: sala, piso, colisões, animações, combo e retorno à Base")
	get_tree().quit()

# Os alvos seguem o Miguel para que o avanço do golpe não altere o teste.
func _target(hero: Player, distance: float) -> HealthComponent:
	var area := HurtboxComponent.new()
	area.collision_layer = 64
	area.collision_mask = 0
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(6,28)
	collision.shape = rect
	area.add_child(collision)
	var health := HealthComponent.new()
	health.invincibility_time = 0.
	area.add_child(health)
	area.health = health
	area.position = Vector2(distance,-33)
	hero.add_child(area)
	return health

func _check_hits(hero: Player, side: int) -> void:
	hero.set_facing(side)
	var front := _target(hero,side*31.)
	var far := _target(hero,side*70.)
	var outside := _target(hero,side*76.)
	var behind := _target(hero,-side*18.)
	var melee: MeleeComponent = hero.get_node("Melee")
	var start_x := hero.position.x
	var final_started := false
	var sequence := []
	for i in 85:
		if i in [3,15,26]: Input.action_press(&"melee")
		if i in [5,17,28]: Input.action_release(&"melee")
		await get_tree().physics_frame
		if not final_started and melee.get_combo_index()==2:
			final_started = true
			start_x = hero.position.x
		if i in range(11, 45):
			assert(Audio.is_loop_playing(&"aurora_hum", hero.get_node("Melee")))
		var damage := front.max_health - front.current_health
		if damage and (sequence.is_empty() or sequence.back()!=damage):
			sequence.append(damage)
		assert(behind.current_health==behind.max_health)
		assert(outside.current_health==outside.max_health)
	print("Combo ",side," frente ",sequence," atrás ",behind.max_health-behind.current_health)
	assert(not Audio.is_loop_playing(&"aurora_hum", hero.get_node("Melee")))
	assert(sequence==[2,4,8])
	assert(far.max_health-far.current_health==4)
	assert(final_started and absf((hero.position.x-start_x)*side-30.)<1.)
	front.get_parent().queue_free()
	far.get_parent().queue_free()
	outside.get_parent().queue_free()
	behind.get_parent().queue_free()
	await get_tree().physics_frame

func _check_saber(hero: Player, forms: FormComponent) -> void:
	var melee: MeleeComponent = hero.get_node("Melee")
	hero.set_facing(1)
	for scenario in ["solo", "aéreo", "troca"]:
		if scenario == "aéreo":
			Input.action_press(&"jump")
			for i in 8: await get_tree().physics_frame
			Input.action_release(&"jump")
			assert(not hero.is_on_floor())
		Input.action_press(&"melee")
		await get_tree().physics_frame
		Input.action_release(&"melee")
		for i in 10: await get_tree().physics_frame
		assert(Audio.is_loop_playing(&"aurora_hum", melee))
		if scenario == "troca":
			assert(forms.switch_to(forms.forms[1]))
			for i in 2: await get_tree().physics_frame
			assert(not Audio.is_loop_playing(&"aurora_hum", melee))
			assert(forms.switch_to(forms.forms[0]))
		for i in 45: await get_tree().physics_frame
		assert(not Audio.is_loop_playing(&"aurora_hum", melee))
		print("Sabre OK: ", scenario)
