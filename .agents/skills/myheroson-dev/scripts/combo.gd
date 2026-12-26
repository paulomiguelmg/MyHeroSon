extends SceneTree

# Amostra o estado em ticks de física, sem alterar o jogador ou o save real.
func _initialize() -> void:
	call_deferred("_trace")


func _trace() -> void:
	var state = root.get_node("GameState")
	state.save_path = "user://combo_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	var room = load("res://levels/rooms/room_city_01.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	var hero = room.get_node("Player")
	hero.position.x = 152
	hero.hit_stop_enabled = false
	var sprite = hero.get_node("Sprite")
	var order := []
	var previous := ""
	var last := -1
	for tick in 92:
		await physics_frame
		if tick in [10, 23, 34]:
			Input.action_press(&"melee")
		if tick in [12, 25, 36]:
			Input.action_release(&"melee")
		var anim := str(sprite.animation)
		if previous != anim:
			if previous.begins_with("slash_"):
				print("%s terminou em %d/%d → %s[%d]" % [previous, last,
					sprite.sprite_frames.get_frame_count(previous) - 1, anim, sprite.frame])
			if anim.begins_with("slash_"):
				order.append(anim)
			previous = anim
		last = sprite.frame
	# Com --fixed-fps o relógio do jogo avança mais rápido que o mixer.
	var audio = root.get_node("Audio")
	for id in audio.get_sound_ids():
		audio.stop(id)
	room.queue_free()
	await process_frame
	OS.delay_msec(130)
	await create_timer(0.4).timeout
	if FileAccess.file_exists(state.save_path):
		DirAccess.remove_absolute(state.save_path)
	if order != ["slash_1", "slash_2", "slash_3"] or previous.begins_with("slash_"):
		push_error("Sequência incompleta ou inesperada %s" % [order])
		quit(1)
		return
	print("OK Combo")
	quit()
