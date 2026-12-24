extends Node

## Teste automático da Forma Tigre (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_tiger_form.tscn
## Tiro pelo canhão articulado durante a locomoção. O tiro curto para
## no primeiro alvo e o Rugido Solar atravessa após o apoio no chão.
## Escalada (segurando o especial na parede): para de deslizar, cima sobe,
## baixo desce, soltar volta ao wall-slide, pular dá wall-jump, no topo sobe
## na borda; a Forma Base não escala; parede lisa não segura sem garras.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const WALKER_SCENE: PackedScene = preload("res://entities/enemies/soldier_walker/soldier_walker.tscn")
const SMOOTH_WALL_SCENE: PackedScene = preload("res://levels/props/smooth_wall.tscn")
const BASE_FORM: FormData = preload("res://data/forms/base_form.tres")
const TIGER_FORM: FormData = preload("res://data/forms/tiger_form.tres")
const CLAW_SHOT_PATH: String = "res://entities/player/tigre_solar/rugido.tscn"
const FLOOR_Y: float = 300.0
## Parede comum para escalar: face em x = 600, do chão até y = 100 (topo
## com chão em cima, para subir na borda).
const WALL_X: float = 600.0
const WALL_TOP_Y: float = 100.0
## Parede lisa (SmoothWall) à esquerda: face em x = -100.
const SMOOTH_X: float = -100.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(600, 100, 300, 200),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"shoot", &"special", &"dash"]

var _failures: int = 0
var _player: Player
var _sprite: AnimatedSprite2D


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	var smooth: SmoothWall = SMOOTH_WALL_SCENE.instantiate() as SmoothWall
	smooth.wall_size = Vector2(16, 200)
	smooth.position = Vector2(SMOOTH_X - 16.0, FLOOR_Y - 200.0)
	add_child(smooth)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100, FLOOR_Y)
	add_child(_player)
	_sprite = _player.get_node("Sprite") as AnimatedSprite2D
	await _frames(10)
	await _run()
	for action: StringName in ACTIONS:
		Input.action_release(action)
	# O mixer de áudio encerra os efeitos em tempo real mesmo com --fixed-fps.
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(200)
	await get_tree().process_frame
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	await _test_base_form_no_climb()
	_check(_player.get_form_component().switch_to(TIGER_FORM), "troca para a Forma Tigre")
	await _test_shot()
	await _test_charged_shot()
	await _test_shoot_poses()
	await _test_climb()
	await _test_mantle()
	await _test_smooth_wall()


# ---------------------------------------------------------------------------
# Forma Base
# ---------------------------------------------------------------------------
func _test_base_form_no_climb() -> void:
	_check(not _player.can_wall_climb(), "Forma Base não escala")
	await _grab_wall(false)
	_check(_player.get_state_name() == PlayerState.WALL_SLIDE,
		"Forma Base segurando o especial só desliza (%s)" % _player.get_state_name())
	await _release_and_land()


# ---------------------------------------------------------------------------
# Tiro
# ---------------------------------------------------------------------------
func _test_shot() -> void:
	var data: BusterData = TIGER_FORM.buster
	_check(data != null and data.shot_scene.resource_path == CLAW_SHOT_PATH,
		"a Forma Tigre tem o canhão Solar")
	await _place(Vector2(100, FLOOR_Y))
	await _tap(&"shoot")
	_check(_find_shot() == null, "o canhão espera o giro antes do primeiro tiro")
	await _frames(9)
	var shot: Projectile = _find_shot()
	_check(shot != null and shot.scene_file_path == CLAW_SHOT_PATH, "sai o projétil Solar")
	_check(_sprite.animation == &"idle", "pose de tiro parado (%s)" % _sprite.animation)
	if shot:
		var visual: AnimatedSprite2D = shot.get_node("Visual") as AnimatedSprite2D
		_check(visual.animation == &"small", "o tiro normal é o risco de 3 garras")
		var muzzle := Vector2(22.0, -46.1)
		_check(shot.global_position.distance_to(Vector2(100, FLOOR_Y) + muzzle) < 9.0,
			"a garra sai do ombro (%s)" % shot.global_position)
		_check(not shot.pierce, "o tiro normal não atravessa")
	# Espera entre tiros e limite na tela.
	await _tap(&"shoot")
	_check(_count_shots() == 1, "logo depois do tiro, outro não sai (espera)")
	for i: int in data.max_small_shots + 2:
		await _frames(roundi(data.fire_cooldown * 60.0) + 1)
		await _tap(&"shoot")
	_check(_count_shots() == data.max_small_shots, "no máximo %d garras na tela (%d)"
		% [data.max_small_shots, _count_shots()])
	# O normal acerta só o primeiro inimigo.
	await _place(Vector2(100, FLOOR_Y))
	var first: SoldierWalker = _spawn_walker(180.0)
	var second: SoldierWalker = _spawn_walker(215.0)
	await _frames(2)
	var hp_first: int = first.health.current_health
	var hp_second: int = second.health.current_health
	await _tap(&"shoot")
	await _frames(28)
	_check(first.health.current_health == hp_first - data.shot_damage[0], "a garra tira %d de vida" % data.shot_damage[0])
	_check(second.health.current_health == hp_second, "o tiro normal para no primeiro inimigo")
	first.queue_free()
	second.queue_free()


func _test_charged_shot() -> void:
	var data: BusterData = TIGER_FORM.buster
	await _place(Vector2(100, FLOOR_Y))
	# Os soldados avançam 120 px durante os 3 s de carga.
	var first: SoldierWalker = _spawn_walker(320.0)
	var second: SoldierWalker = _spawn_walker(360.0)
	await _frames(2)
	var hp_first: int = first.health.current_health
	var hp_second: int = second.health.current_health
	Input.action_press(&"shoot")
	await _frames(roundi(data.charge_level_2_time * 60.0) + 5)
	_check(_find_shot() == null, "segurar J não desperdiça tiro normal")
	Input.action_release(&"shoot")
	await _frames(8)
	var shot: Projectile = _find_shot()
	_check(shot != null and (shot.get_node("Visual") as AnimatedSprite2D).animation == &"large",
		"carga máxima: X grande de garras")
	_check(shot != null and shot.pierce, "o X carregado atravessa")
	await _frames(25)
	var hit_first: bool = not is_instance_valid(first) or first.health.current_health < hp_first
	var hit_second: bool = not is_instance_valid(second) or second.health.current_health < hp_second
	_check(hit_first and hit_second, "o X atravessa e acerta os dois inimigos")
	for walker: Variant in [first, second]:
		if is_instance_valid(walker):
			(walker as Node).queue_free()
	_check(data.pierce_level <= 1, "a carga média (X menor) também atravessa")


## Poses de tiro: correndo, no ar e na parede (todas as que a Forma usa).
func _test_shoot_poses() -> void:
	var frames: SpriteFrames = TIGER_FORM.sprite_frames
	var gun: BusterComponent = _player.get_node("Buster")
	for animation: StringName in [&"idle", &"run", &"jump", &"fall", &"wall_slide", &"wall_climb", &"brace"]:
		_check(frames.has_animation(animation), "a Forma Tigre tem a animação %s" % animation)
	# O canhão acompanha o corpo sem substituir a animação de locomoção.
	# correndo
	await _place(Vector2(100, FLOOR_Y))
	Input.action_press(&"move_right")
	await _frames(6)
	await _tap(&"shoot")
	await _frames(9)
	_check(_sprite.animation == &"run" and _find_shot() != null and gun.get_muzzle_position().x > 15, "pose de tiro correndo (%s)" % _sprite.animation)
	Input.action_release(&"move_right")
	# no ar
	await _place(Vector2(100, FLOOR_Y))
	Input.action_press(&"jump")
	await _frames(8)
	await _frames(roundi(TIGER_FORM.buster.fire_cooldown * 60.0))
	await _tap(&"shoot")
	await _frames(9)
	_check(_sprite.animation in [&"jump", &"fall"] and _find_shot() != null, "pose de tiro no ar (%s)" % _sprite.animation)
	Input.action_release(&"jump")
	# na parede (atira assim que começa a deslizar)
	await _place(Vector2(WALL_X - 30.0, FLOOR_Y))
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	for frame: int in 60:
		await _frames(1)
		if _player.get_state_name() == PlayerState.WALL_SLIDE:
			break
	Input.action_release(&"jump")
	await _tap(&"shoot")
	await _frames(9)
	_check(_sprite.animation == &"wall_slide" and gun.get_muzzle_position().x < -15, "pose de tiro na parede (%s)" % _sprite.animation)
	var shot: Projectile = _find_shot()
	_check(shot != null and shot.direction == -1, "na parede, a garra vai para longe dela")
	await _release_and_land()


# ---------------------------------------------------------------------------
# Escalada
# ---------------------------------------------------------------------------
func _test_climb() -> void:
	_check(_player.can_wall_climb() and _player.has_ability(&"wall_climb"), "Forma Tigre escala (tag wall_climb)")
	_check(not _player.has_ability(&"break_blocks"), "Forma Tigre não quebra mais blocos")
	await _grab_wall(true)
	_check(_player.get_state_name() == PlayerState.WALL_CLIMB, "segurando o especial na parede, crava as garras")
	_check(_sprite.animation == &"wall_climb", "animação de escalada (%s)" % _sprite.animation)
	var y0: float = _player.global_position.y
	await _frames(20)
	_check(absf(_player.global_position.y - y0) < 0.5, "parado na parede, não desliza")
	Input.action_press(&"move_up")
	await _frames(20)
	Input.action_release(&"move_up")
	var y1: float = _player.global_position.y
	_check(absf(y0 - y1 - TIGER_FORM.climb_speed / 3.0) < 1.0, "cima sobe (%.0f -> %.0f)" % [y0, y1])
	Input.action_press(&"move_down")
	await _frames(12)
	Input.action_release(&"move_down")
	_check(_player.global_position.y > y1 + 15.0, "baixo desce")
	# soltar o especial (segurando na direção da parede) volta ao wall-slide
	Input.action_release(&"special")
	await _frames(3)
	_check(_player.get_state_name() == PlayerState.WALL_SLIDE, "soltar o especial volta a deslizar (%s)"
		% _player.get_state_name())
	# pular durante a escalada = wall-jump
	Input.action_press(&"special")
	await _frames(3)
	_check(_player.get_state_name() == PlayerState.WALL_CLIMB, "apertar o especial de novo crava as garras")
	await _tap(&"jump")
	_check(_player.get_state_name() == PlayerState.WALL_JUMP and _player.velocity.x < 0.0,
		"pular escalando dá wall-jump para longe da parede")
	await _release_and_land()


func _test_mantle() -> void:
	await _grab_wall(true)
	Input.action_press(&"move_up")
	for frame: int in 300:
		await _frames(1)
		if _player.is_on_floor() and _player.global_position.y < FLOOR_Y - 1.0:
			break
	for action: StringName in ACTIONS:
		Input.action_release(action)
	await _frames(10)
	var pos: Vector2 = _player.global_position
	_check(_player.is_on_floor() and absf(pos.y - WALL_TOP_Y) < 1.5 and pos.x > WALL_X,
		"no topo, sobe na borda e fica em pé em cima (%s)" % pos)
	await _place(Vector2(100, FLOOR_Y))


## Parede lisa: sem garras escorrega (nem desliza, nem wall-jump); com
## garras, escala normalmente.
func _test_smooth_wall() -> void:
	await _place(Vector2(SMOOTH_X + 40.0, FLOOR_Y))
	Input.action_press(&"jump")
	Input.action_press(&"move_left")
	await _frames(40)
	_check(_player.is_touching_wall(-1) and not _player.can_grip_wall(-1), "encosta na parede lisa e a mão escorrega")
	_check(_player.get_state_name() == PlayerState.FALL, "sem as garras não desliza na parede lisa (%s)"
		% _player.get_state_name())
	Input.action_press(&"special")
	await _frames(3)
	_check(_player.get_state_name() == PlayerState.WALL_CLIMB, "com as garras escala a parede lisa")
	await _release_and_land()


# ---------------------------------------------------------------------------
# Ajuda
# ---------------------------------------------------------------------------
## Pula encostado na parede comum da direita segurando na direção dela e,
## com `hold_special`, segura o especial (garras). Sem garras, espera
## começar a cair para entrar no wall-slide.
func _grab_wall(hold_special: bool) -> void:
	await _place(Vector2(WALL_X - 30.0, FLOOR_Y))
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	await _frames(14)
	Input.action_release(&"jump")
	if hold_special:
		Input.action_press(&"special")
	await _frames(4 if hold_special and _player.can_wall_climb() else 30)


func _release_and_land() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for frame: int in 120:
		await _frames(1)
		if _player.is_on_floor():
			break


func _spawn_walker(x: float) -> SoldierWalker:
	var walker: SoldierWalker = WALKER_SCENE.instantiate() as SoldierWalker
	walker.position = Vector2(x, FLOOR_Y)
	add_child(walker)
	return walker


func _find_shot() -> Projectile:
	for node: Node in get_children():
		if node is Projectile and not node.is_queued_for_deletion():
			return node as Projectile
	return null


func _count_shots() -> int:
	return get_children().filter(func(n: Node) -> bool:
		return n is Projectile and not n.is_queued_for_deletion()).size()


func _place(position: Vector2) -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for node: Node in get_children():
		if node is Projectile:
			node.queue_free()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(64)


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
