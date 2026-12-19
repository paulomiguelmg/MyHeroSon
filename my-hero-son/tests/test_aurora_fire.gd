extends Node
## Percorre cada foco nos dois sentidos com a velocidade da Forma Base.
var failures := 0
var room = preload("res://levels/rooms/room_city_01.tscn").instantiate()
var hero: Player
var health: HealthComponent

func _ready() -> void:
	for child in room.get_children():
		if child is SoldierWalker or child is Turret:
			child.free()
	add_child(room)
	hero = room.player
	hero.hit_stop_enabled = false
	_check(not room.get_node("Wreck438").fired, "carro aguarda aproximação")
	health = hero.get_node("HealthComponent")
	for x in [264,892,1412,1944,2592]:
		for direction in [1,-1]:
			await _jump(x,direction)
	_check(room.get_node("Wreck438").fired and not room.has_node("Wreck438/Heat"), "explosão visual ao passar")
	await _stand(720,372)
	_check(absf(hero.position.y-382.)<1., "apoio na cratera")
	await _stand(1488,350)
	_check(health.current_health==health.max_health, "checkpoint seguro")
	await _stand(264,350)
	_check(health.current_health==health.max_health-1, "contato com fogo tira um ponto")
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	room.queue_free()
	await get_tree().create_timer(.25).timeout
	print("RESULTADO: ", "TUDO PASSOU" if failures==0 else "FALHOU")
	get_tree().quit(int(failures>0))

func _stand(x: float,y: float) -> void:
	hero.position = Vector2(x,y)
	hero.velocity = Vector2.ZERO
	for i in 12: await get_tree().physics_frame

func _jump(x: int, direction: int) -> void:
	await _stand(x-direction*46,350)
	var action := &"move_right" if direction==1 else &"move_left"
	Input.action_press(action)
	Input.action_press(&"jump")
	for i in 44: await get_tree().physics_frame
	Input.action_release(&"jump")
	Input.action_release(action)
	for i in 6: await get_tree().physics_frame
	_check(health.current_health==health.max_health and hero.is_on_floor() and
		(hero.position.x-x)*direction>24, "salto %d sentido %d até %s" % [x,direction,hero.position])

func _check(ok: bool, label: String) -> void:
	if not ok: failures+=1
	print("PASSOU: " if ok else "FALHOU: ",label)
