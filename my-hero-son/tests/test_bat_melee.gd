extends Node

## Teste automático das Asas-lâmina da Forma Morcego (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_bat_melee.tscn
## Confere: o combo de 3 golpes com pose própria (asa da frente, asa de trás
## e o giro com as duas asas), o dano de cada um, o giro acertando também
## atrás, o giro de asas no ar, a troca de Forma cancelando o golpe e o
## rasante continuando a funcionar. Asas: todo golpe começa com as asas
## dobradas (energia apagada), abre no meio e os golpes do chão terminam
## dobrados de novo.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const WALKER_SCENE: PackedScene = preload("res://entities/enemies/soldier_walker/soldier_walker.tscn")
var _base_form: FormData = load("res://data/forms/base_form.tres") as FormData
var _bat_form: FormData = load("res://data/forms/bat_form.tres") as FormData
const FLOOR_Y: float = 300.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"shoot", &"melee", &"special"]
const COMBO_ANIMATIONS: Array[StringName] = [&"wing_1", &"wing_2", &"wing_3"]
## Cores quentes da borda da asa aberta (tools/build_wing_attack.py); a asa
## dobrada não tem nenhuma.
const HOT_COLORS: Array[Color] = [Color8(236, 70, 72), Color8(255, 196, 186)]
## Vida dos alvos de treino (não morrem durante o teste).
const DUMMY_HEALTH: int = 100

var _failures: int = 0
var _player: Player
var _sprite: AnimatedSprite2D
var _melee: MeleeComponent


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(200, FLOOR_Y)
	add_child(_player)
	_sprite = _player.get_node("Sprite") as AnimatedSprite2D
	_melee = _player.get_node("Melee") as MeleeComponent
	await _frames(10)
	await _run()
	Engine.time_scale = 1.0
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var forms: FormComponent = _player.get_form_component()
	_check(forms.switch_to(_bat_form), "troca para a Forma Morcego")
	# O herói não leva dano dos alvos (o dano cancelaria o combo).
	_player.get_health().invulnerable = true
	await _place(Vector2(200, FLOOR_Y))
	_check(_melee.get_combo() == _bat_form.melee_combo, "na Forma Morcego o combo é o das asas")
	_check(_melee.get_air_attack() == _bat_form.melee_air_attack, "no ar, o giro de asas")
	for animation: StringName in COMBO_ANIMATIONS + [&"wing_air"]:
		_check(_bat_form.sprite_frames.has_animation(animation), "a Forma Morcego tem a pose %s" % animation)
		_check_unfolds(animation, COMBO_ANIMATIONS.has(animation))

	# 1. Combo no chão: cada golpe com a pose própria e o seu dano.
	var front: SoldierWalker = _spawn_dummy(236.0)
	var back: SoldierWalker = _spawn_dummy(168.0)
	await _frames(2)
	var total: int = 0
	for step: int in COMBO_ANIMATIONS.size():
		var attack: MeleeAttackData = _bat_form.melee_combo[step]
		await _tap(&"melee")
		_check(_sprite.animation == COMBO_ANIMATIONS[step],
			"golpe %d usa a pose %s (%s)" % [step + 1, COMBO_ANIMATIONS[step], _sprite.animation])
		_check(await _wait_hitbox(true), "golpe %d liga a área de dano" % [step + 1])
		_check(_melee.hitbox.damage == attack.damage, "golpe %d tira %d de vida" % [step + 1, attack.damage])
		total += attack.damage
		await _wait_hitbox(false)
	_check(_bat_form.melee_combo[2].damage > _bat_form.melee_combo[0].damage, "o giro final é o golpe mais forte")
	await _frames(20)
	Engine.time_scale = 1.0
	_check(front.health.current_health == DUMMY_HEALTH - total,
		"o combo acerta o inimigo da frente (%d de dano, esperado %d)" % [DUMMY_HEALTH - front.health.current_health, total])
	_check(back.health.current_health == DUMMY_HEALTH - _bat_form.melee_combo[2].damage,
		"só o giro acerta quem está atrás (%d de dano)" % [DUMMY_HEALTH - back.health.current_health])
	front.queue_free()
	back.queue_free()

	# 2. No ar: giro de asas.
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"jump")
	await _frames(4)
	await _tap(&"melee")
	_check(_sprite.animation == &"wing_air", "golpe no ar usa o giro de asas (%s)" % _sprite.animation)
	_check(_melee.is_swinging() and _melee.hitbox.damage == _bat_form.melee_air_attack.damage,
		"o giro no ar tira %d de vida" % _bat_form.melee_air_attack.damage)
	await _wait_ground()
	await _frames(20)

	# 3. Trocar de Forma no meio do golpe cancela o combo.
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"melee")
	_check(_melee.is_swinging(), "começou o golpe")
	_check(forms.switch_to(_base_form), "troca para a Forma Base no meio do golpe")
	await _frames(2)
	_check(not _melee.is_swinging() and _melee.get_combo_index() == -1, "a troca de Forma cancela o golpe")
	_check(not COMBO_ANIMATIONS.has(_sprite.animation), "a pose das asas some (%s)" % _sprite.animation)
	await _frames(10)
	await _tap(&"melee")
	_check(_sprite.animation == &"slash_1", "na Forma Base volta a lâmina (%s)" % _sprite.animation)
	await _frames(30)

	# 4. O rasante continua funcionando na Forma Morcego.
	_check(forms.switch_to(_bat_form), "volta para a Forma Morcego")
	await _place(Vector2(200, FLOOR_Y))
	Input.action_press(&"jump")
	await _frames(20)
	Input.action_release(&"jump")
	await _tap(&"special")
	_check(_player.get_state_name() == &"Swoop", "o especial no ar ainda faz o rasante")
	_check(_sprite.animation == &"swoop", "o rasante abre as asas (animação %s)" % _sprite.animation)
	await _wait_ground()


## Asas dobradas no 1º quadro, abertas no meio e (golpes do chão) dobradas no fim.
func _check_unfolds(animation: StringName, folds_back: bool) -> void:
	var frames: SpriteFrames = _bat_form.sprite_frames
	var last: int = frames.get_frame_count(animation) - 1
	_check(_hot_pixels(frames.get_frame_texture(animation, 0)) == 0, "%s começa com as asas dobradas" % animation)
	_check(_hot_pixels(frames.get_frame_texture(animation, last / 2)) > 0, "%s abre as asas no meio" % animation)
	if folds_back:
		_check(_hot_pixels(frames.get_frame_texture(animation, last)) == 0, "%s termina com as asas dobradas" % animation)


func _hot_pixels(texture: Texture2D) -> int:
	var atlas: AtlasTexture = texture as AtlasTexture
	var full: Image = atlas.atlas.get_image()
	if full.is_compressed():
		full.decompress()
	var image: Image = full.get_region(Rect2i(atlas.region))
	var count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			if c.a < 0.99:
				continue
			for hot: Color in HOT_COLORS:
				if c.r8 == hot.r8 and c.g8 == hot.g8 and c.b8 == hot.b8:
					count += 1
	return count


## Alvo de treino parado, com muita vida e sem tempo de invencibilidade.
func _spawn_dummy(x: float) -> SoldierWalker:
	var walker: SoldierWalker = WALKER_SCENE.instantiate() as SoldierWalker
	walker.position = Vector2(x, FLOOR_Y)
	add_child(walker)
	walker.set_physics_process(false)
	walker.health.max_health = DUMMY_HEALTH
	walker.health.invincibility_time = 0.0
	walker.health.set_current(DUMMY_HEALTH)
	return walker


## Espera a área de dano ligar ou desligar (o hit-stop deixa o tempo lento).
func _wait_hitbox(active: bool) -> bool:
	for i: int in 240:
		if _melee.hitbox.active == active:
			return true
		await _frames(1)
	return false


func _place(position: Vector2) -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(25)


func _wait_ground() -> void:
	for i: int in 300:
		if _player.is_on_floor():
			return
		await _frames(1)


## Aperta e solta; espera mais um quadro para o jogo processar o aperto.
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
