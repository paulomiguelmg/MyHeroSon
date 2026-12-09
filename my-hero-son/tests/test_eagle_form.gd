extends Node

## Teste automático da Forma Águia (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_eagle_form.tscn
## Confere: a chefe Águia libera a Forma; tag glide; planar (segurar o
## especial no ar) freia a queda até `glide_fall_speed` e anda para os lados;
## soltar volta a cair; sem a tag não plana; com o planar a Águia atravessa
## um vão que a Forma base não atravessa (pulando correndo); penas-lâmina no
## lugar do tiro normal (limite na tela), carga média = 3 penas em leque e
## carga máxima = 5 penas em leque que atravessam; poses e asas dobradas.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const WALKER_SCENE: PackedScene = preload("res://entities/enemies/soldier_walker/soldier_walker.tscn")
const BOSS_SCENE: PackedScene = preload("res://entities/bosses/eagle/boss_eagle.tscn")
const BASE_FORM: FormData = preload("res://data/forms/base_form.tres")
const EAGLE_FORM: FormData = preload("res://data/forms/eagle_form.tres")
const FLOOR_Y: float = 300.0
## Chão comprido com paredes nas pontas (testes de planar e de tiro).
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]
## Vão: borda esquerda termina em x = GAP_START, o outro lado começa
## GAP_WIDTH depois, na mesma altura. Embaixo, o fundo do poço.
const GAP_START: float = 2400.0
const GAP_WIDTH: float = 230.0
const GAP_BLOCKS: Array[Rect2] = [
	Rect2(2000, 300, 400, 40),
	Rect2(2630, 300, 400, 40),
	Rect2(2000, 700, 1030, 40),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"dash", &"shoot", &"melee", &"special"]
## Animações que a Forma Águia precisa ter (movimento, tiro, planar e golpes).
const REQUIRED_ANIMATIONS: Array[StringName] = [&"idle", &"run", &"jump", &"fall", &"dash",
	&"wall_slide", &"wall_jump", &"hurt", &"shoot", &"shoot_air", &"shoot_run", &"shoot_wall",
	&"glide", &"talon_1", &"talon_2", &"talon_3", &"talon_air"]
## Animações de movimento com as asas dobradas nas costas.
const WING_ANIMATIONS: Array[StringName] = [&"idle", &"run", &"jump", &"fall", &"wall_jump",
	&"hurt", &"dash", &"shoot", &"shoot_air", &"shoot_run"]
## Cores das penas das asas (tools/build_eagle_form.py: FEATHER e FEATHER_DARK).
const WING_COLORS: Array[Color] = [Color8(62, 64, 78), Color8(38, 40, 52), Color8(46, 48, 60)]
const MIN_WING_PIXELS: int = 15

var _failures: int = 0
var _player: Player
var _buster: BusterComponent


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS + GAP_BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100, FLOOR_Y)
	add_child(_player)
	_buster = _player.get_node("Buster") as BusterComponent
	await _frames(10)
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var forms: FormComponent = _player.get_form_component()

	# 1. A chefe Águia libera a Forma Águia; ela está na lista do herói.
	var boss: Boss = BOSS_SCENE.instantiate() as Boss
	_check(boss.reward_form == EAGLE_FORM, "a chefe Águia libera a Forma Águia (reward_form)")
	boss.free()
	_check(forms.forms.has(EAGLE_FORM), "a Forma Águia está na lista de Formas do herói")
	_check(EAGLE_FORM.sprite_frames.resource_path != "res://entities/bosses/eagle/eagle_frames.tres",
		"o SpriteFrames da Forma não é o da chefe")
	for animation: StringName in REQUIRED_ANIMATIONS:
		_check(EAGLE_FORM.sprite_frames.has_animation(animation), "a Forma Águia tem a pose %s" % animation)
	_check(EAGLE_FORM.run_speed > BASE_FORM.run_speed, "a Águia corre um pouco mais rápido que a base")
	_check(EAGLE_FORM.max_air_dashes == 1, "a Águia tem 1 dash no ar")
	_check(EAGLE_FORM.special_hint != "", "a pausa mostra o especial (%s)" % EAGLE_FORM.special_hint)

	# 2. Sem a tag (Forma base): segurar o especial caindo não plana.
	await _place(Vector2(100, FLOOR_Y))
	_check(not _player.has_ability(&"glide"), "a Forma base não tem a tag glide")
	var base_fall: float = await _fall_speed_holding_special()
	_check(_player.get_state_name() != &"Glide" and base_fall > EAGLE_FORM.glide_fall_speed * 3.0,
		"a Forma base não plana (caindo a %.0f px/s)" % base_fall)

	# 3. Forma Águia: tag glide; segurar o especial no ar = asas abertas e
	#    queda lenta; anda para os lados planando.
	_check(forms.switch_to(EAGLE_FORM), "troca para a Forma Águia")
	await _place(Vector2(100, FLOOR_Y))
	_check(_player.has_ability(&"glide"), "a Forma Águia tem a tag glide")
	var glide_fall: float = await _fall_speed_holding_special()
	_check(_player.get_state_name() == &"Glide", "segurando o especial caindo, a Águia plana")
	_check(glide_fall <= EAGLE_FORM.glide_fall_speed + 1.0,
		"planando a queda fica lenta (%.0f px/s, máx. %.0f)" % [glide_fall, EAGLE_FORM.glide_fall_speed])
	var sprite: AnimatedSprite2D = _player.get_node("Sprite") as AnimatedSprite2D
	_check(sprite.animation == &"glide", "planando toca a animação glide, de asas abertas (%s)" % sprite.animation)
	var start_x: float = _player.global_position.x
	Input.action_press(&"move_right")
	await _frames(20)
	_check(_player.global_position.x - start_x > 30.0 and _player.velocity.y <= EAGLE_FORM.glide_fall_speed + 1.0,
		"planando anda para o lado sem acelerar a queda")
	Input.action_release(&"move_right")
	# Soltar o especial fecha as asas: volta a cair rápido.
	Input.action_release(&"special")
	await _frames(12)
	_check(_player.get_state_name() == &"Fall" and _player.velocity.y > EAGLE_FORM.glide_fall_speed * 2.0,
		"soltar o especial fecha as asas e volta a cair (%.0f px/s)" % _player.velocity.y)
	await _wait_ground()

	# 4. Vão largo: pulando correndo da borda, a base cai; a Águia planando passa.
	_check(forms.switch_to(BASE_FORM), "volta para a Forma base")
	var base_crossed: bool = await _try_gap(false)
	_check(not base_crossed, "a Forma base não atravessa o vão de %.0f px pulando" % GAP_WIDTH)
	_check(forms.switch_to(EAGLE_FORM), "troca para a Forma Águia")
	var eagle_crossed: bool = await _try_gap(true)
	_check(eagle_crossed, "a Forma Águia atravessa o vão planando")

	# 5. Tiro: penas-lâmina, até 3 na tela.
	await _place(Vector2(100, FLOOR_Y))
	for i: int in 5:
		await _tap(&"shoot")
		await _frames(roundi(EAGLE_FORM.buster.fire_cooldown * 60.0) + 1)
	var feathers: Array[Node] = _feathers()
	_check(feathers.size() == EAGLE_FORM.buster.max_small_shots,
		"no máximo %d penas na tela (%d)" % [EAGLE_FORM.buster.max_small_shots, feathers.size()])
	_check(not feathers.is_empty() and (feathers[0] as Projectile).impact_scene != null
		and feathers[0].scene_file_path.ends_with("feather_shot.tscn"), "o tiro da Águia é a pena-lâmina")
	await _frames(60)

	# 6. A pena acerta um inimigo (dano 1).
	await _place(Vector2(100, FLOOR_Y))
	var walker: SoldierWalker = _spawn_walker(220.0)
	await _frames(2)
	var before: int = walker.health.current_health
	await _tap(&"shoot")
	await _frames(25)
	_check(before - walker.health.current_health == EAGLE_FORM.buster.shot_damage[0],
		"a pena tira %d de vida" % EAGLE_FORM.buster.shot_damage[0])
	walker.queue_free()

	# 7. Carga média: 3 penas em leque.
	await _place(Vector2(100, FLOOR_Y - 120.0))
	await _charge(1)
	feathers = _feathers()
	_check(feathers.size() == EAGLE_FORM.buster.shot_count[1],
		"carga média solta %d penas (%d)" % [EAGLE_FORM.buster.shot_count[1], feathers.size()])
	_check(_is_fan(feathers), "as penas da carga média saem em leque")
	await _frames(60)

	# 8. Carga máxima: 5 penas em leque que atravessam.
	await _place(Vector2(100, FLOOR_Y))
	await _charge(2)
	feathers = _feathers()
	_check(feathers.size() == EAGLE_FORM.buster.shot_count[2],
		"carga máxima solta %d penas (%d)" % [EAGLE_FORM.buster.shot_count[2], feathers.size()])
	_check(_is_fan(feathers), "as penas da carga máxima saem em leque")
	var all_pierce: bool = not feathers.is_empty()
	for feather: Node in feathers:
		all_pierce = all_pierce and (feather as Projectile).pierce
	_check(all_pierce, "as penas da carga máxima atravessam")
	await _frames(60)
	# Atravessa de verdade: dois inimigos em fila levam dano da mesma pena.
	await _place(Vector2(100, FLOOR_Y))
	var first: SoldierWalker = _spawn_walker(330.0)
	var second: SoldierWalker = _spawn_walker(370.0)
	await _frames(2)
	var hits: Array[int] = [0, 0]
	first.health.damaged.connect(func(_amount: int, _from: Vector2) -> void: hits[0] += 1)
	second.health.damaged.connect(func(_amount: int, _from: Vector2) -> void: hits[1] += 1)
	await _charge(2)
	await _frames(30)
	_check(hits[0] > 0 and hits[1] > 0, "a pena carregada acerta dois inimigos em fila (%s)" % [hits])
	_free_walkers()

	# 9. Asas dobradas nas costas nas animações de movimento.
	_check_folded_wings()

	# 10. De volta à base: canhão normal e sem planar.
	_check(forms.switch_to(BASE_FORM), "volta para a Forma base")
	await _place(Vector2(100, FLOOR_Y))
	await _tap(&"shoot")
	_check(_feathers().is_empty() and _count_projectiles() == 1, "a Forma base volta a usar o canhão")


## Solta o herói no alto, segura o especial caindo e devolve a velocidade de queda.
func _fall_speed_holding_special() -> float:
	_player.global_position = Vector2(_player.global_position.x, FLOOR_Y - 260.0)
	_player.velocity = Vector2.ZERO
	await _frames(2)
	Input.action_press(&"special")
	await _frames(25)
	return _player.velocity.y


func _free_walkers() -> void:
	for node: Node in get_children():
		if node is SoldierWalker:
			node.queue_free()


## Corre da esquerda até a borda do vão e pula nela; segura o especial se
## `glide`. Devolve se chegou do outro lado (sem cair no poço).
func _try_gap(glide: bool) -> bool:
	await _place(Vector2(GAP_START - 300.0, FLOOR_Y))
	Input.action_press(&"move_right")
	for i: int in 300:
		await _frames(1)
		if _player.global_position.x >= GAP_START - 4.0:
			break
	Input.action_press(&"jump")
	await _frames(14)
	if glide:
		Input.action_press(&"special")
	for i: int in 400:
		await _frames(1)
		if _player.is_on_floor():
			break
	for action: StringName in ACTIONS:
		Input.action_release(action)
	var crossed: bool = _player.is_on_floor() and _player.global_position.y < FLOOR_Y + 2.0 \
		and _player.global_position.x > GAP_START + GAP_WIDTH
	print("  vão (%s): x %.0f, y %.0f" % ["planando" if glide else "pulando", _player.global_position.x,
		_player.global_position.y])
	return crossed


## Segura o tiro até o nível pedido e solta.
func _charge(level: int) -> void:
	await _frames(20)
	Input.action_press(&"shoot")
	await _frames(2)
	for i: int in 120:
		if _buster.get_charge_level() >= level:
			break
		await _frames(1)
	if level == 1:
		await _frames(2)
	_check(_buster.get_charge_level() == level, "segurar carrega até o nível %d" % level)
	# A pena normal do aperto some antes de contar o leque.
	for feather: Node in _feathers():
		feather.queue_free()
	await _frames(1)
	Input.action_release(&"shoot")
	await _frames(2)


func _is_fan(feathers: Array[Node]) -> bool:
	var up: bool = false
	var down: bool = false
	for feather: Node in feathers:
		var direction: Vector2 = (feather as Projectile).aim_direction
		up = up or direction.y < -0.05
		down = down or direction.y > 0.05
	return up and down


func _check_folded_wings() -> void:
	var frames: SpriteFrames = EAGLE_FORM.sprite_frames
	for animation: StringName in WING_ANIMATIONS:
		for i: int in frames.get_frame_count(animation):
			var image: Image = _frame_image(frames.get_frame_texture(animation, i))
			var count: int = _wing_pixels(image)
			_check(count >= MIN_WING_PIXELS, "%s quadro %d tem as asas nas costas (%d px)" % [animation, i, count])


func _frame_image(texture: Texture2D) -> Image:
	var atlas: AtlasTexture = texture as AtlasTexture
	var full: Image = atlas.atlas.get_image()
	if full.is_compressed():
		full.decompress()
	return full.get_region(Rect2i(atlas.region))


## Pixels com as cores das penas das asas na metade de trás do quadro.
func _wing_pixels(image: Image) -> int:
	var count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width() / 2:
			var c: Color = image.get_pixel(x, y)
			if c.a > 0.99:
				for wing_color: Color in WING_COLORS:
					if c.r8 == wing_color.r8 and c.g8 == wing_color.g8 and c.b8 == wing_color.b8:
						count += 1
						break
	return count


func _feathers() -> Array[Node]:
	var found: Array[Node] = []
	for node: Node in get_children():
		if node is Projectile and not node.is_queued_for_deletion() \
				and node.scene_file_path.ends_with("feather_shot.tscn"):
			found.append(node)
	return found


func _count_projectiles() -> int:
	return get_children().filter(func(n: Node) -> bool:
		return n is Projectile and not n.is_queued_for_deletion()).size()


func _spawn_walker(x: float) -> SoldierWalker:
	var walker: SoldierWalker = WALKER_SCENE.instantiate() as SoldierWalker
	walker.position = Vector2(x, FLOOR_Y)
	add_child(walker)
	return walker


func _place(position: Vector2) -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for node: Node in get_children():
		if node is Projectile:
			node.queue_free()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(30)


func _wait_ground() -> void:
	for i: int in 300:
		if _player.is_on_floor():
			return
		await _frames(1)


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
