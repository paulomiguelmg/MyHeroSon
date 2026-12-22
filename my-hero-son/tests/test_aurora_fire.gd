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
	_check(room.FIRES.size() == 5, "cinco obstáculos de fogo")
	for foot in room.FIRES:
		var fire = room.get_node("Fire%d" % foot.x)
		_check(fire.has_node("Heat") and absf(foot.x-1488)>120, "fogo ativo fora do farol %d" % foot.x)
		for direction in [1,-1]:
			await _jump(foot,direction)
	_check(room.get_node("Wreck438").fired and not room.has_node("Wreck438/Heat"), "explosão visual ao passar")
	await _stand(720,372)
	_check(absf(hero.position.y-382.)<1., "apoio na cratera")
	for direction in [1, -1]:
		await _viaduct(direction)
	await _stand(1488,350)
	_check(health.current_health==health.max_health, "checkpoint seguro")
	for x in [376,1392,2776]:
		var top := 320 if x == 1392 else 288
		await _stand(x,top-8)
		_check(absf(hero.position.y-top)<1., "topo da barricada %d" % x)
	# O degrau de 2 px entre a caixa e o concreto bloqueava a volta.
	await _stand(1700,316)
	Input.action_press("move_left")
	for i in 36: await get_tree().physics_frame
	Input.action_release("move_left")
	_check(hero.position.x < 1630 and hero.is_on_floor(), "volta sem prender o pé na caixa")
	await _stand(240,350)
	_check(health.current_health==health.max_health-1, "contato com fogo tira um ponto")
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	room.queue_free()
	await get_tree().create_timer(.25).timeout
	# Liberar as vozes também em execução com --fixed-fps.
	OS.delay_msec(200)
	await get_tree().process_frame
	print("RESULTADO: ", "TUDO PASSOU" if failures==0 else "FALHOU")
	get_tree().quit(int(failures>0))

# O primeiro salto com dash deve falhar sem dano. Repetir do chão com
# a mesma Forma e usar o impulso da parede deve levar ao topo.
func _viaduct(direction: int) -> void:
	var edge := 1120 if direction == 1 else 1312
	var action := &"move_right" if direction == 1 else &"move_left"
	await _stand(edge - direction * 36, 350)
	Input.action_press(action)
	Input.action_press(&"jump")
	var spent := false
	var restored := false
	for tick in 105:
		if tick == 12:
			Input.action_press(&"dash")
		await get_tree().physics_frame
		spent = spent or hero.air_dashes_left == 0
		if spent and not hero.is_on_floor() and hero.is_on_wall() and hero.air_dashes_left == 1:
			restored = true
	Input.action_release(&"dash")
	Input.action_release(&"jump")
	_check(restored, "a parede recarrega o dash aéreo no sentido %d" % direction)
	_check(hero.is_on_floor() and absf(hero.position.y - 352.) < 1.
			and absf(hero.position.x - edge) < 9. and health.current_health == health.max_health,
			"tentativa com dash volta ao chão seguro no sentido %d" % direction)
	await get_tree().physics_frame
	Input.action_press(&"jump")
	var kicked := false
	var landed := false
	for tick in 90:
		await get_tree().physics_frame
		var state: StringName = hero.get_node("StateMachine").current_state.name
		if state == PlayerState.FALL:
			Input.action_release(&"jump")
		if not kicked and state == PlayerState.WALL_SLIDE:
			Input.action_press(&"jump")
			kicked = true
		if hero.is_on_floor() and absf(hero.position.y - 224.) < 1.:
			landed = true
			break
	Input.action_release(&"jump")
	Input.action_release(action)
	_check(kicked and landed and not hero.can_wall_climb() and health.current_health == health.max_health,
			"salto na parede da Base alcança o topo no sentido %d" % direction)


func _stand(x: float,y: float) -> void:
	hero.position = Vector2(x,y)
	hero.velocity = Vector2.ZERO
	for i in 12: await get_tree().physics_frame

func _jump(foot: Vector2, direction: int) -> void:
	var x := int(foot.x)
	await _stand(x-direction*46,foot.y-2)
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
