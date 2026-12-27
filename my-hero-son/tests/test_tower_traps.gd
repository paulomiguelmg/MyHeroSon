extends Node

## Encontros isolados nas salas de campanha. O percurso sem reposicionar o
## jogador e com todos os inimigos fica em aurora/percurso_torre.tscn.
const FIRST := "res://levels/rooms/room_tower_01.tscn"
const SHAFT := "res://levels/rooms/room_tower_03.tscn"
const FINAL := "res://levels/rooms/room_tower_05.tscn"

var _room: Room
var _player: Player
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	GameState.save_path = "user://test_tower_traps_%d.json" % OS.get_process_id()
	GameState.reset()
	for action: StringName in InputMap.get_actions():
		InputMap.action_erase_events(action)
	await _door()
	await _carts()
	await _blade()
	await _platform()
	await _lift()
	await _respawn()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	await TestExit.finish(get_tree(), _failures)


func _load(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	_room = get_tree().current_scene as Room
	_player = _room.player
	await _wait(4)


func _place(x: float, y: float) -> void:
	_player.position = Vector2(x,y)
	_player.velocity = Vector2.ZERO
	await _wait(3)


func _door() -> void:
	await _load(FIRST)
	var door := _room.get_node("PortaLobby") as TowerTrap
	var hp := _player.get_health()
	await _place(352,1312)
	var time := door.elapsed
	get_tree().paused = true
	await _wait(44)
	get_tree().paused = false
	_check(door.phase == TowerTrap.Phase.WARN and is_equal_approx(time,door.elapsed),
		"pausa conserva o movimento da trava")
	await _wait(26)
	_check(hp.current_health == 16, "porta só causa dano depois da antecipação")
	await _wait(90)
	_check(hp.current_health == 13 and door.phase == TowerTrap.Phase.SPENT, "uma detonação tira 3 PV")
	await _place(352,1312)
	await _wait(58)
	_check(hp.current_health == 13, "porta rompida permite voltar")
	await _load(FIRST)
	await _place(440,1312)
	await _wait(54)
	_check(_player.get_health().current_health == 16, "aproximação pela direita fora do raio não leva dano")


func _carts() -> void:
	await _load(FIRST)
	var cart := _room.get_node("BagagemLobby") as TowerTrap
	await _wait(75)
	_check(cart.phase == TowerTrap.Phase.IDLE, "carrinho do andar seguinte espera o jogador")
	await _place(355,1120)
	await _wait(45)
	_check(cart.phase == TowerTrap.Phase.LIVE and cart.position.x > 75, "carrinho destrava e acelera")
	await _wait(85)
	_check(_player.get_health().current_health == 13 and cart.phase == TowerTrap.Phase.SPENT,
		"colisão com a bagagem detona uma vez")
	await _load(FIRST)
	cart = _room.get_node("BagagemLobby") as TowerTrap
	await _place(355,1120)
	# O soldado fica atrás da mala, fora da linha do projétil simples.
	var guard := _room.get_node("SoldierWalker1") as SoldierWalker
	guard.position = Vector2(47,1120)
	guard.walk_speed = 0
	_player.set_facing(-1)
	Input.action_press(&"shoot")
	await _wait(3)
	Input.action_release(&"shoot")
	await _wait(55)
	_check(cart.phase == TowerTrap.Phase.SPENT and cart.position.x < 200 and _player.get_health().current_health == 16,
		"canhão detona a carga antes do contato")
	_check(not is_instance_valid(guard), "explosão das malas derruba a sentinela atrás da carga")
	await _load(FIRST)
	cart = _room.get_node("BagagemLobby") as TowerTrap
	await _place(280,1120)
	for i in 100:
		if cart.position.x > 196:
			break
		await _wait(1)
	Input.action_press(&"jump")
	await _wait(24)
	Input.action_release(&"jump")
	await _wait(48)
	_check(_player.get_health().current_health == 16 and cart.phase == TowerTrap.Phase.SPENT
			and is_equal_approx(cart.distance, cart.travel), "salto deixa o carrinho seguir até o batente")
	await _load(FINAL)
	cart = _room.get_node("BagagemExecutiva") as TowerTrap
	await _place(413,1632)
	await _wait(46)
	_check(cart.position.x < 560 and cart.position.x > 420, "bagageiro da Cúpula vem da direita")


func _blade() -> void:
	await _load(FIRST)
	var saw := _room.get_node("SerraLobby") as TowerTrap
	var cart := _room.get_node("BagagemLobby") as TowerTrap
	cart.queue_free()
	# Isolar o dano da serra. O recuo pode pegar a cura de cima.
	_room.get_node("Kit62").queue_free()
	await _place(105,1056)
	await _wait(20)
	_check(saw.phase == TowerTrap.Phase.WARN and _player.get_health().current_health == 16,
		"serra gira recolhida sem machucar")
	await _wait(75)
	_check(_player.get_health().current_health == 14 and saw.phase == TowerTrap.Phase.REST,
		"disco estende, acerta uma vez e recolhe")
	await _wait(60)
	_check(_player.get_health().current_health == 14, "intervalo para recuperar o controle")
	# O primeiro apoio já caiu. Aguarda sua volta fora da zona da serra.
	await _place(330,1120)
	await _wait(210)
	await _place(105,1056)
	await _wait(64)
	_check(_player.get_health().current_health == 12, "a próxima extensão volta a causar dano")


func _platform() -> void:
	await _load(FIRST)
	await _place(520,1248)
	await _wait(45)
	_check(_player.is_on_floor() and absf(_player.position.y-1248)<1, "o apoio range antes de soltar")
	get_tree().paused = true
	await _wait(65)
	get_tree().paused = false
	await _wait(5)
	_check(_player.is_on_floor() and absf(_player.position.y-1248)<1, "a pausa preserva o prazo do apoio")
	await _wait(60)
	_check(_player.is_on_floor() and absf(_player.position.y-1312)<1, "ficar parado derruba o herói no patamar")
	await _wait(125)
	Input.action_press(&"jump")
	await _wait(22)
	Input.action_release(&"jump")
	await _wait(26)
	_check(_player.is_on_floor() and absf(_player.position.y-1248)<1, "o apoio rearmado aceita outro salto")


func _lift() -> void:
	await _load(FIRST)
	_room.get_node("Turret1").queue_free()
	var lift := _room.get_node("Lift") as TowerLift
	await _place(498,544)
	await _wait(70)
	_check(lift.ride == TowerLift.Ride.UP and _player.position.y < 500,
		"cabine transporta o jogador enquanto a câmera acompanha")
	await _wait(55)
	_check(absf(_player.position.y-352)<2 and _player.is_on_floor(), "cabine chega nivelada com a próxima laje")
	Input.action_press(&"move_left")
	await _wait(34)
	Input.action_release(&"move_left")
	await _wait(245)
	_check(lift.ride == TowerLift.Ride.BOARD and absf(lift.position.y-544)<1,
		"cabine vazia retorna para quem caiu")
	await _load("res://levels/rooms/room_tower_02.tscn")
	Input.action_press(&"move_right")
	await _wait(63)
	Input.action_release(&"move_right")
	_check(_player.position.y > 1696 and _player.process_mode == Node.PROCESS_MODE_DISABLED,
		"a cabine desce com Miguel antes da troca")
	await _wait(87)
	var room := get_tree().current_scene as Room
	_check(room and room.scene_file_path == FIRST and room.player.is_physics_processing()
		and room.player.position.distance_to(Vector2(524,160)) < 4,
		"a volta sai no alto do saguão, com o controle restaurado")


func _respawn() -> void:
	await _load(SHAFT)
	await _place(426,1408)
	_check(GameState.is_checkpoint(SHAFT,&"shaft"), "farol do elevador ativo")
	var hp := _player.get_health()
	hp.take_damage(hp.current_health-1,_player.position)
	await _wait(83)
	await _place(264,224)
	var original := _room.get_instance_id()
	for i in 270:
		await _wait(1)
		var next := get_tree().current_scene as Room
		if next and next.get_instance_id() != original and not RoomTransition.is_active():
			_room = next
			_player = next.player
			break
	_check(is_instance_valid(_room) and _room.get_instance_id() != original and _room.scene_file_path == SHAFT
		and _player.position.distance_to(Vector2(426,1408)) < 4 and _player.get_health().current_health == 16,
		"morte na porta das máquinas retorna ao farol sem dano")
	if is_instance_valid(_room):
		var door := _room.get_node("PortaMaquinas") as TowerTrap
		_check(door.phase == TowerTrap.Phase.IDLE, "nova visita sem explosão pendente")


func _wait(ticks: int) -> void:
	for tick in ticks:
		await get_tree().physics_frame


func _check(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
	print("PASSOU: " if ok else "FALHOU: ",description)
