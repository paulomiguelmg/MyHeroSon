extends Node
## Confere a escala aprovada e o combo com um único toque em cada direção.
const AVENIDA := preload("res://tests/tigre_solar/avenida.tscn")
const TIGRE := preload("res://data/forms/tiger_form.tres")
var failures := 0


func _ready() -> void:
	for direction in [1, -1]:
		await _fight(direction)
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	# O mixer de áudio usa tempo real, mesmo com --fixed-fps.
	await get_tree().create_timer(0.25).timeout
	OS.delay_msec(200)
	await get_tree().process_frame
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "FALHOU")
	get_tree().quit(int(failures > 0))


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
	for tick in 100:
		await get_tree().physics_frame
	_check(hits == [2, 4] and not is_instance_valid(guard),
			"um toque derrota o Vigia em dois impactos, direção %d" % direction)
	_check(hero.get_health().current_health == health and not melee.is_swinging(),
			"Miguel recupera o controle sem perder vida, direção %d" % direction)
	room.queue_free()
	await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
