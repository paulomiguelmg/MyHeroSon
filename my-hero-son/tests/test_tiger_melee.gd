extends Node

## Teste automático das garras laser da Forma Tigre (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_tiger_melee.tscn
## Confere: combo de 3 com pose própria (claw_1, claw_2, claw_3) e animação
## do tamanho do golpe, dano de cada golpe, ritmo (nem rápido demais, nem
## arrastado), alcance maior que o das garras antigas (um alvo a 82 px só o
## X final alcança; nada de dano onde não há garra), troca de Forma
## cancelando o combo e o corte em X à frente do herói no ar.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const TIGER_PATH: String = "res://data/forms/tiger_form.tres"
const FLOOR_Y: float = 300.0
const BLOCKS: Array[Rect2] = [
	Rect2(-200, 300, 1400, 40),
	Rect2(-240, -600, 40, 1240),
	Rect2(1200, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dash", &"shoot", &"melee", &"special"]
## Camada `enemy_hurtbox` (7): onde o golpe do herói procura alvos.
const ENEMY_HURTBOX_LAYER: int = 64
## Alvo de teste: a esta distância dos pés do herói, na altura do peito.
const TARGET_DISTANCE: float = 82.0
const TARGET_SIZE: Vector2 = Vector2(8, 60)
## Ritmo aceito para o combo inteiro emendado (s): antes era ~0,7 s.
const COMBO_TIME_RANGE: Vector2 = Vector2(0.9, 1.6)

var _failures: int = 0
var _player: Player
var _sprite: AnimatedSprite2D
var _melee: MeleeComponent
var _forms: FormComponent
var _base_form: FormData
var _tiger: FormData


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
	_tiger = load(TIGER_PATH) as FormData
	await _run()
	# O mixer de áudio encerra os efeitos em tempo real mesmo com --fixed-fps.
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(200)
	await get_tree().process_frame
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Combo de 3 golpes, cada um com a sua pose, e a animação dura o golpe.
	await _place(Vector2(200, FLOOR_Y))
	_check(_forms.switch_to(_tiger), "troca para a Forma Tigre")
	await _frames(4)
	_check(_melee.get_combo() == _tiger.melee_combo, "na Forma Tigre o combo é o das garras")
	_check(_tiger.melee_combo.size() == 3, "o combo tem 3 golpes")
	var frames: SpriteFrames = _tiger.sprite_frames
	for attack: MeleeAttackData in _tiger.melee_combo + [_tiger.melee_air_attack]:
		var name: StringName = attack.animation
		_check(frames.has_animation(name), "a Forma Tigre tem a pose %s" % name)
		var length: float = frames.get_frame_count(name) / frames.get_animation_speed(name)
		_check(absf(length - attack.duration) < 0.02,
			"a animação %s dura o golpe inteiro (%.2f s x %.2f s)" % [name, length, attack.duration])
		_check(attack.startup_time >= 6.0 / 60.0,
			"%s tem preparação legível (%.2f s)" % [name, attack.startup_time])

	# 2. Combo emendado: pose e dano de cada golpe; o X final bate mais.
	var start_frame: int = Engine.get_physics_frames()
	await _tap(&"melee")
	for step: int in _tiger.melee_combo.size():
		var attack: MeleeAttackData = _tiger.melee_combo[step]
		for tick in 30:
			if _melee.get_combo_index() == step and _melee.hitbox.active:
				break
			await _frames(1)
		_check(_sprite.animation == attack.animation,
			"golpe %d usa a pose %s (%s)" % [step + 1, attack.animation, _sprite.animation])
		_check(_melee.hitbox.active and _melee.hitbox.damage == attack.damage,
			"golpe %d tira %d de vida" % [step + 1, attack.damage])
	while _melee.is_swinging():
		await _frames(1)
	var combo_time: float = (Engine.get_physics_frames() - start_frame) / 60.0
	_check(combo_time >= COMBO_TIME_RANGE.x and combo_time <= COMBO_TIME_RANGE.y,
		"o combo inteiro leva %.2f s (entre %.1f e %.1f)" % [combo_time, COMBO_TIME_RANGE.x, COMBO_TIME_RANGE.y])
	var final_hit: MeleeAttackData = _tiger.melee_combo[2]
	_check(final_hit.damage > _tiger.melee_combo[0].damage, "o X final tira mais vida")
	_check(final_hit.step_speed > 0.0 and _player.position.x > 238.0, "o combo avança até a finalização")
	await _frames(30)

	# 3. Garras longas: alcance maior que as antigas. A área de dano segue as
	#    garras (os golpes 1 e 2 cortam perto do corpo e não chegam a 82 px;
	#    o X com o avanço chega).
	var target_health: HealthComponent = await _spawn_target()
	await _tap(&"melee")
	while _melee.is_swinging() and _melee.get_combo_index() < 2:
		await _frames(1)
	_check(target_health.current_health == target_health.max_health,
		"os cortes iniciais não acertam o alvo a %.0f px" % TARGET_DISTANCE)
	await _frames(52)
	_check(target_health.current_health == target_health.max_health - final_hit.damage,
		"o passo final alcança o alvo a %.0f px uma única vez" % TARGET_DISTANCE)
	await _frames(30)

	# 4. Trocar de Forma no meio do combo cancela o golpe.
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"melee")
	await _frames(4)
	_check(_melee.is_swinging(), "golpe começou")
	_check(_forms.switch_to(_base_form), "troca de Forma no meio do golpe")
	await _frames(2)
	_check(not _melee.is_swinging() and _melee.get_combo_index() == -1,
		"trocar de Forma cancela o combo")
	_check(not _melee.hitbox.active, "e desliga a área de dano")
	_check(_forms.switch_to(_tiger), "volta para a Forma Tigre")
	await _frames(20)

	# 5. No ar: corte em X à frente do corpo.
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"jump")
	await _frames(4)
	await _tap(&"melee")
	_check(_sprite.animation == &"claw_air", "no ar usa o corte em X (%s)" % _sprite.animation)
	var air: MeleeAttackData = _tiger.melee_air_attack
	var min_x: float = INF
	var max_x: float = -INF
	for i: int in ceili((air.startup_time + air.active_time) * 60.0):
		await _frames(1)
		if _melee.hitbox.active:
			min_x = minf(min_x, _melee.hitbox.position.x)
			max_x = maxf(max_x, _melee.hitbox.position.x)
	_check(_melee.hitbox.damage == air.damage, "o X tira %d de vida" % air.damage)
	_check(min_x >= 32.0 and max_x >= 40.0 and max_x + air.hitbox_size.x / 2.0 >= 64.0,
		"o X acompanha as garras à frente do herói (x de %.0f a %.0f)" % [min_x, max_x])
	await _wait_ground()
	await _frames(20)


## Alvo parado (vida + hurtbox) na frente do herói, sem invencibilidade.
func _spawn_target() -> HealthComponent:
	await _place(Vector2(200, FLOOR_Y))
	var target := Node2D.new()
	target.position = Vector2(200.0 + TARGET_DISTANCE, FLOOR_Y - TARGET_SIZE.y / 2.0 - 10.0)
	var health := HealthComponent.new()
	health.max_health = 20
	health.invincibility_time = 0.0
	target.add_child(health)
	var hurtbox := HurtboxComponent.new()
	hurtbox.health = health
	hurtbox.collision_layer = ENEMY_HURTBOX_LAYER
	hurtbox.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = TARGET_SIZE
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
