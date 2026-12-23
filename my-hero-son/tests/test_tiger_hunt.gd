extends Node
## Luta na arena da campanha, com Miguel na Forma Base e comandos reais.
const ARENA := preload("res://levels/rooms/room_boss_tiger.tscn")
var hero: Player
var tiger: BossTiger
var machine: StateMachine
var failures := 0


func _ready() -> void:
	GameState.save_path = "user://tiger_hunt_%d.save" % OS.get_process_id()
	GameState.reset()
	for side in [-1, 1]:
		for evade in [false, true]:
			await _fight(&"Crossing", side, evade)
			await _fight(&"Burst", side, evade)
			await _fight(&"Barrage", side, evade)
	_release()
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(240)
	await get_tree().process_frame
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "FALHOU")
	get_tree().quit(int(failures > 0))


func _fight(attack: StringName, side: int, evade: bool) -> void:
	_release()
	GameState.reset()
	var arena: BossArena = ARENA.instantiate()
	add_child(arena)
	hero = arena.player
	tiger = arena.boss as BossTiger
	hero.hit_stop_enabled = false
	tiger.idle_time = 999.
	machine = tiger.get_node("StateMachine")
	for tick in 200:
		await get_tree().physics_frame
		if machine.current_state.name == &"Idle":
			break
	tiger.position = Vector2(320 - side * 145, 240)
	hero.position = Vector2(320 + side * 145, 240)
	hero.set_facing(-side)
	tiger.set_facing(side)
	await get_tree().physics_frame
	var hp := hero.get_health().current_health
	var hp_boss := tiger.health.current_health
	var label := "%s %d %s" % [attack, side, "esquiva" if evade else "alvo parado"]
	var back := &"move_left" if side < 0 else &"move_right"
	var first_mark := -1
	var cuts := 0
	var pulses := 0
	var previous := false
	var warning := -1
	var low := false
	var anchor := 0.
	var walls := []
	var contacts := 0
	var anchors: Array[Vector2] = []
	var max_slip := 0.0
	var planted := {}
	machine.transition_to(attack)
	for tick in 310:
		await get_tree().physics_frame
		if tiger.marked and first_mark == -1:
			first_mark = tick
			anchor = tiger.mark.x
		if tiger.marked and anchor != tiger.mark.x:
			_check(false, label + " mudou a mira depois do aviso")
		if tiger.braced and (walls.is_empty() or walls.back() != tiger.facing):
			walls.append(tiger.facing)
			anchors.append(tiger.position)
		if tiger.warning and warning < 0:
			warning = tick
		if tiger.claw_hitbox.active and not previous:
			cuts += 1
		previous = tiger.claw_hitbox.active
		low = low or (tiger.is_on_all_fours() and tiger.get_pose() == &"run")
		if tiger.get_pose() == &"run":
			var paws: Array = tiger.armor.feet + tiger.armor.wrists
			for i in paws.size():
				var foot: Vector2 = paws[i]
				if absf(foot.y + 9.) < .001:
					var x := tiger.position.x + foot.x * tiger.facing
					if planted.has(i):
						max_slip = maxf(max_slip, absf(planted[i] - x))
						contacts += 1
					planted[i] = x
				else:
					planted.erase(i)
		pulses = maxi(pulses, get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).size())
		if evade:
			match attack:
				&"Crossing":
					if first_mark >= 0 and tick == first_mark + 14:
						Input.action_press(back)
						Input.action_press("dash")
					if first_mark >= 0 and tick == first_mark + 32:
						_release()
						hero.set_facing(-side)
					if first_mark >= 0 and tick == first_mark + 54:
						Input.action_press("shoot")
				&"Burst":
					if tick == 52:
						Input.action_press("jump")
					if tick == 76:
						Input.action_release("jump")
				&"Barrage":
					if warning >= 0 and tick == warning + 6:
						Input.action_press(&"move_right" if side < 0 else &"move_left")
						Input.action_press("jump")
					if warning >= 0 and tick == warning + 14:
						Input.action_press("dash")
					if warning >= 0 and tick == warning + 44:
						_release()
		if machine.current_state.name == &"Idle":
			break
	_release()
	_check(
		(
			machine.current_state.name == &"Idle"
			and not tiger.is_body_harmful()
			and not tiger.claw_hitbox.active
			and not tiger.braced
			and not tiger.marked
		),
		label + " recupera a guarda"
	)
	match attack:
		&"Crossing":
			_check(
				walls == [side, -side, side] and first_mark > 0,
				label + " cruza entre três apoios " + str(walls)
			)
			if anchors.size() == 3:
				_check(
					(
						absf(absf(anchors[0].x - anchors[1].x) - 552.) < .5
						and absf(anchors[0].x - anchors[2].x) < 1.
						and anchors[0].y - anchors[2].y > 100.
					),
					label + " alcance das diagonais " + str(anchors)
				)
			if evade:
				_check(tiger.health.current_health < hp_boss, label + " permite contra-ataque")
		&"Burst":
			_check(pulses == 3 and not tiger.aiming, label + " três disparos e arma recolhida")
		&"Barrage":
			_check(
				low and contacts > 0 and max_slip < 0.1 and cuts == 3,
				label + " corre em quatro patas e corta três vezes"
			)
	var lost := hp - hero.get_health().current_health
	var expected := tiger.pounce_damage if attack == &"Crossing" else 2
	_check(lost == 0 if evade else lost == expected, label + " dano %d" % lost)
	arena.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame


func _release() -> void:
	for action in ["move_left", "move_right", "shoot", "jump", "dash"]:
		Input.action_release(action)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
