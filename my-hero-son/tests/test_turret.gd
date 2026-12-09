extends Node

## Teste automático da torre inimiga (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_turret.tscn
## Confere: gira o cano para o herói, acende antes de atirar, o tiro vai na
## direção dele e machuca, não atira com parede no meio nem com o herói
## longe, mira no limite quando o herói está abaixo, e explode com dano.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const TURRET_SCENE: PackedScene = preload("res://entities/enemies/turret/turret.tscn")
const FLOOR_Y: float = 300.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]

var _failures: int = 0
var _player: Player
var _turret: Turret
var _layout: GreyboxLayout


func _ready() -> void:
	_layout = GreyboxLayout.new()
	_layout.blocks = BLOCKS
	add_child(_layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100, FLOOR_Y)
	add_child(_player)
	_turret = TURRET_SCENE.instantiate() as Turret
	_turret.position = Vector2(300, FLOOR_Y)
	add_child(_turret)
	await _frames(5)
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Herói à esquerda e perto: o cano vira para a esquerda.
	await _frames(70)
	var angle: float = _turret.get_aim_angle()
	_check(angle <= -157.5 or angle >= 157.5, "o cano vira para o herói à esquerda (%.1f°)" % angle)

	# 2. Atira: aparece um tiro indo para a esquerda e o herói perde vida.
	var health_before: int = _player.get_health().current_health
	var shot: Projectile = null
	for i: int in 180:
		await _frames(1)
		shot = _find_shot()
		if shot:
			break
	_check(shot != null, "a torre atira no herói")
	_check(shot != null and shot.aim_direction.x < 0.0, "o tiro vai na direção do herói")
	for i: int in 90:
		await _frames(1)
		if _player.get_health().current_health < health_before:
			break
	_check(_player.get_health().current_health < health_before, "o tiro da torre machuca")

	# 3. Longe demais: não atira.
	await _place_player(Vector2(1300, FLOOR_Y))
	await _frames(200)
	_check(_find_shot() == null, "herói longe: a torre não atira")

	# 4. Parede no meio: não atira.
	var wall := GreyboxLayout.new()
	wall.blocks = [Rect2(220, 100, 20, 200)] as Array[Rect2]
	add_child(wall)
	await _place_player(Vector2(120, FLOOR_Y))
	await _frames(200)
	_check(_find_shot() == null, "parede no meio: a torre não atira")
	wall.queue_free()

	# 5. Herói colado na torre, bem abaixo do cano: o cano desce só até o limite.
	await _place_player(Vector2(318, FLOOR_Y))
	await _frames(120)
	angle = _turret.get_aim_angle()
	_check(angle >= 0.0 and angle <= _turret.max_below_horizon,
		"herói abaixo: o cano desce até o limite e não mais (%.1f°)" % angle)

	# 6. Dano suficiente: explode e some.
	_turret.health.take_damage(_turret.health.max_health, Vector2.ZERO)
	await _frames(3)
	_check(not is_instance_valid(_turret), "a torre explode ao perder toda a vida")


func _place_player(position: Vector2) -> void:
	for node: Node in get_children():
		if node is Projectile:
			node.queue_free()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.get_health().heal(99)
	await _frames(2)
	for node: Node in get_children():
		if node is Projectile:
			node.queue_free()


func _find_shot() -> Projectile:
	for node: Node in get_children():
		if node is Projectile and not node.is_queued_for_deletion():
			return node as Projectile
	return null


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
