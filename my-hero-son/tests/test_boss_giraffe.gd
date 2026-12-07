extends Node

## Teste automático da luta contra a Girafa (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_boss_giraffe.tscn
## Confere: apresentação, mira com laser (segue o herói, trava e atira),
## desviar depois da trava, o laser para no chão, pisão, trote para longe
## (e salto por cima quando encurralada), poleiro (sobe, atira lá de cima,
## só se acerta dos degraus, desce), rajada furiosa e vitória.

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_giraffe.tscn")
const INTRO_TIMEOUT_FRAMES: int = 300
const FLOOR_Y: float = 248.0
## Degrau mais alto do meio da arena (de onde o herói alcança o poleiro).
const HIGH_STEP: Vector2 = Vector2(384, 140)
## Tempo (quadros) para a invencibilidade do herói passar.
const RECOVER_FRAMES: int = 75

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _boss: BossGiraffe
var _laser: Line2D


func _ready() -> void:
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_boss = _arena.boss as BossGiraffe
	_laser = _boss.get_node("LaserSight") as Line2D
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. A apresentação termina e a luta começa.
	var frames: int = 0
	var contact_in_intro: bool = false
	while _state() == &"Intro" and frames < INTRO_TIMEOUT_FRAMES:
		contact_in_intro = contact_in_intro or _boss.contact_hitbox.active
		await _frames(1)
		frames += 1
	_check(frames < INTRO_TIMEOUT_FRAMES, "a Girafa sai da apresentação")
	_check(not contact_in_intro, "na apresentação, encostar na Girafa não machuca")
	_check(not _boss.health.invulnerable, "a Girafa pode levar dano depois da apresentação")
	# Daqui em diante ela só ataca quando o teste mandar.
	_boss.idle_time = 999.0
	_boss.enraged_idle_time = 999.0
	_boss.contact_hitbox.active = false
	await _reset_boss(Vector2(380, FLOOR_Y))

	# 2. Mira: o laser aparece e segue o herói.
	_place_player(Vector2(200, FLOOR_Y))
	_boss.get_node("StateMachine").transition_to(&"Snipe")
	await _frames(5)
	_check(_laser.visible, "mirando, o laser aparece")
	_check(_pose() == BossGiraffe.POSE_AIM, "mirando, ela apoia o rifle no ombro (pose aim)")
	_check(_laser.width == BossGiraffe.LASER_AIM_WIDTH, "mirando, o laser é fino")
	var first_end: Vector2 = _laser.to_global(_laser.points[1])
	_place_player(Vector2(120, FLOOR_Y))
	await _frames(3)
	var second_end: Vector2 = _laser.to_global(_laser.points[1])
	_check(first_end.distance_to(second_end) > 10.0, "o laser segue o herói")

	# 3. Ficar parado na linha: o tiro acerta (3 de dano).
	var before: int = _player.get_health().current_health
	await _wait_shot()
	await _frames(30)
	_check(before - _player.get_health().current_health == 3, "parado na mira, o tiro tira 3 de vida")
	await _frames(RECOVER_FRAMES)

	# 4. Sair da linha depois da trava: o tiro passa.
	await _reset_boss(Vector2(380, FLOOR_Y))
	_place_player(Vector2(120, FLOOR_Y))
	_boss.get_node("StateMachine").transition_to(&"Snipe")
	await _frames(int(_boss.aim_time * 60.0) + 3)
	_check(_laser.width == BossGiraffe.LASER_LOCK_WIDTH, "travada, o laser fica grosso")
	_check(_count_glints() > 0, "travada, brilha a boca do rifle")
	_place_player(Vector2(250, FLOOR_Y))
	before = _player.get_health().current_health
	await _frames(int(_boss.lock_time * 60.0) + 40)
	_check(_player.get_health().current_health == before, "quem sai da linha depois da trava não é atingido")
	await _frames(20)

	# 5. O laser para no cenário (chão), não atravessa.
	await _reset_boss(Vector2(380, FLOOR_Y))
	_place_player(Vector2(112, FLOOR_Y))
	_boss.get_node("StateMachine").transition_to(&"Snipe")
	await _frames(5)
	var laser_end: Vector2 = _laser.to_global(_laser.points[1])
	_check(laser_end.y <= FLOOR_Y + 1.0, "o laser para no chão (%s)" % laser_end)
	await _wait_idle()

	# 6. Pisão: pega o herói embaixo da barriga.
	await _reset_boss(Vector2(300, FLOOR_Y))
	_place_player(Vector2(306, FLOOR_Y))
	await _frames(RECOVER_FRAMES)
	before = _player.get_health().current_health
	_boss.get_node("StateMachine").transition_to(&"Stomp")
	_check(_count_glints() > 0, "pisão: brilho de aviso na pata erguida")
	await _frames(int(_boss.stomp_telegraph_time * 60.0) + 6)
	_check(_player.get_health().current_health < before, "o pisão pega quem está embaixo da barriga")

	# 7. Depois do pisão, trota para longe do herói.
	await _reset_boss(Vector2(240, FLOOR_Y))
	_place_player(Vector2(180, FLOOR_Y))
	var x_start: float = _boss.global_position.x
	_boss.get_node("StateMachine").transition_to(&"Trot")
	await _frames(20)
	_check(_boss.global_position.x > x_start + 20.0, "trota para longe do herói")
	await _wait_idle()

	# 8. Encurralada na parede: salta por cima do herói sem encostar nele.
	await _reset_boss(Vector2(708, FLOOR_Y))
	_place_player(Vector2(608, FLOOR_Y))
	await _frames(RECOVER_FRAMES)
	x_start = _boss.global_position.x
	before = _player.get_health().current_health
	_boss.contact_hitbox.active = true
	_boss.get_node("StateMachine").transition_to(&"Trot")
	await _frames(10)
	_check(not _boss.is_on_floor(), "encurralada, salta")
	_check(_pose() == BossGiraffe.POSE_LEAP, "no salto, encolhe as patas (pose leap)")
	await _wait_idle()
	_boss.contact_hitbox.active = false
	_check(_boss.global_position.x < _player.global_position.x - 20.0, "o salto passa para o outro lado do herói (x %.0f)" % _boss.global_position.x)
	_check(_player.get_health().current_health == before, "o salto passa por cima sem encostar no herói parado")

	# 8b. Poleiro: sobe no poleiro mais longe do herói e atira lá de cima.
	await _reset_boss(Vector2(420, FLOOR_Y))
	_place_player(Vector2(600, FLOOR_Y))
	await _frames(RECOVER_FRAMES)
	_boss.get_node("StateMachine").transition_to(&"Perch")
	var reached: bool = false
	for i: int in 240:
		await _frames(1)
		if _state() == &"Snipe":
			reached = true
			break
	_check(reached and _boss.is_on_perch(), "sobe no poleiro (%s, %s)" % [_state(), _boss.global_position])
	_check(_boss.global_position.x < 384.0, "escolhe o poleiro longe do herói")
	# do chão o tiro do herói passa por baixo dela
	_place_player(Vector2(300, FLOOR_Y))
	_player.set_facing(-1)
	before = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(50)
	_check(_boss.health.current_health == before, "no poleiro, o tiro do chão não a alcança")
	# do degrau alto, acerta
	_place_player(HIGH_STEP)
	_player.set_facing(-1)
	await _frames(3)
	_check(_player.is_on_floor(), "o herói fica em pé no degrau alto")
	before = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(50)
	_check(_boss.health.current_health < before, "do degrau alto, o tiro acerta a Girafa no poleiro")
	# depois dos tiros, desce para o chão
	var back: bool = false
	for i: int in 600:
		await _frames(1)
		if _state() == &"Idle" and _boss.is_on_floor() and absf(_boss.global_position.y - FLOOR_Y) < 2.0:
			back = true
			break
	_check(back, "depois dos tiros desce do poleiro")
	await _frames(RECOVER_FRAMES)

	# 9. Furiosa: rajada de vários tiros.
	await _reset_boss(Vector2(500, FLOOR_Y))
	_place_player(Vector2(180, FLOOR_Y))
	_boss.health.current_health = int(_boss.health.max_health * _boss.enrage_health_ratio)
	_check(_boss.is_enraged(), "com metade da vida fica furiosa")
	var shots: Array[Node] = []
	var count_shot := func(node: Node) -> void:
		if node is Projectile:
			shots.append(node)
	_arena.child_entered_tree.connect(count_shot)
	_boss.get_node("StateMachine").transition_to(&"Snipe")
	await _frames(5)
	await _wait_idle()
	_arena.child_entered_tree.disconnect(count_shot)
	_check(shots.size() == _boss.enraged_shots, "furiosa dá %d tiros seguidos (%d)" % [_boss.enraged_shots, shots.size()])
	await _frames(RECOVER_FRAMES)

	# 10. Tiro do herói acerta a Girafa (até nas patas).
	await _reset_boss(Vector2(380, FLOOR_Y))
	_place_player(Vector2(250, FLOOR_Y))
	before = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(40)
	_check(_boss.health.current_health == before - 1, "tiro normal acerta a Girafa")

	# 11. Derrota: explosões, some, fica marcada e a vitória aparece.
	await _check_defeat(func() -> void: _boss.fire_shot(Vector2.LEFT))
	_check(GameState.is_boss_defeated(&"giraffe"), "Girafa marcada como derrotada")
	_check(not is_instance_valid(_boss), "a Girafa some depois da morte")
	_check(_arena.exit_hint.visible, "a mensagem de vitória aparece")


## Quantos brilhos de aviso (BossGlint) estão na cena agora.
func _count_glints() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is BossGlint).size()


## Quantas explosões estão na cena agora.
func _count_explosions() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is Explosion).size()


## Pose atual do sprite do chefe.
func _pose() -> StringName:
	return (_boss.get_node("Visual/Sprite") as AnimatedSprite2D).animation


## Derrota: explosões em sequência, o chefe ainda pisca um tempo, os tiros
## dele somem e ele some no fim. Devolve quando terminou (ou desistiu).
func _check_defeat(projectile_maker: Callable) -> void:
	projectile_maker.call()
	await _frames(1)
	var boss_projectiles: int = get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).size()
	_check(boss_projectiles > 0, "antes da derrota há tiro do chefe na tela")
	_boss.health.take_damage(999, _player.global_position)
	await _frames(2)
	_check(get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).is_empty(), "na derrota, os tiros do chefe somem")
	_check(not _boss.contact_hitbox.active, "na derrota, encostar no chefe não machuca")
	var max_explosions: int = 0
	for i: int in 40:
		await _frames(1)
		max_explosions = maxi(max_explosions, _count_explosions())
	_check(max_explosions >= 2, "na derrota saem explosões em sequência (%d juntas)" % max_explosions)
	_check(is_instance_valid(_boss), "o chefe ainda está na tela durante a explosão")
	for i: int in 300:
		if not is_instance_valid(_boss):
			break
		await _frames(1)


func _state() -> StringName:
	return _boss.get_node("StateMachine").current_state.name


func _reset_boss(position: Vector2) -> void:
	_boss.get_node("StateMachine").transition_to(&"Idle")
	_boss.global_position = position
	_boss.velocity = Vector2.ZERO
	await _frames(2)


func _wait_shot() -> void:
	var count: int = _count_shots()
	for i: int in 200:
		await _frames(1)
		if _count_shots() > count:
			return


func _wait_idle() -> void:
	for i: int in 300:
		if _state() == &"Idle":
			return
		await _frames(1)


func _count_shots() -> int:
	var count: int = 0
	for node: Node in _arena.get_children():
		if node is Projectile and node.name.begins_with("GiraffeShot"):
			count += 1
	return count


## Põe o herói no lugar com a vida cheia (os testes somam muito dano).
func _place_player(position: Vector2) -> void:
	_player.get_health().current_health = _player.get_health().max_health
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)

