extends Node
## Controles reais na pista, sem desativar a IA, a gravidade ou a colisão.
const STREET := preload("res://levels/rooms/room_city_01.tscn")
const CROSSING := preload("res://levels/aurora/transito.gd")
enum Route { RUN, DASH, REFUGE, RETREAT, WAIT, JUMP }
var failures := 0


func _ready() -> void:
	GameState.save_path = "user://traffic_%d.save" % OS.get_process_id()
	for route in Route.values():
		await _cross(route, 1)
		await _cross(route, -1)
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(240)
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "FALHOU")
	get_tree().quit(int(failures > 0))


func _cross(route: Route, direction: int) -> void:
	var room: Room = STREET.instantiate()
	add_child(room)
	var hero := room.player
	var lane: CROSSING = room.get_node("PatrolCrossing" if direction == 1 else "VanCrossing")
	var forward := "move_right" if direction == 1 else "move_left"
	var back := "move_left" if direction == 1 else "move_right"
	hero.position = lane.position - Vector2(260*direction,0)
	hero.set_facing(direction)
	var hp := hero.get_health()
	var initial := hp.current_health
	var warning := 0
	var hits := 0
	var on_deck := false
	var passed := false
	var fast := false
	var went_back := false
	var nameplate := "%s %s" % [lane.name, Route.keys()[route]]
	for tick in 255:
		await get_tree().physics_frame
		var x := (hero.position.x - lane.position.x) * direction
		if tick == 10:
			Input.action_press(forward)
		if lane.phase == CROSSING.Phase.WARNING:
			warning += 1
			if lane.vehicle.active or hp.current_health != initial:
				_check(false, nameplate + " aviso sem dano")
				break
		if route == Route.DASH and tick == 98:
			Input.action_press("dash")
		if route == Route.WAIT and x >= -180:
			Input.action_release(forward)
		if route == Route.RETREAT:
			if tick == 32:
				Input.action_release(forward)
				Input.action_press(back)
			if x < -261:
				went_back = true
				Input.action_release(back)
			if tick == 180:
				Input.action_press(forward)
		if route == Route.REFUGE:
			if x >= -210:
				Input.action_press("jump")
			if x >= -133:
				Input.action_release(forward)
			if lane.phase == CROSSING.Phase.MOVING and absf(lane.vehicle.global_position.x-hero.position.x) < 10:
				on_deck = hero.is_on_floor() and absf(hero.position.y - 284.) < 1.
		if route == Route.JUMP and x >= -60 and x <= -5:
			Input.action_press("jump")
		if absf(hero.velocity.x) > 300 and absf(lane.vehicle.global_position.x-hero.position.x) < 60:
			fast = true
		if x > 176:
			passed = true
			Input.action_release(forward)
		hits = maxi(hits, initial - hp.current_health)
	for action in [forward, back, "dash", "jump"]:
		Input.action_release(action)
	var expected := 2 if route in [Route.RUN, Route.DASH, Route.WAIT] else 0
	_check(warning >= 60 and hits == expected and not lane.vehicle.active and
			lane.phase == CROSSING.Phase.CRASHED, "%s aviso %d, dano %d" % [nameplate,warning,hits])
	match route:
		Route.DASH: _check(fast, nameplate + " encontro em alta velocidade")
		Route.REFUGE: _check(on_deck, nameplate + " carro sob a passarela")
		Route.RETREAT: _check(went_back and absf(hero.position.x-lane.position.x) < 180, nameplate + " reentrada")
		Route.JUMP: _check(passed, nameplate + " salto completo")
	room.queue_free()
	await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
