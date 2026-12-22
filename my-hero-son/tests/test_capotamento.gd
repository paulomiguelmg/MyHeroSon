extends Node
## Controles da Forma Base, sem invulnerabilidade nem salto programado no herói.
const STREET := preload("res://levels/rooms/room_city_01.tscn")
const CRASH := preload("res://levels/aurora/capotamento.gd")
enum Route { JUMP, GROUND_DASH, AIR_DASH, LATE, WAIT }
var failures := 0


func _ready() -> void:
	GameState.save_path = "user://impact_%d.save" % OS.get_process_id()
	for direction in [1,-1]:
		for route in Route.values():
			await _cross(direction,route)
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(240)
	await get_tree().process_frame
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "FALHOU")
	get_tree().quit(int(failures > 0))


func _cross(direction: int, route: Route) -> void:
	var room: Room = STREET.instantiate()
	add_child(room)
	var hero := room.player
	var crash: CRASH = room.get_node("Rollover")
	var forward := "move_right" if direction == 1 else "move_left"
	hero.position = crash.position - Vector2(187 * direction, 0)
	hero.set_facing(direction)
	var hp := hero.get_health()
	var initial := hp.current_health
	var launch := -1
	var flipped := false
	var seen_gap := false
	var pinned := 0
	var landed := false
	var bounced := false
	var passed := false
	var jumped_from_dash := false
	var panel = room.get_node("Viaduct").panels[4 if direction == 1 else 3]
	for tick in 280:
		await get_tree().physics_frame
		var x := (hero.position.x-crash.position.x)*direction
		if tick == 100 and route != Route.WAIT:
			Input.action_press(forward)
		if route == Route.GROUND_DASH and tick == 104:
			Input.action_press("dash")
		var distance := 152 if route == Route.GROUND_DASH else 122
		if x >= -distance and launch < 0:
			launch = tick
			Input.action_press("jump")
		if launch >= 0 and route in [Route.AIR_DASH, Route.LATE]:
			if tick == launch + (17 if route == Route.AIR_DASH else 42):
				Input.action_press("dash")
		jumped_from_dash = jumped_from_dash or hero.is_dash_jumping
		if crash.phase == CRASH.Phase.FLIP:
			var car := crash.hazard
			var pitch := -car.rotation * direction
			var front := car.transform * (CRASH.BUMPER * Vector2(direction,1))
			if pitch > .1 and front.distance_to(CRASH.LIP * Vector2(direction,1)) < .5:
				pinned += 1
			if pitch > 1.4 and car.position.y < -76.:
				flipped = true
			if pitch > 2.9 and car.position.y >= -24.:
				landed = true
			if landed and car.position.y < -28. and car.position.x * direction < 15.:
				bounced = true
		if panel.phase == panel.Phase.ABSENT:
			seen_gap = true
		if x >= 151:
			Input.action_release(forward)
			passed = hero.is_on_floor() or passed
		if hp.current_health != initial:
			Input.action_release(forward)
	for action in [forward,"jump","dash"]:
		Input.action_release(action)
	var loss := initial - hp.current_health
	var expected := 0 if route in [Route.WAIT,Route.AIR_DASH] else CRASH.DAMAGE
	var motion := pinned >= 6 and flipped and landed and bounced
	var success := motion and seen_gap and crash.phase == CRASH.Phase.BURNING and loss == expected
	if route == Route.AIR_DASH:
		success = success and passed
	if route == Route.GROUND_DASH:
		success = success and jumped_from_dash
	if not success:
		failures += 1
	print("PASSOU: " if success else "FALHOU: ", Route.keys()[route], " sentido ", direction,
			" movimento ",motion," dano ",loss," pouso ",passed, " posição ", hero.position)
	room.queue_free()
	await get_tree().process_frame
