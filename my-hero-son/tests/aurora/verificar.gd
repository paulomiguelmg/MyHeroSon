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
	assert(frames.get_animation_names().size()==16)
	for anim in frames.get_animation_names():
		assert(frames.has_animation(anim))
		for i in frames.get_frame_count(anim):
			assert(frames.get_frame_texture(anim,i).get_size() == Vector2(192,192))
	assert(frames.get_frame_count("run")==16 and frames.get_frame_count("shoot_run")==16)
	for i in 3:
		var hit: MeleeAttackData = hero.form.melee_combo[i]
		assert(hit.swing_sound == [&"aurora_cut",&"aurora_rise",&"aurora_finish"][i])
		assert(hit.hit_sound == &"aurora_hit")
		var old: MeleeAttackData = hero.get_node("Melee").ground_combo[i]
		assert(hit.damage == old.damage and hit.hitbox_size.y == old.hitbox_size.y)
		assert(hit.hitbox_offset.x - hit.hitbox_size.x*.5 >= 8.)
		assert(hit.hitbox_offset.x + hit.hitbox_size.x*.5 == old.hitbox_offset.x + old.hitbox_size.x*.5)
		assert(hit.active_time + hit.startup_time <= .18)
		assert(is_equal_approx(hit.duration,frames.get_frame_count(hit.animation)/frames.get_animation_speed(hit.animation)))
	assert(forms.switch_to(forms.forms[1]))
	assert(hero.form.id != &"base")
	assert(forms.switch_to(forms.forms[0]))
	assert(hero.get_node("Sprite").sprite_frames == frames)
	hero.hit_stop_enabled = false
	for side in [1,-1]:
		await _check_hits(hero,side)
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
	var behind := _target(hero,-side*18.)
	var sequence := []
	for i in 85:
		if i in [3,15,26]: Input.action_press(&"melee")
		if i in [5,17,28]: Input.action_release(&"melee")
		await get_tree().physics_frame
		var damage := front.max_health - front.current_health
		if damage and (sequence.is_empty() or sequence.back()!=damage):
			sequence.append(damage)
		assert(behind.current_health==behind.max_health)
	print("Combo ",side," frente ",sequence," atrás ",behind.max_health-behind.current_health)
	assert(sequence==[2,4,8])
	front.get_parent().queue_free()
	behind.get_parent().queue_free()
	await get_tree().physics_frame
