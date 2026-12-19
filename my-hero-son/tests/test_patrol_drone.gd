extends Node

## Teste automático do drone de patrulha da base aérea (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_patrol_drone.tscn
## Confere: patrulha de um lado para o outro na altura dele, sem passar do
## limite; não ataca com o herói longe nem com parede no meio; com o herói
## embaixo, para e acende o olho (aviso) antes de mergulhar; quem sai do
## lugar no aviso escapa; quem fica leva dano; depois volta à altura da
## patrulha e espera antes de mergulhar de novo; explode ao perder a vida.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const DRONE_SCENE: PackedScene = preload("res://entities/enemies/patrol_drone/patrol_drone.tscn")
const FLOOR_Y: float = 300.0
const DRONE_HOME: Vector2 = Vector2(300, 150)
const FAR_AWAY: Vector2 = Vector2(1200, FLOOR_Y)
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 2000, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1600, -600, 40, 1240),
]
## Quadros de patrulha observados e limites de espera.
const PATROL_FRAMES: int = 300
const QUIET_FRAMES: int = 150
const WAIT_FRAMES: int = 240
## Folga (px) para "na altura da patrulha" e para o limite da patrulha.
const HEIGHT_TOLERANCE: float = 4.5
const EDGE_TOLERANCE: float = 1.0

var _failures: int = 0
var _player: Player
var _drone: PatrolDrone


func _ready() -> void:
	var layout: GreyboxLayout = GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = FAR_AWAY
	add_child(_player)
	_drone = DRONE_SCENE.instantiate() as PatrolDrone
	_drone.position = DRONE_HOME
	_drone.patrol_distance = 80.0
	add_child(_drone)
	await _frames(5)
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Patrulha: anda para os dois lados, sem passar do limite, na altura dele.
	var min_x: float = INF
	var max_x: float = -INF
	var worst_dy: float = 0.0
	for i: int in PATROL_FRAMES:
		await _frames(1)
		min_x = minf(min_x, _drone.global_position.x)
		max_x = maxf(max_x, _drone.global_position.x)
		worst_dy = maxf(worst_dy, absf(_drone.global_position.y - DRONE_HOME.y))
	_check(max_x - min_x > 100.0, "patrulha de um lado para o outro (%.0f px)" % (max_x - min_x))
	_check(min_x >= DRONE_HOME.x - _drone.patrol_distance - EDGE_TOLERANCE
		and max_x <= DRONE_HOME.x + _drone.patrol_distance + EDGE_TOLERANCE,
		"não passa do limite da patrulha (%.0f a %.0f)" % [min_x, max_x])
	_check(worst_dy <= _drone.bob_height + 0.5, "patrulha na altura dele, balançando de leve")
	_check(_drone.get_mode() == PatrolDrone.Mode.PATROL, "herói longe: não ataca")

	# 2. Parede entre o drone e o herói: não ataca.
	var wall: GreyboxLayout = GreyboxLayout.new()
	wall.blocks = [Rect2(150, 200, 300, 16)] as Array[Rect2]
	add_child(wall)
	await _place(Vector2(DRONE_HOME.x, FLOOR_Y))
	var attacked: bool = false
	for i: int in QUIET_FRAMES:
		await _frames(1)
		attacked = attacked or _drone.get_mode() != PatrolDrone.Mode.PATROL
	_check(not attacked, "parede no meio: o drone não mergulha")
	wall.queue_free()
	await _frames(2)

	# 3. Herói embaixo: para e acende o olho (aviso) antes de mergulhar.
	await _place(Vector2(_drone.global_position.x, FLOOR_Y))
	var warned: bool = await _wait_mode(PatrolDrone.Mode.WARN)
	_check(warned, "herói embaixo: o drone vê e avisa")
	var warn_x: float = _drone.global_position.x
	var sprite: Sprite2D = _drone.get_node("Visual/Sprite") as Sprite2D
	_check(sprite.frame >= PatrolDrone.FRAME_LIT_OFFSET, "no aviso o olho fica aceso (âmbar)")
	# 4. Sai do lugar durante o aviso: o mergulho vai no ponto travado e erra.
	var health_before: int = _player.get_health().current_health
	await _place(FAR_AWAY)
	await _frames(3)
	_check(absf(_drone.global_position.x - warn_x) < 0.5, "no aviso o drone fica parado")
	var dived: bool = await _wait_mode(PatrolDrone.Mode.DIVE)
	_check(dived, "depois do aviso, mergulha")
	var returned: bool = await _wait_mode(PatrolDrone.Mode.RETURN)
	_check(returned and _drone.global_position.y > DRONE_HOME.y + 60.0,
		"mergulha até o ponto travado (y %.0f)" % _drone.global_position.y)
	_check(_player.get_health().current_health == health_before, "quem sai do lugar no aviso escapa")
	var back: bool = await _wait_mode(PatrolDrone.Mode.PATROL)
	_check(back and absf(_drone.global_position.y - DRONE_HOME.y) <= HEIGHT_TOLERANCE,
		"depois do mergulho, volta à altura da patrulha")

	# 5. Espera antes de mergulhar de novo (mesmo com o herói embaixo).
	await _place(Vector2(_drone.global_position.x, FLOOR_Y))
	attacked = false
	for i: int in int(_drone.cooldown * Engine.physics_ticks_per_second * 0.8):
		await _frames(1)
		attacked = attacked or _drone.get_mode() != PatrolDrone.Mode.PATROL
	_check(not attacked, "espera um pouco antes do próximo mergulho")

	# 6. Fica embaixo: o mergulho acerta e machuca.
	await _place(Vector2(_drone.global_position.x, FLOOR_Y))
	health_before = _player.get_health().current_health
	var hurt: bool = false
	for i: int in WAIT_FRAMES:
		await _frames(1)
		_player.global_position.x = minf(_player.global_position.x, 600.0)
		if _player.get_health().current_health < health_before:
			hurt = true
			break
	_check(hurt, "quem fica embaixo leva o mergulho e perde vida")
	await _place(FAR_AWAY)

	# 7. Encostar no drone patrulhando não machuca (só o mergulho).
	await _wait_mode(PatrolDrone.Mode.PATROL)
	_drone.cooldown = 99.0
	await _frames(90)
	var touch_before: int = _player.get_health().current_health
	_drone.set_physics_process(false)
	_player.set_physics_process(false)
	_player.global_position = _drone.global_position + Vector2(0.0, 28.0)
	await _frames(20)
	_check(_player.get_health().current_health == touch_before, "encostar no drone fora do mergulho não machuca")
	_player.set_physics_process(true)
	_drone.set_physics_process(true)
	await _place(FAR_AWAY)

	# 8. Golpe corpo a corpo: recua no ar para longe do herói, sem entrar na
	# parede, e volta à altura da patrulha.
	var start: Vector2 = _drone.global_position
	_drone.apply_knockback(Vector2(300.0, -100.0))
	await _frames(2)
	_check(_drone.get_mode() == PatrolDrone.Mode.RECOIL, "o golpe faz o drone recuar")
	await _frames(40)
	_check(_drone.global_position.x > start.x + 30.0, "recua para longe do herói (%.0f px)" % (_drone.global_position.x - start.x))
	var came_back: bool = await _wait_mode(PatrolDrone.Mode.PATROL)
	_check(came_back and absf(_drone.global_position.y - DRONE_HOME.y) <= HEIGHT_TOLERANCE,
		"depois do recuo volta à altura da patrulha")
	_drone.global_position = Vector2(1600 - 20, DRONE_HOME.y)
	_drone.apply_knockback(Vector2(400.0, 0.0))
	var max_x_recoil: float = -INF
	for i: int in 40:
		await _frames(1)
		max_x_recoil = maxf(max_x_recoil, _drone.global_position.x)
	_check(max_x_recoil < 1600.0, "o recuo não entra na parede (x máximo %.0f)" % max_x_recoil)
	_drone.global_position = DRONE_HOME
	await _frames(2)

	# 9. Perde a vida: explode e some.
	var explosions_before: int = _count_explosions()
	for i: int in _drone.health.max_health:
		_drone.health.take_damage(1, _drone.global_position)
		await _frames(6)
	await _frames(3)
	_check(not is_instance_valid(_drone), "o drone explode ao perder toda a vida (3)")
	_check(_count_explosions() > explosions_before, "deixa uma explosão")


func _wait_mode(mode: PatrolDrone.Mode) -> bool:
	for i: int in WAIT_FRAMES:
		if _drone.get_mode() == mode:
			return true
		await _frames(1)
	return _drone.get_mode() == mode


func _place(position: Vector2) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	await _frames(2)


func _count_explosions() -> int:
	var total: int = 0
	for node: Node in get_children():
		if node.name.begins_with("Explosion") or (node.get_script() and str(node.get_script().resource_path).ends_with("explosion.gd")):
			total += 1
	return total


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
