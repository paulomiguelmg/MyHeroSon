extends Node
## Controles reais na pista, sem desativar a IA, a gravidade ou a colisão.
const STREET := preload("res://levels/rooms/room_city_01.tscn")
const CROSSING := preload("res://levels/aurora/transito.gd")
enum Route { RUN, DASH, REFUGE, RETREAT, WAIT, JUMP }
var failures := 0


func _ready() -> void:
	GameState.save_path = "user://traffic_%d.save" % OS.get_process_id()
	for direction in [1, -1]:
		for lane in ["FamilyCrossing", "VanCrossing", "RampCrossing"]:
			for route in Route.values():
				if lane == "RampCrossing" and route == Route.REFUGE:
					continue
				await _cross(route, direction, lane)
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(240)
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "FALHOU")
	get_tree().quit(int(failures > 0))


func _cross(route: Route, direction: int, lane_id: String) -> void:
	var room: Room = STREET.instantiate()
	add_child(room)
	var hero := room.player
	var lane: CROSSING = room.get_node(lane_id)
	var forward := "move_right" if direction == 1 else "move_left"
	var back := "move_left" if direction == 1 else "move_right"
	hero.position = lane.to_global(Vector2(-260*direction,-4))
	hero.set_facing(direction)
	var hp := hero.get_health()
	var initial := hp.current_health
	var warning := 0
	var hits := 0
	var on_deck := false
	var passed := false
	var speed := 0.
	var impact_speed := 0.
	var went_back := false
	var rear_contact := 0
	var last_center := Vector2.ZERO
	var drifting := false
	var nameplate := "%s %s %d" % [lane.name, Route.keys()[route], direction]
	for tick in 290:
		await get_tree().physics_frame
		var x := lane.to_local(hero.position).x * direction
		if lane.phase == CROSSING.Phase.FALLING and route == Route.REFUGE:
			var car := lane.vehicle
			var pitch := -car.rotation * direction
			var axle: Vector2 = CROSSING.AXLES[lane.model]
			var rear := car.transform * Vector2(axle.y*direction,-12)
			var texture: Texture2D = CROSSING.BODIES[lane.model]
			var center := car.transform * Vector2(0,-texture.get_height()*.25)
			if pitch > .02 and pitch < .3 and absf(rear.y + 12.) < .5:
				rear_contact += 1
			if center.y > 75. and (last_center.x-center.x)*direction > .5 and pitch > 1.1:
				drifting = true
			last_center = center
		if tick == 10:
			Input.action_press(forward)
		if lane.phase == CROSSING.Phase.WARNING:
			warning += 1
			if lane.vehicle.active or hp.current_health != initial:
				_check(false, nameplate + " aviso sem dano")
				break
		if route == Route.DASH and tick == 93:
			Input.action_press("dash")
		if route == Route.WAIT and x >= -120:
			Input.action_release(forward)
		if route == Route.RETREAT:
			if tick == 32:
				Input.action_release(forward)
				Input.action_press(back)
			if x < (-261 if lane.ramp else -355):
				went_back = true
				Input.action_release(back)
			if tick == 165:
				if not lane.ramp:
					Input.action_press("jump")
				Input.action_press(forward)
		if route == Route.RETREAT and not lane.ramp and tick == 182:
			Input.action_press("dash")
		if route == Route.REFUGE:
			if x >= -210:
				Input.action_press("jump")
			if x >= -133:
				Input.action_release(forward)
			if lane.phase == CROSSING.Phase.MOVING and absf(lane.vehicle.global_position.x-hero.position.x) < 10:
				on_deck = hero.is_on_floor() and absf(hero.position.y - 272.) < 1.
		if route == Route.JUMP and x >= -84 and x <= -5:
			Input.action_press("jump")
		if hits == 0 and hp.current_health < initial:
			impact_speed = speed
		speed = hero.velocity.length()
		if x > 176:
			passed = true
			Input.action_release(forward)
		hits = maxi(hits, initial - hp.current_health)
	for action in [forward, back, "dash", "jump"]:
		Input.action_release(action)
	var expected := 2 if route in [Route.RUN, Route.DASH, Route.WAIT] else 0
	_check(warning >= 60 and hits == expected and not lane.vehicle.active and
			lane.phase == (CROSSING.Phase.CRASHED if lane.ramp else CROSSING.Phase.GONE), "%s aviso %d, dano %d" % [nameplate,warning,hits])
	match route:
		Route.DASH: _check(impact_speed >= hero.form.dash_speed - 1., "%s impacto a %.1f px/s" % [nameplate,impact_speed])
		Route.REFUGE:
			_check(on_deck, nameplate + " carro sob a passarela")
			_check(rear_contact >= 6 and drifting, nameplate + " apoio traseiro e avanço em queda")
		Route.RETREAT: _check(went_back and absf(hero.position.x-lane.position.x) < 180, nameplate + " reentrada")
		Route.JUMP: _check(passed, nameplate + " salto completo")
	room.queue_free()
	await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
