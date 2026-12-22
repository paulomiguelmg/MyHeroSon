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
	_check(room.FIRES.size() == 7, "sete obstáculos de fogo")
	for foot in room.FIRES:
		var fire = room.get_node("Fire%d" % foot.x)
		_check(fire.has_node("Heat") and absf(foot.x-room.get_node("Checkpoint").position.x)>120, "fogo ativo fora do farol %d" % foot.x)
		for direction in [1,-1]:
			await _jump(foot,direction)
	_check(room.get_node("Wreck438").fired and not room.has_node("Wreck438/Heat"), "explosão visual ao passar")
	await _stand(720,372)
	_check(absf(hero.position.y-382.)<1., "apoio na cratera")
	for direction in [1, -1]:
		await _viaduct(direction)
	await _high_gap()
	await _stand(3536,350)
	_check(health.current_health==health.max_health, "checkpoint seguro")
	for x in [376,3440,4824]:
		var top := 320 if x == 3440 else 288
		await _stand(x,top-8)
		_check(absf(hero.position.y-top)<1., "topo da barricada %d" % x)
	# O degrau de 2 px entre a caixa e o concreto bloqueava a volta.
	await _stand(3748,316)
	Input.action_press("move_left")
	for i in 36: await get_tree().physics_frame
	Input.action_release("move_left")
	_check(hero.position.x < 3678 and hero.is_on_floor(), "volta sem prender o pé na caixa")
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

# As rampas são superfícies contínuas, sem quicar ou exigir saltos.
func _viaduct(direction: int) -> void:
	var action := &"move_right" if direction == 1 else &"move_left"
	for side: int in [1, -1]:
		var rising := direction == side
		var base := 976 if side == 1 else 3360
		var crest := 1520 if side == 1 else 2592
		var top := 192 if side == 1 else 96
		var destination := crest if rising else base
		await _stand(base if rising else crest, 350 if rising else top-2)
		Input.action_press(action)
		var grounded := true
		for tick in 480:
			await get_tree().physics_frame
			grounded = grounded and hero.is_on_floor()
			if (hero.position.x-destination)*direction >= 0:
				break
		Input.action_release(action)
		_check(grounded and absf(hero.position.x-destination)<3. and
				absf(hero.position.y-(top if rising else 352))<1., "rampa contínua até %d" % destination)

	# Na passarela, a Base consegue escapar pelos dois lados de cada fratura.
	for gap: Vector2i in [Vector2i(1760,1936), Vector2i(2208,2352)]:
		var edge: int = gap.y if direction == 1 else gap.x
		var height := 96 if edge == 2352 else 192
		await _stand(edge-direction*28,302)
		Input.action_press(action)
		Input.action_press(&"jump")
		var kicks := 0
		var landed := false
		for tick in 160:
			await get_tree().physics_frame
			var state: StringName = hero.get_node("StateMachine").current_state.name
			if state == PlayerState.FALL:
				Input.action_release(&"jump")
			if state == PlayerState.WALL_SLIDE and not Input.is_action_pressed(&"jump"):
				Input.action_press(&"jump")
				kicks += 1
			if hero.is_on_floor() and absf(hero.position.y-height)<1.:
				landed = true
				break
		Input.action_release(&"jump")
		Input.action_release(action)
		_check(landed and kicks>0 and not hero.can_wall_climb() and health.current_health==health.max_health,
				"saída pela face %d com %d impulsos, sem Tigre" % [edge,kicks])


# Sem a impulsão final, o dash termina no pilar, não no asfalto.
func _high_gap() -> void:
	await _stand(2180, 190)
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	var spent := false
	var restored := false
	for tick in 170:
		if tick == 17:
			Input.action_press(&"dash")
		if tick == 19:
			Input.action_release(&"dash")
			Input.action_release(&"jump")
		await get_tree().physics_frame
		spent = spent or hero.air_dashes_left == 0
		if spent and not hero.is_on_floor() and hero.is_on_wall() and hero.air_dashes_left == 1:
			restored = true
		if tick > 20 and hero.is_on_floor():
			break
	Input.action_release(&"move_right")
	_check(restored, "o contato com o pilar alto recarrega o dash aéreo")
	_check(hero.is_on_floor() and absf(hero.position.y-304.)<1. and hero.position.x>2320
			and health.current_health == health.max_health, "sem o salto na parede, queda na lateral segura")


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
