extends Node

## Teste automático das poses e efeitos de ataque do herói (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_hero_attacks.tscn
## Confere: pose de tiro parado/correndo/no ar/na parede, tiro saindo da boca
## do canhão, clarão, faísca ao bater na parede, pisca da carga e golpe com
## a pose e o arco da lâmina; no ar, o mortal para a frente (círculo de corte
## que acerta atrás, embaixo e em cima, sem travar o movimento).

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const FLOOR_Y: float = 300.0
## Chão comprido, parede à esquerda (x < 0) e parede à direita (x > 900).
const BLOCKS: Array[Rect2] = [
	Rect2(0, 300, 900, 40),
	Rect2(-40, -600, 40, 1240),
	Rect2(900, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dash", &"shoot", &"melee"]
## Camada 7 (enemy_hurtbox): onde o golpe do herói procura alvos.
const ENEMY_HURTBOX_LAYER: int = 64

var _failures: int = 0
var _player: Player
var _sprite: AnimatedSprite2D


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(200, FLOOR_Y)
	add_child(_player)
	_sprite = _player.get_node("Sprite") as AnimatedSprite2D
	await _frames(10)
	await _check_stride()
	await _run()
	TestExit.finish(get_tree(), _failures)


## Mede a pose e a sola da arte importada. Uma animação no FPS correto
## também patina se o desenho do pé não recuar durante o contato.
func _check_stride() -> void:
	var form := _player.form
	var count := form.sprite_frames.get_frame_count(&"run")
	var valid := form.run_cycle_distance > 0.0 and count == 32 \
			and form.sprite_frames.get_frame_count(&"shoot_run") == count
	_check(valid, "a Base usa passada por distância em 32 poses com e sem tiro")
	if not valid:
		return
	for anim in [&"run", &"shoot_run"]:
		var first := form.sprite_frames.get_frame_texture(anim, 0) as AtlasTexture
		var sheet := first.atlas.get_image()
		var drift := 0.0
		for foot in [0, count >> 1]:
			var anchor := 0.0
			# O pé fica apoiado nos primeiros 27,5% do ciclo.
			for i in range(ceili(count * 0.275)):
				var tex := form.sprite_frames.get_frame_texture(anim, foot + i) as AtlasTexture
				var sole := _sole_center(sheet, tex) / form.sprite_density
				var world := sole + i * form.run_cycle_distance / count
				if i == 0:
					anchor = world
				drift = maxf(drift, absf(world - anchor))
		_check(drift < 0.6, "%s: desvio da sola nas poses %.2f px" % [anim, drift])

	for direction in [1, -1]:
		await _place(Vector2(440, FLOOR_Y))
		var start := _player.position.x
		Input.action_press(&"move_right" if direction == 1 else &"move_left")
		var error := 0.0
		for tick in 86:
			if tick == 16: Input.action_press(&"shoot")
			if tick == 18: Input.action_release(&"shoot")
			await _frames(1)
			var travel := absf(_player.position.x - start)
			var phase := (_sprite.frame + _sprite.frame_progress) / count
			var cycles := travel / form.run_cycle_distance - phase
			error = maxf(error, absf(cycles - roundf(cycles)))
		_check(error < 0.001, "passada segue o deslocamento ao atirar e voltar, sentido %d" % direction)

	await _place(Vector2(870, FLOOR_Y))
	Input.action_press(&"move_right")
	await _frames(18)
	var stopped := _sprite.frame + _sprite.frame_progress
	await _frames(12)
	_check(_player.is_on_wall() and _sprite.animation == &"run" \
			and is_equal_approx(stopped, _sprite.frame + _sprite.frame_progress),
			"sem deslocamento as pernas não continuam correndo")
	Input.action_release(&"move_right")


func _sole_center(sheet: Image, tex: AtlasTexture) -> float:
	var area := Rect2i(tex.region)
	# Linha opaca próxima ao chão, sem o contorno suavizado do atlas.
	var y := 128 * _player.form.sprite_density - 2 - int(tex.margin.position.y) + area.position.y
	var left := area.end.x
	var right := area.position.x - 1
	if y >= area.position.y and y < area.end.y:
		for x in range(area.position.x, area.end.x):
			if sheet.get_pixel(x,y).a > 0.7:
				left = mini(left,x)
				right = x
	if right < left:
		_check(false, "sola em contato com o piso")
	return (left + right) * 0.5 - area.position.x + tex.margin.position.x


func _run() -> void:
	var form: FormData = _player.form

	# 1. Tiro parado: pose "shoot", tiro nasce na boca do canhão, clarão aparece.
	await _place(Vector2(200, FLOOR_Y))
	Input.action_press(&"shoot")
	await _frames(2)
	var shot: Projectile = _find_shot()
	_check(shot != null, "apertar tiro cria um tiro")
	if shot:
		var expected: Vector2 = _player.global_position + form.muzzle_offsets[&"shoot"]
		_check(shot.global_position.distance_to(expected) <= shot.speed / 60.0 * 2.0 + 1.0,
			"tiro sai da boca do canhão (%s, esperado %s)" % [shot.global_position, expected])
	await _frames(1)
	_check(_sprite.animation == &"shoot", "parado atirando usa a pose shoot (%s)" % _sprite.animation)
	_check(_player.get_node("Buster").get_children().any(func(n: Node) -> bool:
		return n is AuroraPlasma and n.phase == AuroraPlasma.Phase.FLASH),
		"clarão aparece na boca do canhão")
	Input.action_release(&"shoot")
	await _frames(int(_player.shoot_pose_time * 60.0) + 4)
	_check(_sprite.animation == &"idle", "a pose de tiro some depois de um tempo (%s)" % _sprite.animation)

	# 2. Tiro bate na parede da direita e deixa uma faísca.
	await _place(Vector2(820, FLOOR_Y))
	await _tap(&"shoot")
	var spark_seen: bool = false
	for i: int in 30:
		await _frames(1)
		if get_children().any(func(n: Node) -> bool:
			return n is AuroraPlasma and n.phase == AuroraPlasma.Phase.IMPACT):
			spark_seen = true
			break
	_check(spark_seen, "tiro que bate na parede deixa uma faísca")

	# 3. Correndo: pose shoot_run e o passo continua (mesmo quadro).
	await _place(Vector2(200, FLOOR_Y))
	Input.action_press(&"move_right")
	await _frames(12)
	var run_frame: int = _sprite.frame
	var cycle := _sprite.sprite_frames.get_frame_count(&"run")
	var cadence := _sprite.sprite_frames.get_animation_speed(&"run")
	await _tap(&"shoot")
	_check(_sprite.animation == &"shoot_run", "correndo atirando usa shoot_run (%s)" % _sprite.animation)
	# _tap dura três passos de física. O avanço depende da distância coberta nesse intervalo.
	var advance := posmod(_sprite.frame - run_frame, cycle)
	_check(advance <= ceili(3.0 * cadence / Engine.physics_ticks_per_second)
		and _sprite.sprite_frames.get_frame_count(&"shoot_run") == cycle
		and is_equal_approx(cadence, _sprite.sprite_frames.get_animation_speed(&"shoot_run")),
		"a corrida atirando continua no mesmo passo (%d → %d)" % [run_frame, _sprite.frame])
	Input.action_release(&"move_right")

	# 4. No ar: shoot_air.
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"jump")
	await _frames(4)
	await _tap(&"shoot")
	_check(_sprite.animation == &"shoot_air", "no ar atirando usa shoot_air (%s)" % _sprite.animation)
	await _wait_ground()

	# 5. Na parede: shoot_wall e o tiro vai para longe da parede.
	await _place(Vector2(30, FLOOR_Y))
	Input.action_press(&"jump")
	Input.action_press(&"move_left")
	for i: int in 40:
		await _frames(1)
		if _state() == &"WallSlide":
			break
	Input.action_release(&"jump")
	_check(_state() == &"WallSlide", "chegou ao deslize na parede")
	await _tap(&"shoot")
	var wall_shot: Projectile = _find_shot()
	_check(_sprite.animation == &"shoot_wall", "na parede atirando usa shoot_wall (%s)" % _sprite.animation)
	_check(wall_shot != null and wall_shot.direction == 1, "na parede o tiro vai para longe dela")
	Input.action_release(&"move_left")
	await _wait_ground()

	# 6. A energia migra para a boca do canhão sem tingir o corpo.
	await _place(Vector2(200, FLOOR_Y))
	Input.action_press(&"shoot")
	var buster: BusterComponent = _player.get_node("Buster") as BusterComponent
	var tinted: bool = false
	var levels: Array[int] = []
	var aligned := true
	for i: int in int(buster.charge_level_2_time * 60.0) + 10:
		await _frames(1)
		if _sprite.self_modulate != Color.WHITE:
			tinted = true
		for effect: Node in buster.get_children():
			if effect is AuroraPlasma and effect.phase == AuroraPlasma.Phase.CHARGE and effect.visible:
				if not levels.has(effect.level):
					levels.append(effect.level)
				aligned = aligned and effect.position == form.muzzle_offsets[&"shoot"] and _sprite.animation == &"shoot"
	_check(not tinted and levels == [0, 1, 2] and aligned, "carga em três estágios no emissor com o braço erguido")
	Input.action_release(&"shoot")
	await _frames(2)
	var charged := _find_shot()
	_check(charged != null and charged.pierce and charged.hitbox.damage == 4 and _sprite.skew < 0,
			"disparo máximo perfura, dá 4 de dano e recua sem deslocar o herói")
	_check(not buster.holding_cannon() and not buster.get_children().any(func(n: Node) -> bool:
		return n is AuroraPlasma and n.phase == AuroraPlasma.Phase.CHARGE and n.visible),
		"soltar o tiro encerra a carga")

	# 7. Combo no chão: 3 golpes encadeados, cada um com sua pose e arco.
	await _place(Vector2(200, FLOOR_Y))
	var melee: MeleeComponent = _player.get_node("Melee") as MeleeComponent
	var combo_animations: Array[StringName] = [&"slash_1", &"slash_2", &"slash_3"]
	for step: int in combo_animations.size():
		await _tap(&"melee")
		_check(_sprite.animation == combo_animations[step],
			"golpe %d do combo usa %s (%s)" % [step + 1, combo_animations[step], _sprite.animation])
		await _frames(4)
		var attack: MeleeAttackData = melee.get_combo()[step]
		# golpes com arco separado: o arco aparece (os outros têm o rastro no sprite)
		if attack.effect_scene:
			_check(melee.get_children().any(func(n: Node) -> bool: return n is OneShotEffect),
				"golpe %d mostra o arco da lâmina" % (step + 1))
		# espera o corte acabar para poder encadear
		await _frames(int((attack.startup_time + attack.active_time) * 60.0))
	# Alcance do corte final.
	var finisher: MeleeAttackData = melee.get_combo()[2]
	var reach: float = finisher.hitbox_offset.x + finisher.hitbox_size.x / 2.0
	_check(reach >= 60.0, "corte final alcança %.0f px à frente" % reach)
	await _frames(int(finisher.duration * 60.0) + 10)
	_check(_sprite.animation == &"idle", "depois do combo volta ao idle (%s)" % _sprite.animation)

	# 8. Sem apertar de novo, o combo recomeça do primeiro golpe.
	await _place(Vector2(200, FLOOR_Y))
	await _tap(&"melee")
	var first: MeleeAttackData = melee.get_combo()[0]
	await _frames(int((first.duration + first.combo_window) * 60.0) + 6)
	await _tap(&"melee")
	_check(_sprite.animation == &"slash_1", "depois de uma pausa o combo recomeça (%s)" % _sprite.animation)
	await _frames(30)

	# 9. Golpe no chão segura o herói: segurando para a direita, quase não anda.
	await _place(Vector2(200, FLOOR_Y))
	Input.action_press(&"move_right")
	await _frames(6)
	var x_before: float = _player.global_position.x
	await _tap(&"melee")
	await _frames(10)
	var moved: float = _player.global_position.x - x_before
	var free_run: float = form.run_speed * 13.0 / 60.0
	_check(moved < free_run * 0.6, "golpe no chão segura o herói (andou %.0f px, correndo seria %.0f)" % [moved, free_run])
	Input.action_release(&"move_right")
	await _frames(30)

	# 9b. Depois do corte, apertar outra direção cancela o fim do golpe.
	await _place(Vector2(400, FLOOR_Y))
	await _tap(&"melee")
	var cut: MeleeAttackData = melee.get_combo()[0]
	await _frames(int((cut.startup_time + cut.active_time) * 60.0) + 2)
	Input.action_press(&"move_left")
	await _frames(3)
	_check(_sprite.animation != &"slash_1" and not melee.is_swinging(),
		"direção nova depois do corte solta o herói (%s)" % _sprite.animation)
	var x_turn: float = _player.global_position.x
	await _frames(6)
	_check(_player.global_position.x < x_turn - 4.0, "depois de cancelar, o herói já anda")
	Input.action_release(&"move_left")
	await _frames(30)

	# 10. No ar: mortal para a frente com a lâmina (círculo de corte).
	var air: MeleeAttackData = melee.air_attack
	var frames: SpriteFrames = _sprite.sprite_frames
	var flip_frames: int = frames.get_frame_count(&"slash_air")
	_check(flip_frames >= 8 and not frames.get_animation_loop(&"slash_air"),
		"o mortal tem %d quadros e não repete" % flip_frames)
	var flip_time: float = flip_frames / frames.get_animation_speed(&"slash_air")
	_check(absf(flip_time - air.duration) < 0.02,
		"o mortal dura o golpe inteiro (%.3f x %.3f s)" % [flip_time, air.duration])
	# Alvos presos ao herói (andam com ele): atrás, embaixo e em cima.
	# Sem hit-stop aqui: o congelamento de cada acerto atrasaria o giro e o
	# teste mede só a geometria do corte.
	_player.hit_stop_enabled = false
	await _place(Vector2(400, FLOOR_Y))
	var behind: HealthComponent = _spawn_target(Vector2(-40, -30), Vector2(12, 24))
	var below: HealthComponent = _spawn_target(Vector2(0, 14), Vector2(16, 12))
	var above: HealthComponent = _spawn_target(Vector2(0, -78), Vector2(16, 12))
	await _frames(2)
	await _tap(&"jump")
	await _frames(2)
	Input.action_press(&"move_right")
	var x_flip: float = _player.global_position.x
	await _tap(&"melee")
	_check(_sprite.animation == &"slash_air", "golpe no ar usa o mortal (%s)" % _sprite.animation)
	_check(melee.hitbox.damage == air.damage, "o mortal tira %d de vida" % air.damage)
	var flip_steps: int = int(air.active_time * 60.0)
	await _frames(flip_steps)
	var moved_air: float = _player.global_position.x - x_flip
	var free_air: float = form.run_speed * (flip_steps + 3) / 60.0
	_check(moved_air > free_air * 0.7,
		"o mortal não trava o movimento no ar (andou %.0f px, livre seria %.0f)" % [moved_air, free_air])
	Input.action_release(&"move_right")
	_check(behind.current_health < behind.max_health, "o mortal acerta quem está atrás do herói")
	_check(below.current_health < below.max_health, "o mortal acerta quem está embaixo do herói")
	_check(above.current_health < above.max_health, "o mortal acerta quem está em cima do herói")
	for target: HealthComponent in [behind, below, above]:
		target.get_parent().queue_free()
	_player.hit_stop_enabled = true
	await _wait_ground()
	await _frames(int(air.duration * 60.0))
	_check(_sprite.animation != &"slash_air", "depois do mortal sai da pose (%s)" % _sprite.animation)

	# 11. Forma Tigre: as garras laser no lugar da lâmina (combo da FormData):
	#     garra descendo, garra subindo e o X com as duas mãos.
	var forms: FormComponent = _player.get_node("FormComponent") as FormComponent
	var tiger: FormData = load("res://data/forms/tiger_form.tres") as FormData
	await _place(Vector2(200, FLOOR_Y))
	_check(forms.switch_to(tiger), "troca para a Forma Tigre")
	await _frames(4)
	_check(melee.get_combo() == tiger.melee_combo, "na Forma Tigre o combo é o das garras")
	# Um só toque aciona os três ataques. Cada troca precisa ocorrer uma vez.
	var claw_animations: Array[StringName] = []
	var record := func(clip: StringName, _duration: float) -> void: claw_animations.append(clip)
	melee.swung.connect(record)
	await _tap(&"melee")
	for step: int in tiger.melee_combo.size():
		var claw: MeleeAttackData = tiger.melee_combo[step]
		for tick in 36:
			if melee.get_combo_index() == step and melee.hitbox.active:
				break
			await _frames(1)
		_check(_sprite.animation == claw.animation,
			"garra %d usa %s (%s)" % [step + 1, claw.animation, _sprite.animation])
		_check(melee.hitbox.active and melee.hitbox.damage == claw.damage,
			"garra %d tira %d de vida" % [step + 1, claw.damage])
	await _frames(40)
	melee.swung.disconnect(record)
	_check(claw_animations == [&"claw_1", &"claw_2", &"claw_3"], "um toque, três ataques na ordem")
	await _tap(&"jump")
	await _frames(4)
	await _tap(&"melee")
	await _frames(ceili(tiger.melee_air_attack.startup_time * 60.0) + 1)
	_check(melee.is_swinging() and melee.hitbox.damage == tiger.melee_air_attack.damage,
		"no ar a Forma Tigre cruza as garras em X")
	await _wait_ground()
	await _frames(20)
	_check(forms.switch_to(form), "volta para a Forma base")
	await _frames(4)
	await _tap(&"melee")
	_check(_sprite.animation == &"slash_1", "na Forma base volta a lâmina (%s)" % _sprite.animation)
	await _frames(30)


## Alvo (vida + hurtbox) preso ao herói em `offset` (dos pés, olhando para
## a direita), sem invencibilidade: anda junto com ele no pulo.
func _spawn_target(offset: Vector2, size: Vector2) -> HealthComponent:
	var target := Node2D.new()
	target.position = offset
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
	rect.size = size
	shape.shape = rect
	hurtbox.add_child(shape)
	target.add_child(hurtbox)
	_player.add_child(target)
	return health


func _find_shot() -> Projectile:
	var newest: Projectile = null
	for node: Node in _player.get_parent().get_children():
		if node is Projectile:
			newest = node as Projectile
	return newest


func _place(position: Vector2) -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for node: Node in get_children():
		if node is Projectile:
			node.queue_free()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(25)


func _wait_ground() -> void:
	for i: int in 300:
		if _player.is_on_floor():
			return
		await _frames(1)


func _state() -> StringName:
	return _player.get_node("StateMachine").current_state.name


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
