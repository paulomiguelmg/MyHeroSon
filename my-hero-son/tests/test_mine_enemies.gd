extends Node

## Teste automático dos inimigos da Mina (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_mine_enemies.tscn
## Mineiro robô: anda com o herói longe; com parede no meio não arremessa;
## com o herói perto ele para, vira, avisa (braço erguido e farol) e só
## então arremessa a pedra em arco, que cai perto do herói e machuca;
## vira na borda da plataforma; 3 tiros o derrubam.
## Escavadeira monstro: anda devagar; com o herói perto e à frente, abre a
## boca e avisa antes de dar o tranco; a mordida machuca (3) e anda para a
## frente; contato pesado tira 2 PV; não é chefe; 9 de dano não a
## derrubam, 10 sim.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const MINER_SCENE: PackedScene = preload("res://entities/enemies/mine_miner/mine_miner.tscn")
const DIGGER_SCENE: PackedScene = preload("res://entities/enemies/mine_digger/mine_digger.tscn")
const BUSTER_SCENE: PackedScene = preload("res://entities/projectiles/buster_shot.tscn")
const FLOOR_Y: float = 300.0
const ENEMY_X: float = 400.0
const FAR_X: float = 1300.0
const NEAR_X: float = 250.0
## A pedra tem de cair a até esta distância (px) dos pés do herói.
const LAND_TOLERANCE: float = 40.0
## Plataforma curta para ver o mineiro virar na borda.
const LEDGE_RECT: Rect2 = Rect2(900, 200, 96, 16)
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
	LEDGE_RECT,
]
const WAIT_LIMIT_FRAMES: int = 300
const BITE_DAMAGE: int = 3
const DIGGER_HEALTH: int = 10

var _failures: int = 0
var _player: Player
var _bursts: Array[Vector2] = []


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(FAR_X, FLOOR_Y)
	add_child(_player)
	get_tree().node_added.connect(_on_node_added)
	await _frames(5)
	await _test_miner()
	await _test_miner_ledge()
	await _test_digger()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Mineiro
# ---------------------------------------------------------------------------
func _test_miner() -> void:
	var miner: MineMiner = MINER_SCENE.instantiate() as MineMiner
	miner.position = Vector2(ENEMY_X, FLOOR_Y)
	add_child(miner)
	await _frames(30)
	_check(miner.is_on_floor(), "mineiro: em pé no chão")
	var x0: float = miner.global_position.x
	await _frames(60)
	_check(absf(miner.global_position.x - x0) > 10.0 and _find_ore() == null,
		"mineiro: com o herói longe, anda e não arremessa")

	# Parede no meio: não arremessa.
	var wall := GreyboxLayout.new()
	wall.blocks = [Rect2(miner.global_position.x - 70.0, 150, 20, 150)] as Array[Rect2]
	add_child(wall)
	await _place_player(Vector2(miner.global_position.x - 150.0, FLOOR_Y))
	var warned: bool = false
	for i: int in 150:
		await _frames(1)
		warned = warned or miner.is_warning()
	_check(not warned and _find_ore() == null, "mineiro: com parede no meio, não arremessa")
	wall.queue_free()
	await _frames(2)

	# Herói perto e à vista: para, vira, avisa e só então arremessa.
	await _place_player(Vector2(miner.global_position.x - 150.0, FLOOR_Y))
	_bursts.clear()
	var target_x: float = _player.global_position.x
	var health_before: int = _player.get_health().current_health
	var waited: int = 0
	while not miner.is_warning() and waited < WAIT_LIMIT_FRAMES:
		await _frames(1)
		waited += 1
	_check(miner.is_warning(), "mineiro: com o herói perto, ergue o braço (aviso)")
	_check(miner.direction == -1, "mineiro: vira para o herói")
	_check((miner.get_node("Visual/Glow") as Sprite2D).visible, "mineiro: o farol do capacete pisca no aviso")
	var stand_x: float = miner.global_position.x
	var warn_frames: int = 0
	while miner.is_warning() and _find_ore() == null:
		await _frames(1)
		warn_frames += 1
	var warn_seconds: float = warn_frames / float(Engine.physics_ticks_per_second)
	_check(absf(warn_seconds - miner.warn_time) < 0.06,
		"mineiro: o aviso dura ~%.2f s antes do arremesso (%.2f s)" % [miner.warn_time, warn_seconds])
	_check(absf(miner.global_position.x - stand_x) < 1.0, "mineiro: fica parado no aviso")
	await _frames(2)
	var ore: SpitterSeed = _find_ore()
	_check(ore != null and ore.velocity.y < 0.0 and ore.velocity.x < 0.0,
		"mineiro: a pedra sai para cima, na direção do herói (arco)")
	for i: int in 120:
		await _frames(1)
		if not _bursts.is_empty():
			break
	_check(not _bursts.is_empty() and absf(_bursts[0].x - target_x) < LAND_TOLERANCE,
		"mineiro: a pedra cai perto do herói (%s, herói em x %.0f)" % [_bursts, target_x])
	await _frames(4)
	_check(_player.get_health().current_health < health_before, "mineiro: a pedra machuca o herói")

	# 3 tiros derrubam.
	_player.get_health().invulnerable = true
	for i: int in 3:
		_check(is_instance_valid(miner), "mineiro: de pé antes do tiro %d" % (i + 1))
		if not is_instance_valid(miner):
			break
		_shoot_at(miner.global_position + Vector2(-40.0, -27.0))
		await _frames(8)
	await _frames(3)
	_check(not is_instance_valid(miner), "mineiro: 3 tiros (3 de dano) o derrubam")
	_player.get_health().invulnerable = false
	_clear_ores()


func _test_miner_ledge() -> void:
	await _place_player(Vector2(FAR_X - 200.0, FLOOR_Y))
	var miner: MineMiner = MINER_SCENE.instantiate() as MineMiner
	miner.position = Vector2(LEDGE_RECT.get_center().x, LEDGE_RECT.position.y)
	miner.sight_range = 0.0
	add_child(miner)
	var lowest: float = 0.0
	for i: int in 240:
		await _frames(1)
		lowest = maxf(lowest, miner.global_position.y)
	_check(lowest <= LEDGE_RECT.position.y + 1.0, "mineiro: vira na borda e não cai da plataforma")
	miner.queue_free()
	await _frames(2)


# ---------------------------------------------------------------------------
# Escavadeira
# ---------------------------------------------------------------------------
func _test_digger() -> void:
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	var digger: MineDigger = DIGGER_SCENE.instantiate() as MineDigger
	digger.position = Vector2(ENEMY_X, FLOOR_Y)
	add_child(digger)
	await _frames(30)
	_check(digger.is_on_floor(), "escavadeira: em pé no chão")
	_check(not ((digger as Node) is Boss), "escavadeira: não é chefe (sem barra na HUD)")
	var x0: float = digger.global_position.x
	await _frames(60)
	_check(absf(digger.global_position.x - x0) > 5.0 and not digger.is_warning(),
		"escavadeira: com o herói longe, anda devagar")

	# Isola a área do corpo durante a patrulha, sem iniciar o ataque.
	digger.set_physics_process(false)
	_player.global_position = digger.global_position
	await _frames(10)
	_check(_player.get_health().current_health == _player.get_health().max_health - 2
		and _player.get_health().last_hit_was_contact, "contato na patrulha tira 2 PV")
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	digger.set_physics_process(true)

	# Herói perto e à frente: abre a boca e avisa antes do tranco.
	await _place_player(Vector2(digger.global_position.x - 100.0, FLOOR_Y))
	var health_before: int = _player.get_health().current_health
	var waited: int = 0
	while not digger.is_warning() and waited < WAIT_LIMIT_FRAMES:
		await _frames(1)
		waited += 1
	_check(digger.is_warning(), "escavadeira: com o herói perto, prepara a mordida (aviso)")
	_check(digger.direction == -1, "escavadeira: vira para o herói")
	_check((digger.get_node("Visual/Sprite") as Sprite2D).frame == MineDigger.FRAME_OPEN
		and (digger.get_node("Visual/Glow") as Sprite2D).visible,
		"escavadeira: o aviso abre a boca e acende o olho")
	_check(_player.get_health().current_health == health_before, "escavadeira: o aviso ainda não machuca")
	var warn_frames: int = 0
	while digger.is_warning():
		await _frames(1)
		warn_frames += 1
	var warn_seconds: float = warn_frames / float(Engine.physics_ticks_per_second)
	_check(absf(warn_seconds - digger.warn_time) < 0.06,
		"escavadeira: o aviso dura ~%.2f s (%.2f s)" % [digger.warn_time, warn_seconds])
	var lunge_from: float = digger.global_position.x
	var bitten: bool = false
	for i: int in 40:
		await _frames(1)
		bitten = bitten or _player.get_health().current_health <= health_before - BITE_DAMAGE
	_check(lunge_from - digger.global_position.x > 30.0,
		"escavadeira: a mordida dá um tranco para a frente (%.0f px)" % (lunge_from - digger.global_position.x))
	_check(bitten, "escavadeira: a mordida machuca o herói (%d de dano)" % BITE_DAMAGE)

	# Encostar na escavadeira parada (fora da mordida) não machuca.
	digger.set_physics_process(false)
	await _place_player(Vector2(FAR_X, FLOOR_Y))
	health_before = _player.get_health().current_health
	_player.global_position = digger.global_position
	await _frames(20)
	_check(_player.get_health().current_health == health_before, "escavadeira: segura para contra-atacar na recuperação")
	digger.set_physics_process(true)

	# 9 de dano não a derrubam; 10 sim.
	digger.health.take_damage(DIGGER_HEALTH - 1, digger.global_position)
	await _frames(5)
	_check(is_instance_valid(digger) and not digger.health.is_dead(), "escavadeira: aguenta 9 de dano")
	_player.get_health().invulnerable = true
	_shoot_at(digger.global_position + Vector2(-80.0, -36.0))
	await _frames(15)
	_check(not is_instance_valid(digger), "escavadeira: o 10º de dano (um tiro) a derruba")


func _shoot_at(pos: Vector2) -> void:
	var shot: Projectile = BUSTER_SCENE.instantiate() as Projectile
	shot.direction = 1
	shot.position = pos
	add_child(shot)


func _place_player(position: Vector2) -> void:
	_clear_ores()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.get_health().heal(99)
	await _frames(int(_player.get_health().invincibility_time * Engine.physics_ticks_per_second) + 2)


func _clear_ores() -> void:
	for node: Node in get_children():
		if node is SpitterSeed:
			node.queue_free()


func _find_ore() -> SpitterSeed:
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
