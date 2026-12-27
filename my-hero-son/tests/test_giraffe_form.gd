extends Node

## Teste automático da Forma Girafa (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_giraffe_form.tscn
## Confere: pulo mais alto, mira laser que trava o andar, ângulo com
## cima/baixo, tiro que atravessa dois inimigos, canhão normal desligado,
## periscópio que desliza a câmera e volta, e a Forma Base sem nada disso.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const WALKER_SCENE: PackedScene = preload("res://entities/enemies/soldier_walker/soldier_walker.tscn")
const BASE_FORM: FormData = preload("res://data/forms/base_form.tres")
const GIRAFFE_FORM: FormData = preload("res://data/forms/giraffe_form.tres")
const FLOOR_Y: float = 300.0
const THIN_WALL_X: float = 1000.0
const THIN_WALL_WIDTH: float = 16.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"shoot", &"special"]

var _failures: int = 0
var _player: Player
var _sniper: SniperComponent
var _camera: Camera2D


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100, FLOOR_Y)
	add_child(_player)
	_sniper = _player.get_node("Sniper") as SniperComponent
	_camera = _player.get_node("Camera2D") as Camera2D
	await _frames(10)
	await _run()
	TestExit.finish(get_tree(), _failures)


func _run() -> void:
	var form_component: FormComponent = _player.get_form_component()

	# 1. Pulo: a Girafa sobe mais que a Forma Base.
	var base_height: float = await _jump_height()
	_check(form_component.switch_to(GIRAFFE_FORM), "troca para a Forma Girafa")
	await _frames(2)
	var giraffe_height: float = await _jump_height()
	_check(giraffe_height > base_height + 15.0,
		"Girafa pula mais alto (%.0f px contra %.0f)" % [giraffe_height, base_height])
	_check(_player.has_ability(&"long_shot"), "Girafa tem a tag long_shot")

	# 2. Segurar tiro: mira aparece, não sai tiro e o herói não anda.
	await _place(Vector2(100, FLOOR_Y))
	Input.action_press(&"shoot")
	await _frames(3)
	_check(_sniper.is_aiming(), "segurar tiro liga a mira")
	_check(_count_shots() == 0, "o canhão normal não atira na Forma Girafa")
	var laser: Line2D = _find_laser()
	_check(laser != null and laser.visible, "a mira laser aparece")
	var aim_sprite: AnimatedSprite2D = _player.get_node("Sprite") as AnimatedSprite2D
	_check(aim_sprite.animation == &"aim", "mirando parado o Miguel segura o rifle (%s)" % aim_sprite.animation)
	_check(_sniper.is_rifle_shown(), "o rifle se materializa na mão")
	var level_muzzle: Vector2 = _sniper.get_muzzle_position()
	Input.action_press(&"move_right")
	await _frames(20)
	_check(absf(_player.global_position.x - 100.0) < 1.0, "mirando no chão o herói não anda")
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	await _frames(3)
	_check(_player.facing == -1, "esquerda vira o corpo durante a mira")
	Input.action_release(&"move_left")
	await _frames(1)
	_player.set_facing(1)

	# 3. Cima gira a mira até o limite, em passos; o rifle gira junto.
	Input.action_press(&"move_up")
	await _frames(6)
	var step: float = GIRAFFE_FORM.sniper.aim_step
	_check(is_zero_approx(fmod(_sniper.get_aim_angle(), step)),
		"a mira anda em passos de %d° (%.1f°)" % [step, _sniper.get_aim_angle()])
	await _frames(84)
	Input.action_release(&"move_up")
	var aim: Vector2 = _sniper.get_aim_direction()
	var max_angle: float = GIRAFFE_FORM.sniper.max_aim_angle
	_check(absf(rad_to_deg(aim.angle()) + max_angle) < 1.0,
		"segurar cima sobe a mira até %d° (%.1f°)" % [max_angle, -rad_to_deg(aim.angle())])
	var rifle: Sprite2D = _find_rifle()
	_check(rifle != null and rifle.visible and rifle.frame == 0, "o rifle aponta para cima (quadro %d)" % (rifle.frame if rifle else -1))
	var up_muzzle: Vector2 = _sniper.get_muzzle_position()
	_check(up_muzzle.y < level_muzzle.y - 30.0 and up_muzzle.x < level_muzzle.x,
		"a boca do cano sobe junto com o rifle (%s)" % up_muzzle)

	# 4. Soltar: sai um tiro na direção da mira.
	Input.action_release(&"shoot")
	await _frames(2)
	var shot: Projectile = _find_shot()
	_check(shot != null and shot.aim_direction.y < -0.5, "soltar dispara na diagonal da mira")
	_check(shot != null and shot.is_in_group(&"long_shot"), "o tiro é do grupo long_shot")
	_check(not _sniper.is_aiming(), "a mira some depois do tiro")
	_check(_sniper.is_rifle_shown(), "logo depois do tiro o rifle ainda está na mão")
	await _frames(40)
	_check(not _sniper.is_rifle_shown() and aim_sprite.animation == &"idle",
		"depois o rifle some e o Miguel volta a ficar parado (%s)" % aim_sprite.animation)

	# 5. Tiro reto atravessa dois soldados (3 de vida cada) e vai longe.
	await _place(Vector2(100, FLOOR_Y))
	var near: Node2D = _spawn_walker(500.0)
	var far: Node2D = _spawn_walker(900.0)
	await _frames(2)
	await _tap(&"shoot")
	await _frames(70)
	_check(not is_instance_valid(near) and not is_instance_valid(far),
		"o tiro do rifle atravessa e derruba dois soldados")

	# 5b. Encostado numa parede fina, o tiro e o laser não passam para o
	# outro lado (a boca do rifle fica ~64 px à frente do corpo).
	var thin_wall := GreyboxLayout.new()
	thin_wall.blocks = [Rect2(THIN_WALL_X, FLOOR_Y - 120.0, THIN_WALL_WIDTH, 120.0)] as Array[Rect2]
	add_child(thin_wall)
	await _place(Vector2(THIN_WALL_X - 40.0, FLOOR_Y))
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	_check(_player.is_on_wall(), "herói encostado na parede fina")
	var behind: Node2D = _spawn_walker(THIN_WALL_X + 120.0)
	Input.action_press(&"shoot")
	await _frames(20)
	var wall_laser: Line2D = _find_laser()
	var laser_end_x: float = wall_laser.to_global(wall_laser.points[1]).x if wall_laser != null else INF
	_check(laser_end_x <= THIN_WALL_X + 1.0, "o laser para na parede fina (fim em %.0f)" % laser_end_x)
	Input.action_release(&"shoot")
	await _frames(70)
	_check(is_instance_valid(behind), "o tiro do rifle não atravessa a parede fina")
	if is_instance_valid(behind):
		behind.queue_free()
	thin_wall.queue_free()
	await _frames(2)

	# 6. Recarga: apertar de novo logo depois não mira.
	await _place(Vector2(100, FLOOR_Y))
	await _tap(&"shoot")
	await _tap(&"shoot")
	_check(not _sniper.is_aiming() and _count_shots() == 1, "o rifle tem recarga entre tiros")

	# 7. Periscópio: câmera desliza para a frente, o herói fica parado e volta.
	await _place(Vector2(100, FLOOR_Y))
	await _frames(40)
	Input.action_press(&"special")
	Input.action_press(&"move_right")
	await _frames(60)
	_check(absf(_camera.offset.x - GIRAFFE_FORM.periscope_distance) < 1.0,
		"periscópio desliza a câmera para a frente (%.0f)" % _camera.offset.x)
	_check(absf(_player.global_position.x - 100.0) < 1.0, "olhando pelo periscópio o herói não anda")
	var sprite: AnimatedSprite2D = _player.get_node("Sprite") as AnimatedSprite2D
	_check(sprite.animation == &"periscope", "no periscópio o pescoço estica (%s)" % sprite.animation)
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	await _frames(70)
	_check(_camera.offset.x == 0.0 and _camera.offset.y < -50.0,
		"periscópio com cima olha para o alto (%s)" % _camera.offset)
	Input.action_release(&"move_up")
	Input.action_release(&"special")
	await _frames(2)
	_check(sprite.animation == &"periscope_down", "soltar o especial faz o pescoço descer (%s)" % sprite.animation)
	await _frames(60)
	_check(_camera.offset == Vector2.ZERO, "soltar o especial volta a câmera")
	_check(sprite.animation == &"idle", "depois o herói volta a ficar parado (%s)" % sprite.animation)

	# 8. Limite da câmera: o periscópio não mostra o lado de fora da sala.
	_camera.limit_right = 400
	await _place(Vector2(100, FLOOR_Y))
	Input.action_press(&"special")
	await _frames(40)
	var half_width: float = _camera.get_viewport_rect().size.x / 2.0
	_check(_camera.get_screen_center_position().x <= 400.0 - half_width + 1.0,
		"periscópio respeita o limite da câmera (centro %.0f)" % _camera.get_screen_center_position().x)
	Input.action_release(&"special")
	_camera.limit_right = 10000000
	await _frames(60)

	# 8b. Perto da parede (a câmera já começa longe do herói), ele não some da tela.
	_camera.limit_left = 0
	await _place(Vector2(100, FLOOR_Y))
	Input.action_press(&"special")
	await _frames(70)
	var left_edge: float = _camera.get_screen_center_position().x - half_width
	var margin: float = (_player.get_node("Periscope") as PeriscopeComponent).player_margin
	_check(_player.global_position.x - left_edge >= margin - 1.0,
		"perto da parede o herói continua na tela (%.0f px da borda)" % (_player.global_position.x - left_edge))
	_check(_camera.offset.x > 0.0, "e a câmera ainda desliza um pouco (%.0f)" % _camera.offset.x)
	Input.action_release(&"special")
	await _frames(70)

	# 8c. Ao voltar à cobertura, o zoom já enquadra as duas paredes.
	_camera.limit_right = 768
	_camera.zoom = Vector2.ONE * _camera.get_viewport_rect().size.x / 768.0
	await _place(Vector2(300, FLOOR_Y))
	Input.action_press(&"special")
	await _frames(40)
	_check(is_zero_approx(_camera.offset.x), "periscópio não desloca a arena inteira para fora do quadro")
	Input.action_release(&"special")
	_camera.zoom = Vector2.ONE
	_camera.limit_right = 10000000
	_camera.limit_left = -10000000
	await _frames(70)

	# 9. Forma Base: tiro normal na hora e sem periscópio.
	_check(form_component.switch_to(BASE_FORM), "volta para a Forma Base")
	await _place(Vector2(100, FLOOR_Y))
	await _tap(&"shoot")
	_check(_count_shots() == 1 and not _sniper.is_aiming(), "na Forma Base o tiro normal sai na hora")
	Input.action_press(&"special")
	await _frames(20)
	_check(_camera.offset == Vector2.ZERO, "Forma Base não tem periscópio")
	Input.action_release(&"special")


## Altura (px) de um pulo segurando o botão.
func _jump_height() -> float:
	await _place(Vector2(100, FLOOR_Y))
	Input.action_press(&"jump")
	var top: float = _player.global_position.y
	for i: int in 70:
		await _frames(1)
		top = minf(top, _player.global_position.y)
	Input.action_release(&"jump")
	await _frames(30)
	return FLOOR_Y - top


func _spawn_walker(x: float) -> Node2D:
	var walker: Node2D = WALKER_SCENE.instantiate() as Node2D
	walker.position = Vector2(x, FLOOR_Y)
	add_child(walker)
	return walker


func _count_shots() -> int:
	return get_children().filter(func(n: Node) -> bool: return n is Projectile).size()


func _find_shot() -> Projectile:
	for node: Node in get_children():
		if node is Projectile:
			return node as Projectile
	return null


func _find_laser() -> Line2D:
	for node: Node in _sniper.get_children():
		if node is Line2D:
			return node as Line2D
	return null


func _place(position: Vector2) -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for node: Node in get_children():
		if node is Projectile:
			node.queue_free()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(45)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(1)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)


func _find_rifle() -> Sprite2D:
	for child: Node in _sniper.get_children():
		if child is Sprite2D:
			return child as Sprite2D
	return null

