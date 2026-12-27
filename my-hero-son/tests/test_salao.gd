extends Node

const HALL = preload("res://levels/rooms/room_jungle_02.tscn")
const VAULT = preload("res://levels/rooms/room_jungle_05.tscn")
const JACKPOT = preload("res://entities/enemies/casino/jackpot.tscn")
var room: Room
var hero: Player
var failures := 0
var coins := 0
var waves := 0

func _ready() -> void:
	GameState.save_path = "user://test_salao.json"
	GameState.reset()
	await _balcony()
	await _body_contact()
	await _tray_priority()
	await _barriers()
	await _vault_detours()
	await _blast()
	await _blast_cover()
	await _march()
	await _jump_punch()
	await _shield(HALL, "JackpotGaleria", "SegurancaGaleria", Vector2i(2280,560))
	await _lure(HALL, "JackpotFinal", "SegurancaVIP", Vector2i(7736,160))
	await _shield(VAULT, "JackpotCofre", "SegurancaCofre", Vector2i(440,272))
	await _lure(VAULT, "JackpotCofre", "SegurancaCofre", Vector2i(216,272))
	await _gate()
	await _die_pattern()
	await _teaching()
	await _checkpoint()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	TestExit.finish(get_tree(), failures)

func _open(scene: PackedScene = HALL) -> void:
	room = scene.instantiate()
	add_child(room)
	hero = room.player
	coins = 0
	waves = 0
	room.child_entered_tree.connect(func(child: Node):
		if child is CasinoBolt:
			if child.wave:
				waves += 1
			else:
				coins += 1
	)
	await _frames(3)

func _move(x: int, y: int) -> void:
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

func _body_contact() -> void:
	await _open(VAULT)
	# Congela só a IA. As áreas de dano e a física do jogador continuam ativas.
	for unit in room.get_children():
		if unit is CasinoUnit or unit is CasinoWaiter or unit is JungleSpitter:
			unit.set_physics_process(false)
	var hp := hero.get_health()
	var damage := {"GarcomTesouro": 1, "CrupieOuro": 1, "DroneBarras": 1,
		"FlorSubsolo": 1, "DadoCofre": 2, "SegurancaCofre": 2}
	for unit_name: String in damage:
		var enemy := room.get_node(NodePath(unit_name)) as Node2D
		var guard := unit_name == "SegurancaCofre"
		var airborne := unit_name == "DroneBarras"
		var before := hp.current_health
		enemy.position = Vector2(300, 180 if airborne else 272)
		_move(272 if guard else 289, 200 if airborne else 272)
		await _frames(6)
		_check(before - hp.current_health == damage[unit_name] and hp.last_hit_was_contact
			and hero.velocity.x < 0.0 and hero.is_on_floor() != airborne
			and hero.velocity.y >= 0.0, "%s: contato com recuo curto" % unit_name)
		await _frames(8)
		_check(hero.get_state_name() != PlayerState.HURT and before - hp.current_health == damage[unit_name],
			"%s: volta ao controle sem segundo dano" % unit_name)
		_move(100, 272)
		enemy.queue_free()
		await _frames(52)
	await _close()


func _tray_priority() -> void:
	await _open(VAULT)
	var waiter := room.get_node("GarcomTesouro") as CasinoWaiter
	waiter.set_physics_process(false)
	waiter.position = Vector2(300, 272)
	waiter.tray.position = Vector2(0, -24)
	waiter.tray.active = true
	_move(292, 272)
	await _frames(5)
	var hp := hero.get_health()
	_check(hp.current_health == 15 and not hp.last_hit_was_contact,
		"bandeja e corpo juntos aplicam só o golpe da bandeja")
	await _close()


func _barriers() -> void:
	await _open(VAULT)
	var box := room.get_node("JackpotCofre")
	var guard := room.get_node("SegurancaCofre")
	box.set_physics_process(false)
	guard.set_physics_process(false)
	_move(380,272)
	Input.action_press(&"move_right")
	await _frames(34)
	Input.action_release(&"move_right")
	_check(hero.position.x < 435 and hero.is_on_wall() and hero.get_health().current_health == 16,
		"gabinete inteiro barra a corrida sem dano")
	Input.action_press(&"jump")
	await _frames(16)
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	await _frames(20)
	Input.action_release(&"dash")
	Input.action_release(&"jump")
	await _frames(10)
	Input.action_release(&"move_right")
	_check(hero.position.x > 500 and hero.get_health().current_health == 16,
		"salto e dash passam sobre o gabinete (x %.1f)" % hero.position.x)
	_move(556,272)
	Input.action_press(&"move_right")
	await _frames(42)
	_check(hero.position.x < 610 and hero.get_health().current_health == 14,
		"guarda firme barra a corrida mesmo durante a invencibilidade")
	guard.blast(false)
	await _frames(50)
	Input.action_release(&"move_right")
	_check(hero.position.x > 665 and hero.get_health().current_health == 14,
		"777 libera o caminho e o corpo do Segurança atordoado")
	await _close()


func _vault_detours() -> void:
	await _open(VAULT)
	hero.get_health().set_current(6)
	for key: String in ["CuraBarras", "CuraPortao"]:
		var drop := room.get_node(NodePath(key)) as HealthDrop
		var before := hero.get_health().current_health
		_move(int(drop.position.x), 272)
		await _frames(14)
		_check(is_instance_valid(drop) and drop.is_landed() and hero.get_health().current_health == before,
			"%s: passar por baixo não cura" % key)
		if key == "CuraPortao":
			_move(4836, 208)
			await _frames(3)
			Input.action_press(&"move_right")
		Input.action_press(&"jump")
		await _frames(12)
		if key == "CuraPortao":
			Input.action_press(&"dash")
		await _frames(21)
		Input.action_release(&"dash")
		Input.action_release(&"jump")
		await _frames(15)
		Input.action_release(&"move_right")
		await _frames(12)
		_check(not is_instance_valid(drop) and hero.get_health().current_health == before + 2,
			"%s: desvio da Base cura dois pontos (posição %s)" % [key, hero.position])
	await _close()


func _teaching() -> void:
	await _open()
	var box := room.get_node("JackpotEscola")
	await _frames(90)
	_check(box.rolls == 0, "entrada segura")
	var distant := room.get_node("JackpotGaleria")
	distant.blast(false)
	_check(distant.rolls == 0 and not distant.chained, "777 fora da câmera não arma o próximo gabinete")
	hero.get_health().invulnerable = true
	_move(350,688)
	await _frames(85)
	_check(coins == 3 and box.result == 253, "primeiro giro dispara três moedas")
	await _frames(100)
	_check(box.state == box.Roll.ARMED and box.result == 777, "segundo giro trava em 777")
	_check(get_tree().has_group(&"casino_countdown"), "aviso grave só durante a contagem")
	var when: float = box.elapsed
	get_tree().paused = true
	for i in 8:
		await get_tree().process_frame
	get_tree().paused = false
	_check(box.elapsed == when, "pausa congela a contagem")
	_check(not box.health.take_damage(6, hero.position), "ataque não antecipa o estouro")
	hero.get_health().invulnerable = false
	_move(385,688)
	await _frames(70)
	_check(box.state == box.Roll.SCRAP and hero.get_health().current_health == 16, "recuo para fora do raio protege")
	_check(not box.hurt.monitorable and coins == 3, "sucata inerte sem tiro extra")
	_check(not get_tree().has_group(&"casino_countdown"), "fim da contagem devolve a ambiência")
	_check(box.get_node("Barrier").collision_layer == 0, "a sucata libera a pista")
	await _close()

func _blast() -> void:
	await _open()
	var box := room.get_node("JackpotGaleria")
	var guard := room.get_node("SegurancaGaleria")
	_move(2270,560)
	guard.position.x = 2368
	guard.set_physics_process(false)
	box.sequence = PackedInt32Array([777])
	await _frames(110)
	var neighbor := JACKPOT.instantiate()
	neighbor.position = Vector2(2385,560)
	room.add_child(neighbor)
	await _frames(26)
	_check(hero.get_health().current_health == 13, "explosão tira exatamente três pontos")
	_check(guard.state == guard.GuardState.STUN, "777 quebra a guarda")
	_check(neighbor.chained and neighbor.state == neighbor.Roll.SPIN, "gabinete vizinho inicia giro próprio")
	await _frames(59)
	_check(neighbor.state == neighbor.Roll.ARMED and neighbor.elapsed < 0.3, "propagação mantém contagem completa")
	_move(4328,432)
	await _frames(90)
	_check(hero.get_health().current_health == 13 and neighbor.state == neighbor.Roll.SCRAP, "farol protegido e sem ciclo entre gabinetes")
	await _close()

func _blast_cover() -> void:
	await _open()
	var box := room.get_node("JackpotEscola")
	_move(423, 688)
	var wall := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 80)
	collision.shape = shape
	wall.add_child(collision)
	wall.position = Vector2(445, 648)
	room.add_child(wall)
	box.sequence = PackedInt32Array([777])
	await _frames(135)
	_check(box.state == box.Roll.SCRAP and hero.get_health().current_health == 16,
			"JR-05 coluna sólida protege mesmo dentro do raio de 88 px")
	await _close()
	await _open()
	_move(423, 688)
	box = room.get_node("JackpotEscola")
	box.sequence = PackedInt32Array([777])
	await _frames(68)
	_check(box.state == box.Roll.ARMED, "JR-08 sai da sala durante a contagem")
	await _close()
	await _open()
	_move(4328, 432)
	await _frames(90)
	_check(not get_tree().has_group(&"casino_countdown") and hero.get_health().current_health == 16,
			"JR-08 voltar ao farol não herda a contagem da visita anterior")
	await _close()


func _march() -> void:
	await _open()
	var guard := room.get_node("SegurancaCais")
	var start: Vector2 = guard.position
	_move(4560,432)
	await _frames(16)
	var first_pose: int = guard.pose
	await _frames(30)
	_check(guard.state == guard.GuardState.WALK and guard.pose < 24 and first_pose >= 12 and guard.pose < 12
		and is_equal_approx(guard.position.y, start.y) and is_equal_approx(guard.position.x + 50.6, start.x),
		"alterna os apoios e se aproxima a pé antes de carregar")
	await _frames(60)
	var target: float = guard.destination
	_check(guard.state == guard.GuardState.BRACE and guard.pose >= 30 and guard.blocks(hero.position)
		and target == guard.bounds.x and hero.get_health().current_health == 16,
		"carrega protegido, sem dano, e trava o destino no limite do piso")
	_move(4690,432)
	await _frames(38)
	_check(guard.state == guard.GuardState.SPIN and guard.destination == target and not guard.blocks(hero.position)
		and guard.facing == -1, "o giro expõe a guarda e não persegue Miguel")
	await _frames(18)
	_check(guard.position.x == target and hero.get_health().current_health == 16, "pode escapar pelas costas")
	await _close()

func _jump_punch() -> void:
	await _open()
	_move(2690,560)
	var guard := room.get_node("SegurancaGaleria")
	await _frames(72)
	_check(guard.state == guard.GuardState.BRACE and guard.facing == 1, "carrega também virado à direita")
	Input.action_press(&"jump")
	await _frames(25)
	_check(guard.state == guard.GuardState.SPIN and guard.pose >= 44 and guard.pose <= 52 and not guard.struck,
		"salto da Forma Base passa por cima da manopla")
	Input.action_release(&"jump")
	await _frames(28)
	_check(guard.state == guard.GuardState.STUN and hero.get_health().current_health == 16,
		"pouso ileso na janela de contra-ataque")
	await _close()


func _shield(scene: PackedScene, machine: NodePath, security: NodePath, at: Vector2i) -> void:
	await _open(scene)
	var box := room.get_node(machine)
	box.health.take_damage(6, hero.position)
	_move(at.x,at.y)
	await _frames(4)
	var guard := room.get_node(security)
	var attack := HitboxComponent.new()
	attack.active = false
	room.add_child(attack)
	attack.position = guard.position - Vector2(32, 24)
	guard.hurt.receive_hit(attack)
	_check(guard.health.current_health == 12, "escudo bloqueia pela frente")
	attack.position.x += 64
	guard.hurt.receive_hit(attack)
	_check(guard.health.current_health == 11, "costas vulneráveis")
	await _frames(88)
	_check(guard.state == guard.GuardState.STUN and hero.get_health().current_health == 13,
		"%s: soco giratório sem Jackpot e recuperação (estado %d, vida %d, x %.1f)" % [
		security, guard.state, hero.get_health().current_health, hero.position.x])
	attack.position = guard.position - Vector2(32,24)
	guard.hurt.receive_hit(attack)
	_check(guard.health.current_health == 10, "abertura depois do giro")
	_check(not is_instance_valid(box) and coins == 0, "destruição antecipada cancela o giro")
	await _close()

func _die_pattern() -> void:
	await _open()
	var die := room.get_node("DadoMecanico")
	_move(6400,304)
	await _frames(24)
	var goal: Vector2 = die.landing
	_move(6590,304)
	await _frames(80)
	_check(die.position == goal and hero.get_health().current_health == 16, "sombra trava o pouso e permite sair")
	_check(waves == 2, "face 1 lança um pulso para cada lado")
	hero.get_health().invulnerable = true
	await _frames(205)
	_check(waves == 6, "face 2 lança dois pulsos para cada lado")
	await _close()

func _balcony() -> void:
	await _open()
	hero.get_health().set_current(7)
	_move(5880,240)
	await _frames(28)
	var drop := room.get_node("CuraJardim")
	_check(drop.opening == 1.0, "camarote se abre na varanda")
	_move(5920,240)
	await _frames(8)
	_check(not is_instance_valid(drop) and hero.get_health().current_health == 11, "cura opcional de quatro pontos")
	await _close()
# Entrada da VIP e defesa do Cofre, usando apenas a Forma base.
func _lure(scene: PackedScene, machine: NodePath, security: NodePath, at: Vector2i) -> void:
	await _open(scene)
	_move(at.x,at.y)
	await _frames(5)
	var guard := room.get_node(security)
	var box := room.get_node(machine)
	Input.action_press(&"move_right")
	await _frames(14)
	Input.action_press(&"dash")
	await _frames(4)
	Input.action_press(&"jump")
	await _frames(22)
	Input.action_release(&"jump")
	Input.action_release(&"dash")
	await _frames(11)
	Input.action_release(&"move_right")
	await _frames(17)
	Input.action_press(&"move_left")
	await _frames(49)
	Input.action_release(&"move_left")
	_check(guard.state == guard.GuardState.SPIN and box.state == box.Roll.ARMED, "atrai o Segurança para o 777")
	await _frames(18)
	_check(guard.state == guard.GuardState.STUN and absf(guard.position.x - box.position.x) < 88
		and hero.get_health().current_health == 16, "recuo a tempo e giro interrompido na explosão")
	await _close()

func _gate() -> void:
	await _open(VAULT)
	var water := room.get_node("SanctuaryWater") as SanctuaryWater
	_move(4560,272)
	var drone := room.get_node("DroneCofre")
	for i in 300:
		if drone.phase == drone.Phase.LOCK:
			break
		await _frames(1)
	_check(drone.phase == drone.Phase.LOCK, "última patrulha trava a mira no corredor")
	_check(not water.playing, "a água não cobre a mira do Drone")
	_move(5215,272)
	await _frames(36)
	var approach := water.volume_linear
	_check(water.playing and water.bus == Audio.SFX_BUS and approach > 0.0
		and (water.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"cascatas entram gradualmente no canal de efeitos e repetem")
	_move(5544,272)
	await _frames(180)
	_check(drone.phase == drone.Phase.SEARCH and hero.get_health().current_health == 16
		and room.get_respawn_arrival().entry_id == &"gate", "farol do Cofre fora da patrulha")
	_check(water.volume_linear > approach, "água mais próxima no farol")
	_move(5698,272)
	await _frames(32)
	_check(water.volume_linear < approach, "água recua ao entrar pela porta")
	_move(4950,272)
	await _frames(36)
	_check(not water.playing, "voltar ao Cofre interrompe a água")
	await _close()

func _checkpoint() -> void:
	await _open()
	_move(4328,432)
	await _frames(10)
	GameState.pending_arrival = room.get_respawn_arrival()
	await _close()
	await _open()
	await _frames(125)
	_check(hero.position.distance_to(Vector2(4328,432)) < 1.0 and hero.get_health().current_health == 16,
		"retorno ao farol com vida cheia")
	_check(room.get_node("JackpotGaleria").rolls == 0 and room.get_node("JackpotFosso").rolls == 0
		and coins == 0, "o farol não inicia giros fora da câmera")
	await _close()
