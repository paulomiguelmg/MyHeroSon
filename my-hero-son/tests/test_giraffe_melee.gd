extends Node

## Teste automático do "pescoço chicote" da Forma Girafa (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_giraffe_melee.tscn
## Confere: combo de 3 com pose própria (neck_1, neck_2, neck_3), dano de
## cada golpe, área de dano seguindo o pescoço, alcance maior que a lâmina
## (um alvo longe que a lâmina não alcança e o pescoço alcança), troca de
## Forma cancelando o combo e o giro do pescoço no ar.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const GIRAFFE_PATH: String = "res://data/forms/giraffe_form.tres"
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
const TARGET_DISTANCE: float = 80.0
const TARGET_SIZE: Vector2 = Vector2(8, 60)

var _failures: int = 0
var _player: Player
var _sprite: AnimatedSprite2D
var _melee: MeleeComponent
var _forms: FormComponent
var _base_form: FormData
var _giraffe: FormData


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
	_giraffe = load(GIRAFFE_PATH) as FormData
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. A Forma Girafa traz o próprio combo e o próprio golpe no ar.
	await _place(Vector2(200, FLOOR_Y))
	_check(_forms.switch_to(_giraffe), "troca para a Forma Girafa")
	await _frames(4)
	_check(_melee.get_combo() == _giraffe.melee_combo, "na Forma Girafa o combo é o do pescoço")
	_check(_giraffe.melee_combo.size() == 3, "o combo tem 3 golpes")
	_check(_melee.get_air_attack() == _giraffe.melee_air_attack, "no ar vale o giro do pescoço")
	var frames: SpriteFrames = _giraffe.sprite_frames
	for attack: MeleeAttackData in _giraffe.melee_combo + [_giraffe.melee_air_attack]:
		_check(frames.has_animation(attack.animation),
			"a Forma Girafa tem a pose %s" % attack.animation)

	# 2. Combo: cada golpe com a sua pose e o seu dano; a cabeçada bate mais.
	var animations: Array[StringName] = [&"neck_1", &"neck_2", &"neck_3"]
	for step: int in animations.size():
		await _tap(&"melee")
		_check(_sprite.animation == animations[step],
			"golpe %d usa a pose %s (%s)" % [step + 1, animations[step], _sprite.animation])
		var attack: MeleeAttackData = _giraffe.melee_combo[step]
		await _frames(ceili(attack.startup_time * 60.0) + 1)
		_check(_melee.hitbox.active and _melee.hitbox.damage == attack.damage,
			"golpe %d tira %d de vida" % [step + 1, attack.damage])
		var start_position: Vector2 = _melee.hitbox.position
		await _frames(int(attack.active_time * 60.0) - 2)
		if step < 2:
			_check(_melee.hitbox.position.distance_to(start_position) > 8.0,
				"golpe %d: a área de dano segue o pescoço (%s -> %s)"
				% [step + 1, start_position, _melee.hitbox.position])
	var final_hit: MeleeAttackData = _giraffe.melee_combo[2]
	_check(final_hit.damage > _giraffe.melee_combo[0].damage, "a cabeçada final tira mais vida")
	_check(final_hit.step_speed > _giraffe.melee_combo[0].step_speed, "a cabeçada tem passo à frente")
	await _frames(60)

	# 3. Mais lento e de alcance maior que a lâmina.
	var blade: Array[MeleeAttackData] = _melee.ground_combo
	_check(_max_reach(_giraffe.melee_combo) > _max_reach(blade) + 10.0,
		"o pescoço alcança mais longe que a lâmina (%.0f x %.0f px)"
		% [_max_reach(_giraffe.melee_combo), _max_reach(blade)])
	_check(_giraffe.melee_combo[0].startup_time > blade[0].startup_time,
		"o chicote demora mais para bater que a lâmina")
	# Um alvo longe: a lâmina não chega, o pescoço chega.
	_check(_forms.switch_to(_base_form), "volta para a Forma base")
	await _frames(4)
	var target_health: HealthComponent = await _spawn_target()
	await _tap(&"melee")
	await _frames(30)
	_check(target_health.current_health == target_health.max_health,
		"a lâmina não alcança o alvo a %.0f px" % TARGET_DISTANCE)
	await _frames(30)
	_check(_forms.switch_to(_giraffe), "troca de novo para a Girafa")
	await _frames(4)
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"melee")
	await _frames(30)
	_check(target_health.current_health == target_health.max_health - _giraffe.melee_combo[0].damage,
		"o chicote do pescoço alcança o alvo (vida %d)" % target_health.current_health)
	await _frames(60)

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
	_check(_forms.switch_to(_giraffe), "volta para a Girafa")
	await _frames(20)

	# 5. No ar: o pescoço dá uma volta inteira (acerta na frente e atrás).
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"jump")
	await _frames(4)
	await _tap(&"melee")
	_check(_sprite.animation == &"neck_air", "no ar usa o giro do pescoço (%s)" % _sprite.animation)
	var air: MeleeAttackData = _giraffe.melee_air_attack
	var min_x: float = INF
	var max_x: float = -INF
	for i: int in int(air.active_time * 60.0):
		await _frames(1)
		if _melee.hitbox.active:
			min_x = minf(min_x, _melee.hitbox.position.x)
			max_x = maxf(max_x, _melee.hitbox.position.x)
	_check(_melee.hitbox.damage == air.damage, "o giro tira %d de vida" % air.damage)
	_check(min_x < -20.0 and max_x > 20.0,
		"o giro passa na frente e atrás do herói (x de %.0f a %.0f)" % [min_x, max_x])
	await _wait_ground()
	await _frames(20)


## Alcance para a frente (px dos pés) da área de dano de um combo.
func _max_reach(combo: Array[MeleeAttackData]) -> float:
	var reach: float = 0.0
	for attack: MeleeAttackData in combo:
		var points: PackedVector2Array = attack.hitbox_path
		if points.is_empty():
			points = PackedVector2Array([attack.hitbox_offset])
		for point: Vector2 in points:
			reach = maxf(reach, point.x + attack.hitbox_size.x / 2.0)
	return reach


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
