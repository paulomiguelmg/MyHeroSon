extends Node

func _ready() -> void:
	call_deferred("check_room")

func check_room() -> void:
	var original: FormData = load("res://data/forms/base_form.tres")
	var room := preload("rua.tscn").instantiate()
	add_child(room)
	for tick in 8:
		await get_tree().physics_frame
	var hero: Player = room.get_node("Player")
	var forms: FormComponent = hero.get_node("FormComponent")
	var frames := hero.form.sprite_frames
	assert(hero.is_on_floor() and absf(hero.position.y-352.)<1.)
	assert(hero.form != original and frames != original.sprite_frames)
	assert(hero.form.run_speed == original.run_speed and hero.form.jump_velocity == original.jump_velocity)
	assert(hero.get_node("CollisionShape2D").shape.size == original.body_size)
	assert(hero.get_node("Hurtbox/CollisionShape2D").shape.size == original.hurtbox_size)
	for anim in original.sprite_frames.get_animation_names():
		assert(frames.has_animation(anim))
		for i in frames.get_frame_count(anim):
			assert(frames.get_frame_texture(anim,i).get_size() == Vector2(192,192))
	assert(frames.get_frame_count("run")==16 and frames.get_frame_count("shoot_run")==16)
	for i in 3:
		var hit: MeleeAttackData = hero.form.melee_combo[i]
		var old: MeleeAttackData = hero.get_node("Melee").ground_combo[i]
		assert(hit.damage == old.damage and hit.hitbox_size == old.hitbox_size)
		assert(hit.active_time == old.active_time and hit.startup_time == old.startup_time)
		assert(is_equal_approx(hit.duration,frames.get_frame_count(hit.animation)/frames.get_animation_speed(hit.animation)))
	assert(forms.switch_to(forms.forms[1]))
	assert(hero.form.id != &"base")
	assert(forms.switch_to(forms.forms[0]))
	assert(hero.get_node("Sprite").sprite_frames == frames)
	print("OK Aurora: sala, piso, colisões, animações, combo e retorno à Base")
	get_tree().quit()
