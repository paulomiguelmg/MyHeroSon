extends Node

## Teste automático da planta cuspidora da Selva (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_jungle_spitter.tscn
## Confere: fechada, o tiro bate, some com faísca e não faz dano; com parede
## no meio ela não abre; com o herói perto ela abre e avisa (brilho) antes
## de cuspir; a semente cai perto do herói e machuca; o estouro machuca quem
## está do lado; de boca aberta, 4 de dano a matam.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const SPITTER_SCENE: PackedScene = preload("res://entities/enemies/jungle_spitter/jungle_spitter.tscn")
const SEED_SCENE: PackedScene = preload("res://entities/enemies/jungle_spitter/spitter_seed.tscn")
const BUSTER_SCENE: PackedScene = preload("res://entities/projectiles/buster_shot.tscn")
const FLOOR_Y: float = 300.0
const SPITTER_X: float = 400.0
const FAR_X: float = 1300.0
const NEAR_X: float = 250.0
## A semente tem de cair a até esta distância (px) dos pés do herói.
const LAND_TOLERANCE: float = 40.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]

var _failures: int = 0
var _player: Player
var _spitter: JungleSpitter
var _burst_at: Array[Vector2] = []
var _sparks: int = 0


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(FAR_X, FLOOR_Y)
	add_child(_player)
	_spitter = SPITTER_SCENE.instantiate() as JungleSpitter
	_spitter.position = Vector2(SPITTER_X, FLOOR_Y)
	add_child(_spitter)
	get_tree().node_added.connect(_on_node_added)
	await _frames(5)
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Fechada: o tiro bate no escudo, some com faísca e não faz dano.
	await _frames(60)
	_check(not _spitter.is_open(), "herói longe: a planta fica fechada")
	var spark_count: int = _sparks
	var shot: Projectile = BUSTER_SCENE.instantiate() as Projectile
	shot.direction = 1
	shot.position = Vector2(SPITTER_X - 50.0, FLOOR_Y - 37.0)
	add_child(shot)
	await _frames(15)
	_check(not is_instance_valid(shot), "fechada: o tiro bate e some")
	_check(_spitter.health.current_health == _spitter.health.max_health, "fechada: não leva dano")
	_check(_sparks > spark_count, "fechada: o tiro solta uma faísca")

	# 2. Parede no meio: não abre nem cospe.
	var wall := GreyboxLayout.new()
	wall.blocks = [Rect2(320, 150, 20, 150)] as Array[Rect2]
	add_child(wall)
	await _place_player(Vector2(NEAR_X, FLOOR_Y))
	var opened: bool = false
	for i: int in 200:
		await _frames(1)
		opened = opened or _spitter.is_open()
	_check(not opened and _find_seed() == null, "parede no meio: não abre nem cospe")
	wall.queue_free()

	# 3. Herói perto e à vista: abre, avisa com brilho e só então cospe.
	_burst_at.clear()
	var health_before: int = _player.get_health().current_health
	var waited: int = 0
	while not _spitter.is_warning() and waited < 200:
		await _frames(1)
		waited += 1
	_check(_spitter.is_warning() and _spitter.is_open(), "herói perto: a planta abre a boca")
	_check((_spitter.get_node("Visual/Glow") as Sprite2D).visible, "o aviso tem brilho na boca")
	var warn_frames: int = 0
	while _spitter.is_warning() and _find_seed() == null:
		await _frames(1)
		warn_frames += 1
	var warn_seconds: float = warn_frames / float(Engine.physics_ticks_per_second)
	_check(absf(warn_seconds - _spitter.warn_time) < 0.06,
		"o aviso dura ~%.2f s antes do cuspe (%.2f s)" % [_spitter.warn_time, warn_seconds])
	await _frames(2)
	var spat: SpitterSeed = _find_seed()
	_check(spat != null, "a planta cospe uma semente")
	_check(spat != null and spat.velocity.y < 0.0 and spat.velocity.x < 0.0,
		"a semente sai para cima, na direção do herói (arco)")
	for i: int in 120:
		await _frames(1)
		if not _burst_at.is_empty():
			break
	_check(not _burst_at.is_empty() and absf(_burst_at[0].x - _player.global_position.x) < LAND_TOLERANCE,
		"a semente cai perto do herói (%s)" % [_burst_at])
	await _frames(4)
	_check(_player.get_health().current_health == health_before - 2,
		"a semente machuca o herói (2 de dano)")

	# 4. Estouro no chão do lado do herói também machuca.
	await _place_player(Vector2(NEAR_X - 120.0, FLOOR_Y))
	await _frames(int(_player.get_health().invincibility_time * Engine.physics_ticks_per_second) + 5)
	_player.get_health().heal(99)
	health_before = _player.get_health().current_health
	var dropped: SpitterSeed = SEED_SCENE.instantiate() as SpitterSeed
	dropped.position = _player.global_position + Vector2(12.0, -4.0 - 6.0)
	dropped.velocity = Vector2(0.0, 60.0)
	add_child(dropped)
	await _frames(12)
	_check(_player.get_health().current_health == health_before - 2,
		"o estouro machuca quem está do lado (%d -> %d)" % [health_before, _player.get_health().current_health])

	# 5. Boca aberta: 4 de dano matam.
	await _place_player(Vector2(NEAR_X, FLOOR_Y))
	_player.get_health().invulnerable = true
	waited = 0
	while not _spitter.is_open() and waited < 300:
		await _frames(1)
		waited += 1
	_check(_spitter.is_open(), "a planta abre de novo")
	for i: int in 4:
		var hit: Projectile = BUSTER_SCENE.instantiate() as Projectile
		hit.direction = 1
		hit.position = Vector2(SPITTER_X - 30.0, FLOOR_Y - 37.0)
		add_child(hit)
		await _frames(5)
	await _frames(3)
	_check(not is_instance_valid(_spitter), "boca aberta: 4 tiros (4 de dano) derrubam a planta")


func _place_player(position: Vector2) -> void:
	_clear_seeds()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.get_health().heal(99)
	await _frames(2)


func _clear_seeds() -> void:
	for node: Node in get_children():
		if node is SpitterSeed:
			node.queue_free()


func _find_seed() -> SpitterSeed:
	for node: Node in get_children():
		if node is SpitterSeed and not node.is_queued_for_deletion() and not (node as SpitterSeed).is_burst():
			return node as SpitterSeed
	return null


func _on_node_added(node: Node) -> void:
	if node.scene_file_path.ends_with("hit_spark.tscn"):
		_sparks += 1
	if node is SpitterSeed:
		(node as SpitterSeed).burst.connect(func(at: Vector2) -> void: _burst_at.append(at))


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
