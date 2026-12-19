extends Node

## Teste automático das garras dos pés da Forma Águia (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_eagle_melee.tscn
## Confere: combo de 3 chutes com pose própria (talon_1, talon_2, talon_3) e
## animação do tamanho do golpe, dano de cada golpe (o final bate mais),
## ritmo do combo, área de dano seguindo as garras (`hitbox_path`), troca de
## Forma cancelando o combo e o mergulho no ar (desce em diagonal, acerta
## um alvo embaixo e quica; sem alvo, para ao tocar o chão).

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const EAGLE_PATH: String = "res://data/forms/eagle_form.tres"
const FLOOR_Y: float = 300.0
const BLOCKS: Array[Rect2] = [
	Rect2(-200, 300, 1400, 40),
	Rect2(-240, -600, 40, 1240),
	Rect2(1200, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dash", &"shoot", &"melee", &"special"]
## Camada `enemy_hurtbox` (7): onde o golpe do herói procura alvos.
const ENEMY_HURTBOX_LAYER: int = 64
## Ritmo aceito para o combo inteiro emendado (s).
const COMBO_TIME_RANGE: Vector2 = Vector2(0.8, 1.6)
## Altura (acima do chão) de onde o mergulho começa.
const DIVE_HEIGHT: float = 140.0

var _failures: int = 0
var _player: Player
var _sprite: AnimatedSprite2D
var _melee: MeleeComponent
var _forms: FormComponent
var _base_form: FormData
var _eagle: FormData


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(200, FLOOR_Y)
	add_child(_player)
	_sprite = _player.get_node("Sprite") as AnimatedSprite2D
	_melee = _player.get_node("Melee") as MeleeComponent
	_forms = _player.get_node("FormComponent") as FormComponent
	await _frames(10)
	_base_form = _player.form
	_eagle = load(EAGLE_PATH) as FormData
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Combo de 3 chutes, cada um com a sua pose, e a animação dura o golpe.
	await _place(Vector2(200, FLOOR_Y))
	_check(_forms.switch_to(_eagle), "troca para a Forma Águia")
	await _frames(4)
	_check(_melee.get_combo() == _eagle.melee_combo, "na Forma Águia o combo é o das garras dos pés")
	_check(_melee.get_air_attack() == _eagle.melee_air_attack, "no ar o golpe é o mergulho")
	_check(_eagle.melee_combo.size() == 3, "o combo tem 3 golpes")
	var frames: SpriteFrames = _eagle.sprite_frames
	for attack: MeleeAttackData in _eagle.melee_combo + [_eagle.melee_air_attack]:
		var name: StringName = attack.animation
		_check(frames.has_animation(name), "a Forma Águia tem a pose %s" % name)
		var length: float = frames.get_frame_count(name) / frames.get_animation_speed(name)
		_check(absf(length - attack.duration) < 0.02,
			"a animação %s dura o golpe inteiro (%.2f s x %.2f s)" % [name, length, attack.duration])
		_check(attack.startup_time >= (0.12 if attack != _eagle.melee_air_attack else 0.0),
			"%s tem preparação legível (%.2f s)" % [name, attack.startup_time])
	for attack: MeleeAttackData in _eagle.melee_combo:
		_check(attack.hitbox_path.size() >= 2, "a área de dano de %s segue as garras" % attack.animation)

	# 2. Combo emendado: pose e dano de cada golpe; o final bate mais.
	var start_frame: int = Engine.get_physics_frames()
	for step: int in _eagle.melee_combo.size():
		var attack: MeleeAttackData = _eagle.melee_combo[step]
		await _tap(&"melee")
		_check(_sprite.animation == attack.animation,
			"golpe %d usa a pose %s (%s)" % [step + 1, attack.animation, _sprite.animation])
		await _frames(ceili(attack.startup_time * 60.0))
		_check(_melee.hitbox.active and _melee.hitbox.damage == attack.damage,
			"golpe %d tira %d de vida" % [step + 1, attack.damage])
		# Aperta o próximo um pouco antes do fim do corte (fica guardado).
		await _frames(maxi(int(attack.active_time * 60.0) - 3, 1))
	while _melee.is_swinging():
		await _frames(1)
	var combo_time: float = (Engine.get_physics_frames() - start_frame) / 60.0
	_check(combo_time >= COMBO_TIME_RANGE.x and combo_time <= COMBO_TIME_RANGE.y,
		"o combo inteiro leva %.2f s (entre %.1f e %.1f)" % [combo_time, COMBO_TIME_RANGE.x, COMBO_TIME_RANGE.y])
	var final_hit: MeleeAttackData = _eagle.melee_combo[2]
	_check(final_hit.damage > _eagle.melee_combo[0].damage, "o chute final tira mais vida")
	_check(final_hit.step_speed > _eagle.melee_combo[0].step_speed, "o chute final avança")
	await _frames(30)

	# 3. Os chutes acertam um alvo na frente (dano somado do combo).
	var target_health: HealthComponent = await _spawn_target(Vector2(230.0, FLOOR_Y - 30.0), Vector2(10, 60))
	for step: int in _eagle.melee_combo.size():
		await _tap(&"melee")
		await _frames(25)
	await _frames(40)
	var combo_damage: int = 0
	for attack: MeleeAttackData in _eagle.melee_combo:
		combo_damage += attack.damage
	_check(target_health.max_health - target_health.current_health == combo_damage,
		"os 3 chutes acertam o alvo na frente (%d de %d)" % [
			target_health.max_health - target_health.current_health, combo_damage])
	target_health.get_parent().queue_free()
	await _frames(10)

	# 4. Trocar de Forma no meio do combo cancela o golpe.
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"melee")
	await _frames(4)
	_check(_melee.is_swinging(), "golpe começou")
	_check(_forms.switch_to(_base_form), "troca de Forma no meio do golpe")
	await _frames(2)
	_check(not _melee.is_swinging() and _melee.get_combo_index() == -1, "trocar de Forma cancela o combo")
	_check(not _melee.hitbox.active, "e desliga a área de dano")
	_check(_forms.switch_to(_eagle), "volta para a Forma Águia")
	await _frames(20)

	# 5. Mergulho no ar sem alvo: desce em diagonal e para ao tocar o chão.
	var air: MeleeAttackData = _eagle.melee_air_attack
	await _drop_from_air(Vector2(200, FLOOR_Y - DIVE_HEIGHT))
	var start_x: float = _player.global_position.x
	await _tap(&"melee")
	_check(_sprite.animation == air.animation, "no ar usa o mergulho (%s)" % _sprite.animation)
	_check(_melee.is_diving(), "o golpe no ar é um mergulho")
	await _frames(4)
	_check(_player.velocity.y >= air.air_velocity.y - 1.0 and _player.velocity.x > 0.0,
		"mergulha para baixo e para a frente (%.0f, %.0f)" % [_player.velocity.x, _player.velocity.y])
	for i: int in 120:
		if not _melee.is_swinging():
			break
		await _frames(1)
	_check(_player.is_on_floor() and not _melee.is_swinging(), "o mergulho acaba ao tocar o chão")
	_check(_player.global_position.x > start_x + 10.0, "o mergulho avançou (%.0f px)" % (
		_player.global_position.x - start_x))
	await _frames(20)

	# 6. Mergulho com um alvo embaixo: acerta e quica para cima.
	await _place(Vector2(200, FLOOR_Y))
	target_health = await _spawn_target(Vector2(250.0, FLOOR_Y - 20.0), Vector2(40, 40))
	await _drop_from_air(Vector2(200, FLOOR_Y - DIVE_HEIGHT))
	await _tap(&"melee")
	var bounced: bool = false
	for i: int in 90:
		await _frames(1)
		if _player.velocity.y < 0.0:
			bounced = true
			break
		if _player.is_on_floor():
			break
	_check(target_health.max_health - target_health.current_health == air.damage,
		"o mergulho acerta o alvo embaixo (%d de vida)" % air.damage)
	_check(bounced and not _melee.is_swinging(), "depois de acertar, quica para cima")
	target_health.get_parent().queue_free()
	await _wait_ground()


## Solta o herói parado no ar e espera ele começar a cair.
func _drop_from_air(position: Vector2) -> void:
	await _place(position)
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	await _frames(2)


## Alvo parado (vida + hurtbox) sem invencibilidade.
func _spawn_target(position: Vector2, size: Vector2) -> HealthComponent:
	var target := Node2D.new()
	target.position = position
	var health := HealthComponent.new()
	health.max_health = 30
	health.invincibility_time = 0.0
	target.add_child(health)
	var hurtbox := HurtboxComponent.new()
	hurtbox.health = health
	hurtbox.collision_layer = ENEMY_HURTBOX_LAYER
	hurtbox.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	hurtbox.add_child(shape)
	target.add_child(hurtbox)
	add_child(target)
	await _frames(2)
	return health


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
