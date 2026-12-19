extends Node

## Teste automático dos socos da Forma Rinoceronte (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_rhino_melee.tscn
## Confere: combo de 3 socos pesados com pose própria (punch_1 direto,
## punch_2 gancho, punch_3 soco no chão) e animação do tamanho do golpe,
## dano de cada golpe (o final bate mais), ritmo lento, área de dano
## seguindo o punho (`hitbox_path`), o soco no chão solta uma onda curta
## para cada lado (com tremor) que acerta quem está atrás, troca de Forma
## cancela o combo e a pancada no chão (golpe no ar): ergue os punhos parado
## no ar, cai na vertical, acerta quem está embaixo sem quicar, continua
## caindo de qualquer altura e, no chão, bate forte (dano no impacto em quem
## está ao lado, ondas maiores para os dois lados, tremor forte) e trava o
## herói o tempo da recuperação (não anda, não pula, não atira).

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const RHINO_PATH: String = "res://data/forms/rhino_form.tres"
const FLOOR_Y: float = 300.0
const BLOCKS: Array[Rect2] = [
	Rect2(-200, 300, 1400, 40),
	Rect2(-240, -600, 40, 1240),
	Rect2(1200, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dash", &"shoot", &"melee", &"special"]
## Camada `enemy_hurtbox` (7): onde o golpe do herói procura alvos.
const ENEMY_HURTBOX_LAYER: int = 64
## Ritmo aceito para o combo inteiro emendado (s): mais lento que as outras Formas.
const COMBO_TIME_RANGE: Vector2 = Vector2(1.3, 2.2)
## Altura (acima do chão) de onde a pancada começa.
const DIVE_HEIGHT: float = 140.0
## Pancada de bem alto: a queda dura mais que a animação (continua caindo).
const HIGH_DIVE_HEIGHT: float = 280.0
## Pancada que começa quase no chão (ainda bate).
const LOW_DIVE_HEIGHT: float = 14.0
## Tremor mínimo do impacto da pancada (força).
const SLAM_MIN_SHAKE: float = 6.0

var _failures: int = 0
var _player: Player
var _sprite: AnimatedSprite2D
var _melee: MeleeComponent
var _forms: FormComponent
var _base_form: FormData
var _rhino: FormData
var _shakes: int = 0
var _strongest_shake: float = 0.0


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(400, FLOOR_Y)
	add_child(_player)
	_sprite = _player.get_node("Sprite") as AnimatedSprite2D
	_melee = _player.get_node("Melee") as MeleeComponent
	_forms = _player.get_node("FormComponent") as FormComponent
	EventBus.screen_shake_requested.connect(_on_shake)
	await _frames(10)
	_base_form = _player.form
	_rhino = load(RHINO_PATH) as FormData
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Combo de 3 socos, cada um com a sua pose, e a animação dura o golpe.
	await _place(Vector2(400, FLOOR_Y))
	_check(_forms.switch_to(_rhino), "troca para a Forma Rinoceronte")
	await _frames(4)
	_check(_melee.get_combo() == _rhino.melee_combo, "na Forma Rinoceronte o combo é o dos socos")
	_check(_melee.get_air_attack() == _rhino.melee_air_attack, "no ar o golpe é a pancada no chão")
	_check(_rhino.melee_combo.size() == 3, "o combo tem 3 golpes")
	var frames: SpriteFrames = _rhino.sprite_frames
	for attack: MeleeAttackData in _rhino.melee_combo + [_rhino.melee_air_attack]:
		var name: StringName = attack.animation
		_check(frames.has_animation(name), "a Forma Rinoceronte tem a pose %s" % name)
		var length: float = frames.get_frame_count(name) / frames.get_animation_speed(name)
		_check(absf(length - attack.duration) < 0.02,
			"a animação %s dura o golpe inteiro (%.2f s x %.2f s)" % [name, length, attack.duration])
		_check(attack.startup_time >= 0.12, "%s tem preparação legível (%.2f s)" % [name, attack.startup_time])
	for attack: MeleeAttackData in _rhino.melee_combo:
		_check(attack.hitbox_path.size() >= 2, "a área de dano de %s segue o punho" % attack.animation)
		_check(attack.effect_scene != null, "%s tem impacto laranja" % attack.animation)
	var slam: MeleeAttackData = _rhino.melee_combo[2]
	_check(slam.ground_wave_scene != null, "o soco no chão solta uma onda")
	var pound: MeleeAttackData = _rhino.melee_air_attack.landing_attack
	_check(pound != null and frames.has_animation(pound.animation), "a pancada tem o golpe de impacto com pose própria")
	var pound_length: float = frames.get_frame_count(pound.animation) / frames.get_animation_speed(pound.animation)
	_check(absf(pound_length - pound.duration) < 0.02,
		"a animação do impacto dura a recuperação (%.2f s x %.2f s)" % [pound_length, pound.duration])
	_check(pound.locks_hero and pound.duration >= 0.9, "o impacto trava o herói por ~1 s (%.2f s)" % pound.duration)
	_check(pound.damage > slam.damage, "o impacto da pancada tira mais que o soco no chão (%d)" % pound.damage)
	_check(pound.ground_wave_scene != null and pound.ground_wave_scene != slam.ground_wave_scene,
		"a pancada solta ondas próprias (maiores)")

	# 2. Combo emendado: pose e dano de cada golpe; o final bate mais.
	var start_frame: int = Engine.get_physics_frames()
	for step: int in _rhino.melee_combo.size():
		var attack: MeleeAttackData = _rhino.melee_combo[step]
		await _tap(&"melee")
		_check(_sprite.animation == attack.animation,
			"soco %d usa a pose %s (%s)" % [step + 1, attack.animation, _sprite.animation])
		await _frames(ceili(attack.startup_time * 60.0))
		_check(_melee.hitbox.active and _melee.hitbox.damage == attack.damage,
			"soco %d tira %d de vida" % [step + 1, attack.damage])
		await _frames(maxi(int(attack.active_time * 60.0) - 3, 1))
	while _melee.is_swinging():
		await _frames(1)
	var combo_time: float = (Engine.get_physics_frames() - start_frame) / 60.0
	_check(combo_time >= COMBO_TIME_RANGE.x and combo_time <= COMBO_TIME_RANGE.y,
		"o combo inteiro é pesado: leva %.2f s (entre %.1f e %.1f)" % [combo_time, COMBO_TIME_RANGE.x, COMBO_TIME_RANGE.y])
	_check(slam.damage > _rhino.melee_combo[0].damage, "o soco no chão tira mais vida")
	_check(_waves().is_empty(), "as ondas do soco no chão somem depois de um tempo")
	await _frames(30)

	# 3. Os socos acertam um alvo na frente (dano somado do combo).
	var target_health: HealthComponent = await _spawn_target(Vector2(430.0, FLOOR_Y - 35.0), Vector2(14, 70))
	for step: int in _rhino.melee_combo.size():
		await _tap(&"melee")
		await _frames(ceili((_rhino.melee_combo[step].startup_time + _rhino.melee_combo[step].active_time) * 60.0))
	await _frames(60)
	var combo_damage: int = 0
	for attack: MeleeAttackData in _rhino.melee_combo:
		combo_damage += attack.damage
	var taken: int = target_health.max_health - target_health.current_health
	# A onda do soco no chão também pode acertar quem está colado na frente.
	_check(taken >= combo_damage, "os 3 socos acertam o alvo na frente (%d de pelo menos %d)" % [taken, combo_damage])
	target_health.get_parent().queue_free()
	await _frames(10)

	# 4. Soco no chão: uma onda para cada lado, com tremor; acerta atrás.
	await _place(Vector2(400, FLOOR_Y))
	var behind: HealthComponent = await _spawn_target(Vector2(330.0, FLOOR_Y - 8.0), Vector2(12, 16))
	var ahead: HealthComponent = await _spawn_target(Vector2(480.0, FLOOR_Y - 8.0), Vector2(12, 16))
	await _tap(&"melee")
	await _frames(ceili(_rhino.melee_combo[0].startup_time * 60.0) + 8)
	await _tap(&"melee")
	await _frames(ceili(_rhino.melee_combo[1].startup_time * 60.0) + 8)
	var shakes_before: int = _shakes
	await _tap(&"melee")
	await _frames(ceili(slam.startup_time * 60.0) + 2)
	var waves: Array[Node] = _waves()
	_check(_sprite.animation == slam.animation, "o 3º golpe é o soco no chão (%s)" % _sprite.animation)
	_check(waves.size() == 2, "o soco no chão solta duas ondas (%d)" % waves.size())
	var directions: Array[int] = []
	for wave: Node in waves:
		directions.append((wave as Projectile).direction)
	_check(directions.has(1) and directions.has(-1), "uma onda para cada lado")
	_check(_shakes > shakes_before, "o soco no chão treme a tela")
	await _frames(40)
	_check(behind.current_health < behind.max_health, "a onda acerta quem está atrás do herói")
	_check(ahead.current_health < ahead.max_health, "a onda acerta quem está na frente, no chão")
	behind.get_parent().queue_free()
	ahead.get_parent().queue_free()
	await _frames(40)

	# 5. Trocar de Forma no meio do combo cancela o golpe.
	await _place(Vector2(400, FLOOR_Y))
	await _tap(&"melee")
	await _frames(4)
	_check(_melee.is_swinging(), "golpe começou")
	_check(_forms.switch_to(_base_form), "troca de Forma no meio do golpe")
	await _frames(2)
	_check(not _melee.is_swinging() and _melee.get_combo_index() == -1, "trocar de Forma cancela o combo")
	_check(not _melee.hitbox.active, "e desliga a área de dano")
	await _frames(20)
	_check(_forms.switch_to(_rhino), "volta para a Forma Rinoceronte")
	await _frames(20)

	# 6. Pancada no chão sem alvo: ergue os punhos parado no ar, cai na
	# vertical e, no chão, bate com ondas, tremor forte e recuperação travada.
	var air: MeleeAttackData = _rhino.melee_air_attack
	await _drop_from_air(Vector2(400, FLOOR_Y - DIVE_HEIGHT))
	var hang_y: float = _player.global_position.y
	await _tap(&"melee")
	_check(_sprite.animation == air.animation, "no ar usa a pancada (%s)" % _sprite.animation)
	_check(_melee.is_diving(), "o golpe no ar é um mergulho")
	_check(absf(_player.global_position.y - hang_y) < 4.0 and _player.velocity.is_zero_approx(),
		"na preparação fica parado no ar com os punhos erguidos")
	await _frames(ceili(air.air_hang_time * 60.0) + 1)
	_check(_player.velocity.y >= air.air_velocity.y - 1.0 and absf(_player.velocity.x) < 1.0,
		"depois cai rápido na vertical (%.0f, %.0f)" % [_player.velocity.x, _player.velocity.y])
	_strongest_shake = 0.0
	await _wait_landing()
	var pound_wave_path: String = pound.ground_wave_scene.resource_path
	_check(_player.is_on_floor() and _sprite.animation == pound.animation,
		"tocou o chão e bate com os punhos (%s)" % _sprite.animation)
	var land_frame: int = Engine.get_physics_frames()
	_check(_player.is_attack_locked(), "fica travado na recuperação")
	await _frames(2)
	var pound_waves: Array[Node] = _waves(pound_wave_path)
	_check(pound_waves.size() == 2, "a pancada solta duas ondas (%d)" % pound_waves.size())
	var pound_dirs: Array[int] = []
	for wave: Node in pound_waves:
		pound_dirs.append((wave as Projectile).direction)
	_check(pound_dirs.has(1) and pound_dirs.has(-1), "uma onda para cada lado")
	_check(_strongest_shake >= SLAM_MIN_SHAKE, "o impacto treme forte a tela (%.1f)" % _strongest_shake)
	# Travado: não anda, não pula, não atira.
	var locked_x: float = _player.global_position.x
	Input.action_press(&"move_right")
	await _frames(20)
	_check(absf(_player.global_position.x - locked_x) < 1.0, "travado: segurar a direção não anda")
	await _tap(&"jump")
	await _frames(4)
	_check(_player.is_on_floor() and _player.velocity.y >= 0.0, "travado: não pula")
	await _tap(&"shoot")
	await _frames(2)
	_check(_drills().is_empty(), "travado: não atira")
	_check(_sprite.animation == pound.animation, "continua na pose da recuperação")
	# Fim da recuperação: anda de novo (ainda segurando para a direita).
	for i: int in 120:
		if not _player.is_attack_locked():
			break
		await _frames(1)
	var locked_time: float = (Engine.get_physics_frames() - land_frame) / 60.0
	_check(locked_time >= pound.duration - 0.1 and locked_time <= pound.duration + 0.15,
		"fica travado ~ o tempo da recuperação (%.2f s)" % locked_time)
	var free_x: float = _player.global_position.x
	await _frames(15)
	_check(_player.global_position.x > free_x + 10.0, "depois da recuperação volta a andar")
	Input.action_release(&"move_right")
	await _frames(20)

	# 7. Impacto acerta quem está ao lado (no chão), com o dano alto.
	await _place(Vector2(400, FLOOR_Y))
	var beside: HealthComponent = await _spawn_target(Vector2(436.0, FLOOR_Y - 20.0), Vector2(14, 40))
	await _drop_from_air(Vector2(400, FLOOR_Y - DIVE_HEIGHT))
	await _tap(&"melee")
	await _wait_landing()
	await _frames(4)
	var beside_taken: int = beside.max_health - beside.current_health
	_check(beside_taken >= pound.damage, "o impacto acerta quem está ao lado (%d de pelo menos %d)" % [beside_taken, pound.damage])
	beside.get_parent().queue_free()
	await _wait_unlocked()

	# 8. Alvo embaixo: a descida acerta, não quica e o impacto bate de novo.
	await _place(Vector2(400, FLOOR_Y))
	target_health = await _spawn_target(Vector2(410.0, FLOOR_Y - 20.0), Vector2(40, 40))
	await _drop_from_air(Vector2(400, FLOOR_Y - DIVE_HEIGHT))
	await _tap(&"melee")
	var bounced: bool = false
	for i: int in 120:
		await _frames(1)
		if _player.velocity.y < 0.0:
			bounced = true
		if _player.is_on_floor():
			break
	await _frames(4)
	var below_taken: int = target_health.max_health - target_health.current_health
	_check(not bounced, "a pancada não quica: continua até o chão")
	_check(below_taken >= air.damage + pound.damage,
		"acerta na descida e no impacto (%d de pelo menos %d)" % [below_taken, air.damage + pound.damage])
	target_health.get_parent().queue_free()
	await _wait_unlocked()

	# 9. De bem alto continua caindo até o chão; perto do chão ainda bate.
	await _drop_from_air(Vector2(400, FLOOR_Y - HIGH_DIVE_HEIGHT))
	await _tap(&"melee")
	await _wait_landing()
	_check(_player.is_on_floor() and _sprite.animation == pound.animation,
		"de bem alto cai até o chão e bate (%s)" % _sprite.animation)
	await _wait_unlocked()
	await _drop_from_air(Vector2(400, FLOOR_Y - LOW_DIVE_HEIGHT))
	await _tap(&"melee")
	await _wait_landing()
	_check(_sprite.animation == pound.animation, "começando perto do chão ainda bate (%s)" % _sprite.animation)

	# 10. Tomar dano na recuperação solta o herói (como nos outros golpes).
	await _frames(6)
	_check(_player.is_attack_locked(), "está travado antes do dano")
	_player.get_health().take_damage(1, _player.global_position + Vector2(30, -20))
	await _frames(3)
	_check(not _player.is_attack_locked() and not _melee.is_swinging(), "tomar dano cancela a recuperação")
	await _wait_ground()


func _waves(path_end: String = "rhino_wave.tscn") -> Array[Node]:
	var found: Array[Node] = []
	for node: Node in get_children():
		if node is Projectile and not node.is_queued_for_deletion() \
				and node.scene_file_path.ends_with(path_end.get_file()):
			found.append(node)
	return found


func _drills() -> Array[Node]:
	var found: Array[Node] = []
	for node: Node in get_children():
		if node is Projectile and not node.is_queued_for_deletion() \
				and node.scene_file_path.ends_with("drill_shot.tscn"):
			found.append(node)
	return found


## Espera a pancada tocar o chão (o golpe de impacto começa).
func _wait_landing() -> void:
	for i: int in 240:
		if not _melee.is_diving():
			return
		await _frames(1)


## Espera a recuperação travada acabar.
func _wait_unlocked() -> void:
	for i: int in 180:
		if not _player.is_attack_locked():
			break
		await _frames(1)
	await _frames(10)


func _on_shake(strength: float, _duration: float) -> void:
	_shakes += 1
	_strongest_shake = maxf(_strongest_shake, strength)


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
