extends Node

## Teste automático dos capangas da Central da Polícia (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_police_enemies.tscn
## Porquinho: anda; o escudo bloqueia de frente e não de costas nem por
## cima; cassetete só depois do aviso; contato leve em guarda; vira na
## parede; 5 de vida.
## Macaquinho: pendurado e parado; com parede no meio não joga; com o herói
## perto avisa (lente acesa) e joga a porca em arco, que cai nos pés dele;
## ao levar dano solta, cai e foge sem atacar; encostar não machuca.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const PIG_SCENE: PackedScene = preload("res://entities/enemies/pig_grunt/pig_grunt.tscn")
const MONKEY_SCENE: PackedScene = preload("res://entities/enemies/monkey_grunt/monkey_grunt.tscn")
const FLOOR_Y: float = 300.0
const ENEMY_X: float = 400.0
const FAR_X: float = 1300.0
## A porca tem de cair a até esta distância (px) dos pés do herói.
const LAND_TOLERANCE: float = 16.0
## Altura (px) da mão do macaquinho acima do chão no teste.
const HANG_HEIGHT: float = 90.0
const BUSTER_SCENE: PackedScene = preload("res://entities/projectiles/buster_shot.tscn")
## Plataforma isolada para o macaquinho (borda dos dois lados).
const PLATFORM: Rect2 = Rect2(2000, 250, 300, 20)
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]
## Parede da direita do cenário (x da face).
const WALL_X: float = 1400.0
const WAIT_LIMIT_FRAMES: int = 300

var _failures: int = 0
var _player: Player
var _bursts: Array[Vector2] = []


func _ready() -> void:
	var layout := GreyboxLayout.new()
	var blocks: Array[Rect2] = BLOCKS.duplicate()
	blocks.append(PLATFORM)
	layout.blocks = blocks
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(FAR_X, FLOOR_Y)
	add_child(_player)
	get_tree().node_added.connect(_on_node_added)
	await _frames(5)
	await _test_pig()
	await _test_pig_wall()
	await _test_pig_attackers()
	await _test_pig_knockback()
	await _test_monkey()
	await _test_monkey_extras()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Porquinho
# ---------------------------------------------------------------------------
func _test_pig() -> void:
	var pig: PigGrunt = PIG_SCENE.instantiate() as PigGrunt
	pig.position = Vector2(ENEMY_X, FLOOR_Y)
	add_child(pig)
	await _frames(30)
	_check(pig.is_on_floor(), "porquinho: em pé no chão")
	_check(not ((pig as Node) is Boss), "porquinho: não é chefe")
	_check(pig.health.max_health == 5, "porquinho: 5 de vida")
	var x0: float = pig.global_position.x
	await _frames(60)
	_check(absf(pig.global_position.x - x0) > 10.0 and pig.get_phase() == PigGrunt.Phase.WALK,
		"porquinho: com o herói longe, anda devagar")

	# Isola a área do corpo durante a patrulha, sem iniciar o ataque.
	pig.set_physics_process(false)
	_player.global_position = pig.global_position
	await _frames(10)
	_check(_player.get_health().current_health == _player.get_health().max_health - 1
		and _player.get_health().last_hit_was_contact, "contato na patrulha tira 1 PV")
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	pig.set_physics_process(true)

	# Escudo: de frente bloqueia; de costas e de cima entram.
	pig.set_physics_process(false)
	var hurtbox: HurtboxComponent = pig.get_node("Hurtbox") as HurtboxComponent
	var front: Vector2 = pig.global_position + Vector2(pig.direction * 30.0, -26.0)
	var back: Vector2 = pig.global_position + Vector2(-pig.direction * 30.0, -26.0)
	var above: Vector2 = pig.global_position + Vector2(pig.direction * 30.0, -60.0)
	var hp: int = pig.health.current_health
	var blocked: Array[bool] = []
	hurtbox.hit_blocked.connect(func(_hb: HitboxComponent) -> void: blocked.append(true))
	_hit(hurtbox, front)
	_check(pig.health.current_health == hp and blocked.size() == 1,
		"porquinho: o escudo bloqueia o golpe de frente (sem dano)")
	_hit(hurtbox, back)
	_check(pig.health.current_health == hp - 1, "porquinho: o golpe pelas costas entra")
	await _frames(5)
	_hit(hurtbox, above)
	_check(pig.health.current_health == hp - 2, "porquinho: o golpe por cima (acima do escudo) entra")
	await _frames(5)
	pig.health.heal(99)
	pig.set_physics_process(true)

	# Herói à frente, perto: aviso, e só depois a cassetada.
	await _place_player(Vector2(pig.global_position.x - 30.0, FLOOR_Y))
	var health_before: int = _player.get_health().current_health
	var waited: int = 0
	while pig.get_phase() != PigGrunt.Phase.WINDUP and waited < WAIT_LIMIT_FRAMES:
		await _frames(1)
		waited += 1
	_check(pig.get_phase() == PigGrunt.Phase.WINDUP, "porquinho: com o herói perto e à frente, avisa")
	_check(pig.is_guarding() and pig.attack_hitbox.active == false, "porquinho: no aviso o escudo está levantado e não bate")
	var warn_frames: int = 0
	var hurt_in_warning: bool = false
	while pig.get_phase() == PigGrunt.Phase.WINDUP:
		await _frames(1)
		warn_frames += 1
		if pig.get_phase() == PigGrunt.Phase.WINDUP and _player.get_health().current_health < health_before:
			hurt_in_warning = true
	_check(not hurt_in_warning, "porquinho: o aviso ainda não machuca")
	var warn_seconds: float = warn_frames / float(Engine.physics_ticks_per_second)
	_check(absf(warn_seconds - pig.windup_time) < 0.06,
		"porquinho: o aviso dura ~%.2f s (%.2f s)" % [pig.windup_time, warn_seconds])
	var hit: bool = false
	for i: int in 30:
		await _frames(1)
		hit = hit or _player.get_health().current_health < health_before
	_check(hit and _player.get_health().current_health == health_before - pig.attack_damage,
		"porquinho: a cassetada machuca o herói (%d de dano)" % pig.attack_damage)
	_check(not pig.is_guarding() or pig.get_phase() == PigGrunt.Phase.WALK,
		"porquinho: depois da cassetada a guarda abre")

	# A recuperação do cassetete é segura.
	pig.set_physics_process(false)
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	health_before = _player.get_health().current_health
	_player.global_position = pig.global_position
	await _frames(20)
	_check(_player.get_health().current_health == health_before, "porquinho: encostar na recuperação não machuca")
	pig.set_physics_process(true)

	# 5 de dano pelas costas derrubam.
	pig.health.take_damage(4, pig.global_position)
	await _frames(6)
	_check(is_instance_valid(pig) and not pig.health.is_dead(), "porquinho: aguenta 4 de dano")
	pig.health.take_damage(1, pig.global_position)
	await _frames(6)
	_check(not is_instance_valid(pig), "porquinho: o 5º de dano o derruba")


func _test_pig_wall() -> void:
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	var wall := GreyboxLayout.new()
	wall.blocks = [Rect2(ENEMY_X - 60.0, 250, 20, 50)] as Array[Rect2]
	add_child(wall)
	var pig: PigGrunt = PIG_SCENE.instantiate() as PigGrunt
	pig.position = Vector2(ENEMY_X, FLOOR_Y)
	add_child(pig)
	await _frames(120)
	_check(pig.direction == 1, "porquinho: vira ao encontrar a parede")
	pig.queue_free()
	wall.queue_free()
	await _frames(2)


# ---------------------------------------------------------------------------
# Macaquinho
# ---------------------------------------------------------------------------
func _test_monkey() -> void:
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	var monkey: MonkeyGrunt = MONKEY_SCENE.instantiate() as MonkeyGrunt
	monkey.position = Vector2(ENEMY_X, FLOOR_Y - HANG_HEIGHT)
	add_child(monkey)
	await _frames(60)
	_check(not ((monkey as Node) is Boss), "macaquinho: não é chefe")
	_check(monkey.get_phase() == MonkeyGrunt.Phase.HANG
		and absf(monkey.global_position.y - (FLOOR_Y - HANG_HEIGHT)) < 0.5,
		"macaquinho: fica pendurado no ponto, sem cair")
	_check(monkey.health.max_health == 3, "macaquinho: 3 de vida")

	# Parede no meio: não joga.
	var wall := GreyboxLayout.new()
	wall.blocks = [Rect2(monkey.global_position.x - 70.0, 100, 20, 200)] as Array[Rect2]
	add_child(wall)
	await _place_player(Vector2(monkey.global_position.x - 150.0, FLOOR_Y))
	var warned: bool = false
	for i: int in 150:
		await _frames(1)
		warned = warned or monkey.is_warning()
	_check(not warned and _find_bolt() == null, "macaquinho: com parede no meio, não joga")
	wall.queue_free()
	await _frames(2)

	# Herói perto e à vista: avisa e joga a porca em arco.
	await _place_player(Vector2(monkey.global_position.x - 150.0, FLOOR_Y))
	_bursts.clear()
	var feet: Vector2 = _player.global_position
	var health_before: int = _player.get_health().current_health
	var waited: int = 0
	while not monkey.is_warning() and waited < WAIT_LIMIT_FRAMES:
		await _frames(1)
		waited += 1
	_check(monkey.is_warning(), "macaquinho: com o herói perto, avisa (lente acesa)")
	_check(monkey.direction == -1, "macaquinho: vira para o herói")
	var warn_frames: int = 0
	while monkey.is_warning() and _find_bolt() == null:
		await _frames(1)
		warn_frames += 1
	var warn_seconds: float = warn_frames / float(Engine.physics_ticks_per_second)
	_check(absf(warn_seconds - monkey.warn_time) < 0.06,
		"macaquinho: o aviso dura ~%.2f s antes de jogar (%.2f s)" % [monkey.warn_time, warn_seconds])
	await _frames(2)
	var bolt: SpitterSeed = _find_bolt()
	_check(bolt != null and bolt.velocity.y < 0.0 and bolt.velocity.x < 0.0,
		"macaquinho: a porca sai para cima, na direção do herói (arco)")
	for i: int in 120:
		await _frames(1)
		if not _bursts.is_empty():
			break
	_check(not _bursts.is_empty() and _bursts[0].distance_to(feet) <= LAND_TOLERANCE,
		"macaquinho: a porca cai a até %.0f px dos pés do herói (%s, pés %s)" % [LAND_TOLERANCE, _bursts, feet])
	await _frames(4)
	_check(_player.get_health().current_health < health_before, "macaquinho: a porca machuca o herói")

	# Encostar nele não machuca.
	_clear_bolts()
	monkey.set_physics_process(false)
	await _place_player(monkey.global_position + Vector2(0.0, 34.0))
	health_before = _player.get_health().current_health
	await _frames(20)
	_check(_player.get_health().current_health == health_before, "macaquinho: encostar nele não machuca")
	monkey.set_physics_process(true)

	# Levou dano: solta, cai e foge sem atacar.
	await _place_player(Vector2(monkey.global_position.x - 150.0, FLOOR_Y))
	monkey.health.take_damage(1, monkey.global_position)
	await _frames(2)
	_check(monkey.get_phase() == MonkeyGrunt.Phase.FALL, "macaquinho: ao levar dano solta e cai")
	await _frames(40)
	_check(monkey.get_phase() == MonkeyGrunt.Phase.FLEE and monkey.is_on_floor(),
		"macaquinho: no chão passa a fugir")
	_clear_bolts()
	var x0: float = monkey.global_position.x
	var threw: bool = false
	for i: int in 420:
		await _frames(1)
		threw = threw or _find_bolt() != null or monkey.is_warning()
	_check(monkey.global_position.x > x0 + 30.0 and not threw,
		"macaquinho: corre para longe do herói e não ataca no chão")
	_check(monkey.global_position.x > WALL_X - 30.0 and absf(monkey.velocity.x) < 1.0,
		"macaquinho: para na parede")


# ---------------------------------------------------------------------------
# Revisão: de onde vem o golpe
# ---------------------------------------------------------------------------
func _freeze_pig() -> PigGrunt:
	var pig: PigGrunt = PIG_SCENE.instantiate() as PigGrunt
	pig.position = Vector2(ENEMY_X, FLOOR_Y)
	pig.start_direction = -1
	add_child(pig)
	await _frames(20)
	pig.set_physics_process(false)
	return pig


func _melee_from(pig: PigGrunt, offset_x: float, facing: int) -> int:
	_player.global_position = Vector2(pig.global_position.x + offset_x, FLOOR_Y)
	_player.velocity = Vector2.ZERO
	_player.set_facing(facing)
	await _frames(3)
	pig.health.heal(99)
	var before: int = pig.health.current_health
	Input.action_press(&"melee")
	await _frames(2)
	Input.action_release(&"melee")
	await _frames(40)
	return before - pig.health.current_health


func _test_pig_attackers() -> void:
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	var pig: PigGrunt = await _freeze_pig()
	# O porquinho olha para a esquerda (-1): a frente dele é a esquerda.
	var from_front: int = await _melee_from(pig, -20.0, 1)
	_check(from_front == 0, "porquinho: golpe real do herói de frente (colado) é bloqueado")
	var from_back: int = await _melee_from(pig, 20.0, -1)
	_check(from_back > 0, "porquinho: golpe real do herói por trás, colado (20 px), entra")
	var from_back_far: int = await _melee_from(pig, 40.0, -1)
	_check(from_back_far > 0, "porquinho: golpe real do herói por trás a 40 px entra")
	# Tiros reais.
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	pig.health.heal(99)
	var before: int = pig.health.current_health
	var shot: Projectile = BUSTER_SCENE.instantiate() as Projectile
	shot.direction = 1
	shot.position = Vector2(pig.global_position.x - 80.0, FLOOR_Y - 26.0)
	add_child(shot)
	await _frames(40)
	_check(pig.health.current_health == before, "porquinho: tiro de frente é bloqueado")
	shot = BUSTER_SCENE.instantiate() as Projectile
	shot.direction = -1
	shot.position = Vector2(pig.global_position.x + 80.0, FLOOR_Y - 26.0)
	add_child(shot)
	await _frames(40)
	_check(pig.health.current_health < before, "porquinho: tiro pelas costas entra")
	pig.queue_free()
	await _frames(2)


func _test_pig_knockback() -> void:
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	var pig: PigGrunt = PIG_SCENE.instantiate() as PigGrunt
	pig.position = Vector2(ENEMY_X, FLOOR_Y)
	add_child(pig)
	await _frames(20)
	var x0: float = pig.global_position.x
	pig.apply_knockback(Vector2(250.0, 0.0))
	await _frames(15)
	_check(pig.global_position.x > x0 + 8.0, "porquinho: o empurrão o move (%.0f px)" % (pig.global_position.x - x0))
	# Cancela o aviso.
	await _place_player(Vector2(pig.global_position.x - 30.0 * pig.direction * -1.0, FLOOR_Y))
	var waited: int = 0
	while pig.get_phase() != PigGrunt.Phase.WINDUP and waited < WAIT_LIMIT_FRAMES:
		await _frames(1)
		waited += 1
	_check(pig.get_phase() == PigGrunt.Phase.WINDUP, "porquinho: (preparo) entrou no aviso")
	pig.apply_knockback(Vector2(250.0, 0.0))
	await _frames(1)
	_check(pig.get_phase() == PigGrunt.Phase.RECOVER and not pig.attack_hitbox.active,
		"porquinho: o empurrão cancela o aviso")
	# O flash de dano não apaga a cor do aviso.
	await _frames(60)
	waited = 0
	await _place_player(Vector2(pig.global_position.x + 30.0 * pig.direction, FLOOR_Y))
	while pig.get_phase() != PigGrunt.Phase.WINDUP and waited < WAIT_LIMIT_FRAMES:
		await _frames(1)
		waited += 1
	pig.health.take_damage(1, pig.global_position + Vector2(-pig.direction * 10.0, -20.0))
	await _frames(12)
	_check(pig.get_phase() != PigGrunt.Phase.WINDUP or pig.modulate.is_equal_approx(PigGrunt.WARN_COLOR),
		"porquinho: depois do flash de dano o aviso mantém a cor (%s)" % pig.modulate)
	pig.queue_free()
	await _frames(2)


func _hang_monkey(at: Vector2) -> MonkeyGrunt:
	var monkey: MonkeyGrunt = MONKEY_SCENE.instantiate() as MonkeyGrunt
	monkey.position = at
	add_child(monkey)
	await _frames(5)
	return monkey


func _test_monkey_extras() -> void:
	# Jogador longe, à esquerda: o macaquinho foge para a direita.
	await _place_player(Vector2(FAR_X - 20.0, FLOOR_Y))
	var top: float = PLATFORM.position.y

	# Empurrão antes e depois do dano: nas duas ordens ele é empurrado.
	for order: int in 2:
		var monkey: MonkeyGrunt = await _hang_monkey(Vector2(PLATFORM.position.x + 100.0, top - 60.0))
		var x0: float = monkey.global_position.x
		if order == 0:
			monkey.apply_knockback(Vector2(220.0, 0.0))
			monkey.health.take_damage(1, monkey.global_position)
		else:
			monkey.health.take_damage(1, monkey.global_position)
			monkey.apply_knockback(Vector2(220.0, 0.0))
		await _frames(6)
		_check(monkey.global_position.x > x0 + 3.0,
			"macaquinho: empurrão %s o dano move o corpo (%.0f px)" % ["antes de" if order == 0 else "depois d", monkey.global_position.x - x0])
		monkey.queue_free()
		await _frames(2)

	# Fuga na plataforma: para na borda, não despenca.
	var runner: MonkeyGrunt = await _hang_monkey(Vector2(PLATFORM.end.x - 60.0, top - 60.0))
	runner.health.take_damage(1, runner.global_position)
	await _frames(240)
	_check(is_instance_valid(runner) and runner.global_position.y <= top + 1.0
		and runner.global_position.x <= PLATFORM.end.x,
		"macaquinho: na fuga não cai da borda da plataforma")
	if is_instance_valid(runner):
		runner.queue_free()
	await _frames(2)

	# Sem chão: cai e some abaixo do limite.
	var faller: MonkeyGrunt = await _hang_monkey(Vector2(5000.0, 100.0))
	faller.kill_depth = 300.0
	faller.health.take_damage(1, faller.global_position)
	await _frames(120)
	_check(not is_instance_valid(faller) or faller.is_queued_for_deletion(),
		"macaquinho: caindo no vazio, some abaixo do limite")



func _hit(hurtbox: HurtboxComponent, point: Vector2) -> void:
	var hitbox := HitboxComponent.new()
	hitbox.damage = 1
	add_child(hitbox)
	hitbox.global_position = point
	hurtbox.receive_hit(hitbox)
	hitbox.queue_free()


func _place_player(position: Vector2) -> void:
	_clear_bolts()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.get_health().heal(99)
	await _frames(int(_player.get_health().invincibility_time * Engine.physics_ticks_per_second) + 2)


func _clear_bolts() -> void:
	for node: Node in get_children():
		if node is SpitterSeed:
			node.queue_free()


func _find_bolt() -> SpitterSeed:
	for node: Node in get_children():
		if node is SpitterSeed and not node.is_queued_for_deletion() and not (node as SpitterSeed).is_burst():
			return node as SpitterSeed
	return null


func _on_node_added(node: Node) -> void:
	if node is SpitterSeed:
		(node as SpitterSeed).burst.connect(func(at: Vector2) -> void: _bursts.append(at))


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
