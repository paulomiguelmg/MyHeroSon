extends Node

const VIP = preload("res://levels/rooms/room_jungle_03.tscn")
const SHOT = preload("res://entities/enemies/casino/vip_shot.gd")
var room: Room
var hero: Player
var failures := 0
var cards: Array[Vector2] = []
var hearts := 0
var lasers: Array[Vector2] = []

func _ready() -> void:
	GameState.save_path = "user://test_vip.json"
	GameState.reset()
	await _cards()
	await _reverse()
	await _balcony()
	await _ride()
	await _cover()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "%d FALHAS" % failures)
	get_tree().quit(0 if failures == 0 else 1)

func _open(x: float,y: float) -> void:
	room = VIP.instantiate()
	add_child(room)
	hero = room.player
	cards.clear()
	hearts = 0
	lasers.clear()
	room.child_entered_tree.connect(func(node: Node):
		if node is SHOT:
			if node.laser:
				lasers.append(node.velocity)
			else:
				cards.append(node.velocity)
				if node.heart:
					hearts += 1
	)
	_move(x,y)

func _move(x: float,y: float) -> void:
	hero.global_position = Vector2(x,y)
	hero.velocity = Vector2.ZERO
	(hero.get_node("Camera2D") as PlayerCamera).snap_to_player()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _close() -> void:
	room.queue_free()
	await _frames(3)

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", what)

func _cards() -> void:
	_open(414,160)
	var dealer := room.get_node("Crupie")
	await _frames(76)
	_check(cards.is_empty() and dealer.phase == dealer.Phase.SHOW, "mostra o leque antes de lançar")
	await _frames(15)
	_check(cards.size() == 3 and cards[0].y < 0 and cards[1].y == 0 and cards[2].y > 0
		and cards[1].x < 0, "três direções na mesma salva")
	Input.action_press(&"jump")
	await _frames(24)
	Input.action_release(&"jump")
	await _frames(104)
	_check(cards.size() == 6 and hearts == 0 and hero.get_health().current_health == 16,
		"o salto vence a primeira salva e a segunda é comum")
	Input.action_press(&"jump")
	await _frames(24)
	Input.action_release(&"jump")
	await _frames(67)
	Input.action_press(&"move_left")
	await _frames(33)
	Input.action_release(&"move_left")
	_check(dealer.queen and dealer.phase == dealer.Phase.SHOW and hearts == 0, "Dama de Copas visível na terceira mão")
	var before: float = dealer.timer
	get_tree().paused = true
	for i in 5:
		await get_tree().process_frame
	get_tree().paused = false
	_check(before == dealer.timer, "pausa congela a revelação")
	await _frames(58)
	var sum := Vector2.ZERO
	var directions := {}
	for v in cards.slice(6):
		sum += v
		directions[roundi(v.angle()*100)] = true
	_check(hearts == 16 and sum.length() < 0.01 and directions.size() == 16, "dezesseis raios de copas em 360 graus")
	Input.action_press(&"jump")
	await _frames(25)
	Input.action_release(&"jump")
	await _frames(48)
	_check(hero.get_health().current_health == 16, "recuo e salto deixam passar a rajada")
	await _frames(72)
	_check(cards.size() == 25 and hearts == 16 and not dealer.queen,
		"depois da Dama, o Crupiê volta às três cartas")
	await _close()

func _reverse() -> void:
	_open(742,160)
	await _frames(129)
	_check(cards.size()==3 and cards[1].x > 0 and hero.get_health().current_health == 15,
		"um dano pela direita mesmo com cartas simultâneas")
	room.get_node("Crupie").health.take_damage(5,hero.position)
	await _frames(190)
	_check(cards.size()==3,"morte cancela o próximo embaralhamento")
	await _close()

func _balcony() -> void:
	for point in [Vector2(3550,288), Vector2(3984,320), Vector2(3670,160)]:
		_open(point.x,point.y)
		var dealer := room.get_node("CrupieVaranda")
		await _frames(99)
		_check(dealer.queen and dealer.phase == dealer.Phase.SHOW and cards.is_empty(),
			"varanda mostra a Dama na abertura em %s" % point)
		await _frames(24)
		var live := {}
		for shot in room.get_children():
			if shot is SHOT and shot.heart and shot.distance > 40:
				live[roundi(shot.velocity.angle()*100)] = true
		_check(hearts == 16 and live.size() == 16, "círculo completo após sair da mão em %s" % point)
		await _frames(12)
		var across := 0
		for shot in room.get_children():
			if shot is SHOT and shot.heart and shot.velocity.y <= 0.01:
				across += 1
		# Uma carta some ao atingir Miguel na plataforma superior.
		var hits := 16 - hero.get_health().current_health
		_check(across + hits == 9, "cartas atravessam os apoios da varanda em %s" % point)
		if point.y == 160:
			_check(hits == 1, "a salva alcança o jogador na plataforma superior")
		await _frames(115)
		_check(cards.size() == 19 and hearts == 16, "o leque vem depois da Dama na varanda")
		await _close()

func _ride() -> void:
	for delay in [0,34,68]:
		_open(2464,224)
		var wheel := room.get_node("Roleta")
		await _frames(delay+3)
		var top: Node2D = wheel.pads[0]
		for pad in wheel.pads:
			if pad.global_position.y < top.global_position.y:
				top = pad
		var start := top.global_position
		_move(start.x,start.y-8)
		await _frames(37)
		_check(hero.is_on_floor() and hero.position.x > start.x + 28
			and absf(hero.position.y-top.global_position.y) < 4, "apoio transporta Miguel na fase %d" % delay)
		await _close()

func _cover() -> void:
	_open(4320,320)
	var drone := room.get_node("Drone")
	await _frames(220)
	_check(lasers.is_empty() and hero.get_health().current_health == 16,"coluna protege a aproximação")
	_move(4656,320)
	for i in 310:
		await _frames(1)
		if drone.phase == drone.Phase.LOCK:
			break
	var direction: Vector2 = drone.global_position.direction_to(drone.target)
	_check(drone.phase == drone.Phase.LOCK, "mira trava à vista")
	_move(4780,320)
	await _frames(21)
	_check(lasers.size()==1 and lasers[0].normalized().dot(direction) > 0.999,"tiro mantém a última direção vista")
	await _close()
