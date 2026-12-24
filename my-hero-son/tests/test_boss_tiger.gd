extends Node

## Teste automático da luta contra o Tigre (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_boss_tiger.tscn
## Mostra PASSOU/FALHOU de cada item e sai com código 1 se algo falhar.

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_tiger.tscn")
const INTRO_TIMEOUT_FRAMES: int = 300

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _boss: BossTiger


func _ready() -> void:
	GameState.save_path = "user://test_boss_tiger_%d.save" % OS.get_process_id()
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_boss = _arena.boss
	await _run()
	_arena.queue_free()
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(240)
	await get_tree().process_frame
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. A apresentação termina e a luta começa.
	var frames: int = 0
	var contact_in_intro: bool = false
	while _boss.get_node("StateMachine").current_state.name == &"Intro" and frames < INTRO_TIMEOUT_FRAMES:
		contact_in_intro = contact_in_intro or _boss.contact_hitbox.active
		await _frames(1)
		frames += 1
	_check(frames < INTRO_TIMEOUT_FRAMES, "o chefe sai da apresentação")
	var water := _arena.get_node("SanctuaryWater") as SanctuaryWater
	_check(water.playing and is_equal_approx(water.volume_linear, SanctuaryWater.DUEL_GAIN),
		"água baixa durante a luta do Tigre")
	_check(not contact_in_intro, "na apresentação, encostar no chefe não machuca")
	_check(_boss.contact_hitbox.active and _boss.contact_hitbox.damage == 0,
		"depois da apresentação o corpo fica ligado, mas encostar não machuca (dano 0)")
	_check(not _boss.health.invulnerable, "o chefe pode levar dano depois da apresentação")

	# Congela o chefe para os testes de ataque.
	_boss.set_physics_process(false)
	_boss.global_position = Vector2(300, 240)
	_boss.contact_hitbox.active = false

	await _check_platforms()

	# 2. Tiro normal acerta o chefe.
	_place_player(Vector2(200, 240), 1)
	var before: int = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(40)
	_check(_boss.health.current_health == before - 1, "tiro normal tira 1 de vida")

	# 3. Tiro carregado (nível 2) tira mais.
	before = _boss.health.current_health
	Input.action_press(&"shoot")
	await _frames(int(_player.get_node("Buster").charge_level_2_time * 60.0) + 10)
	Input.action_release(&"shoot")
	await _frames(40)
	_check(before - _boss.health.current_health >= 4, "tiro carregado tira 4 (+1 do tiro inicial)")

	# 4. Golpe corpo a corpo acerta de perto; o chefe não é empurrado (só o
	# desenho dá um tranco para trás e volta).
	_place_player(Vector2(270, 240), 1)
	await _frames(70)
	before = _boss.health.current_health
	var boss_position: Vector2 = _boss.global_position
	var visual: Node2D = _boss.shake_target
	var visual_base_x: float = visual.position.x
	var max_recoil: float = 0.0
	await _tap(&"melee")
	for i: int in 10:
		await _frames(1)
		max_recoil = maxf(max_recoil, visual.position.x - visual_base_x)
	var melee_damage: int = (_player.get_node("Melee") as MeleeComponent).ground_combo[0].damage
	_check(_boss.health.current_health == before - melee_damage, "golpe tira %d de vida" % melee_damage)
	_check(_boss.global_position == boss_position, "o golpe não empurra o chefe (posição igual)")
	_check(max_recoil >= 1.0, "o golpe dá um tranco no desenho do chefe (%.0f px)" % max_recoil)
	await _frames(20)
	_check(is_equal_approx(visual.position.x, visual_base_x), "o desenho volta ao lugar depois do tranco")

	# 5. Encostar no chefe parado não machuca; na investida o corpo machuca.
	_boss.contact_hitbox.active = true
	var player_before: int = _player.get_health().current_health
	_place_player(Vector2(300, 240), 1)
	await _frames(20)
	_check(_player.get_health().current_health == player_before, "encostar no chefe parado não machuca")
	_boss.set_dash_damage(true)
	await _frames(5)
	_check(_player.get_health().current_health == player_before - _boss.dash_damage,
		"na investida o corpo machuca (%d de dano)" % _boss.dash_damage)
	_boss.set_dash_damage(false)
	_boss.contact_hitbox.active = false
	await _frames(70)

	# 5b. Pisão: a onda pelo chão passa por baixo de quem pula e acerta quem fica no chão.
	_boss.set_facing(-1)
	var quake: TigerQuake = (_boss.quake_wave_scene.instantiate() as TigerQuake)
	var shockwave: Node = (load("res://entities/projectiles/shockwave.tscn") as PackedScene).instantiate()
	var shockwave_height: float = (shockwave.get_node("Hitbox/CollisionShape2D").shape as RectangleShape2D).size.y
	shockwave.free()
	_check(quake.height > shockwave_height * 1.5,
		"a onda do pisão é bem mais alta que a do pouso (%.0f px x %.0f px)" % [quake.height, shockwave_height])
	quake.free()
	_place_player(Vector2(200, 240), 1)
	await _frames(2)
	player_before = _player.get_health().current_health
	_boss.spawn_quake_wave()
	await _frames(6)
	await _hold(&"jump", 24)
	await _frames(50)
	_check(_player.get_health().current_health == player_before, "pulando, a onda do pisão passa por baixo do herói")
	_place_player(Vector2(200, 240), 1)
	await _frames(2)
	_boss.spawn_quake_wave()
	await _frames(40)
	_check(_player.get_health().current_health < player_before, "no chão, a onda do pisão acerta o herói")
	await _frames(70)

	# 5c. Postura: sobre 4 patas fica mais baixo; volta a ficar em pé.
	var standing_height: float = (_boss.get_node("CollisionShape2D").shape as RectangleShape2D).size.y
	_boss.set_on_all_fours(true)
	var low_height: float = (_boss.get_node("CollisionShape2D").shape as RectangleShape2D).size.y
	_check(low_height < standing_height, "sobre 4 patas a colisão fica mais baixa")
	_boss.set_on_all_fours(false)
	_check((_boss.get_node("CollisionShape2D").shape as RectangleShape2D).size.y == standing_height, "volta a ficar em pé")

	# 6. Sem o Tigre vencido, a Forma base não escala nem troca de Forma.
	_check(not _player.has_ability(&"wall_climb"), "Forma base não tem a escalada")
	_check(not _player.get_form_component().cycle(1), "sem desbloqueio não troca de Forma")

	# 6b. Avisos: pose de garra erguida com brilho e depois a pose do golpe.
	var machine: StateMachine = _boss.get_node("StateMachine") as StateMachine
	_boss.set_physics_process(true)
	_boss.idle_time = 999.0
	_boss.enraged_idle_time = 999.0
	_player.get_health().invulnerable = true
	machine.transition_to(&"Idle")
	_boss.global_position = Vector2(300, 240)
	_place_player(Vector2(150, 240), 1)
	await _frames(5)
	machine.transition_to(&"Claw")
	_check(_pose() == BossTiger.POSE_CLAW_WINDUP, "garra: ergue a garra no aviso (%s)" % _pose())
	_check(_count_glints() > 0, "garra: brilho de aviso na garra")
	await _frames(int(_boss.claw_telegraph_time * 60.0) + 2)
	_check(_pose() == BossTiger.POSE_CLAW_STRIKE, "garra: pose do golpe ao atacar (%s)" % _pose())
	await _frames(60)
	_check(_pose() == BossTiger.POSE_IDLE, "depois da garra volta à pose parada")

	# 6c. Pisão: se ergue (aviso com brilho), bate e a onda vai na direção do herói.
	machine.transition_to(&"Idle")
	await _frames(2)
	machine.transition_to(&"Stomp")
	_check(_pose() == BossTiger.POSE_STOMP_RISE, "pisão: se ergue no aviso (%s)" % _pose())
	var rise_frames: int = int(_boss.stomp_telegraph_time * 0.66 * 60.0) + 2
	await _frames(rise_frames)
	_check(_pose() == BossTiger.POSE_STOMP_HOLD, "pisão: segura no alto tremendo (%s)" % _pose())
	_check(_count_glints() > 0, "pisão: brilho de aviso nas garras erguidas")
	_check_stomp_sprite([20, 21, 22], "aviso")
	_check(_quakes().is_empty(), "pisão: a onda só sai depois do aviso")
	await _frames(int((_boss.stomp_telegraph_time + _boss.stomp_slam_time) * 60.0) + 3 - rise_frames)
	var quakes: Array = _quakes()
	_check_stomp_sprite([11], "impacto")
	_check(quakes.size() == 1, "pisão: solta uma onda (%d)" % quakes.size())
	if quakes.size() > 0:
		_check((quakes[0] as TigerQuake).direction == -1, "pisão: a onda vai na direção do herói")
	_check(_pose() == BossTiger.POSE_RECOVER, "pisão: levanta devagar depois de bater (%s)" % _pose())
	await _frames(int(_boss.stomp_recover_time * 60.0) + 5)
	_check(machine.current_state.name == &"Idle", "pisão: volta ao parado depois da recuperação")
	_check(_pose() == BossTiger.POSE_IDLE, "pisão: termina na pose parada (%s)" % _pose())
	await _frames(120)

	# 6d. Pisão furioso: dois pisões, com tempo de pousar de um pulo entre as ondas.
	_boss.health.current_health = _boss.health.max_health / 2
	var first_wave_frame: int = -1
	var second_wave_frame: int = -1
	machine.transition_to(&"Stomp")
	for f: int in 150:
		await _frames(1)
		var count: int = _quakes().size()
		if count >= 1 and first_wave_frame < 0:
			first_wave_frame = f
			_check_stomp_sprite([11], "impacto")
		if count >= 2 and second_wave_frame < 0:
			second_wave_frame = f
			_check_stomp_sprite([11], "impacto")
	_check(second_wave_frame > 0, "pisão furioso: dois pisões (duas ondas)")
	var jump: float = _player.get_form_component().get_current_form().jump_velocity
	var air_time: float = 2.0 * jump / _player.get_form_component().get_current_form().gravity
	var interval: float = (second_wave_frame - first_wave_frame) / 60.0
	_check(interval >= air_time * 1.05,
		"pisão furioso: dá tempo de pousar do pulo antes da 2ª onda (%.2f s, pulo %.2f s)" % [interval, air_time])
	_check(_boss.stomp_followup_telegraph_time < _boss.enraged_stomp_telegraph_time + 0.001,
		"pisão furioso: o 2º aviso não é mais lento que o 1º")
	await _frames(60)

	# 6e. Virada: com o herói do outro lado, reage e vira com a pose de virada.
	_boss.health.current_health = _boss.health.max_health
	machine.transition_to(&"Idle")
	await _frames(int(_boss.turn_time * 60.0) + 30)
	_boss.set_facing(-1)
	_place_player(Vector2(420, 240), 1)
	await _frames(int(_boss.turn_delay * 60.0) + 3)
	_check(_boss.facing == 1, "virada: o chefe vira para o herói")
	_check(_pose() == BossTiger.POSE_TURN, "virada: com a pose de virada (%s)" % _pose())

	# 6f. Investida: cai sobre as 4 patas, arranca acelerando, corre com a
	# animação casada com a velocidade e, ao bater na parede, fica tonto sem
	# ficar virando de lado.
	_place_player(Vector2(150, 240), 1)
	_boss.global_position = Vector2(300, 240)
	_boss.set_facing(-1)
	machine.transition_to(&"Dash")
	_check(_pose() == BossTiger.POSE_DROP, "investida: transição para as 4 patas (%s)" % _pose())
	await _frames(int(_boss.dash_telegraph_time * 60.0) + 3)
	_check(_pose() == BossTiger.POSE_RUN, "investida: animação de corrida (%s)" % _pose())
	var early_speed: float = absf(_boss.velocity.x)
	_check(early_speed > 0.0 and early_speed < _boss.dash_speed, "investida: arranca acelerando (%.0f px/s)" % early_speed)
	await _frames(int(_boss.dash_accel_time * 60.0) + 2)
	var sprite: AnimatedSprite2D = _boss.get_node("Visual/Sprite") as AnimatedSprite2D
	var anim_fps: float = sprite.sprite_frames.get_animation_speed(BossTiger.POSE_RUN) * sprite.speed_scale
	var stride_speed: float = anim_fps / sprite.sprite_frames.get_frame_count(BossTiger.POSE_RUN) * _boss.run_stride
	_check(absf(stride_speed - absf(_boss.velocity.x)) < 2.0,
		"investida: a passada casa com a velocidade (%.0f x %.0f px/s)" % [stride_speed, absf(_boss.velocity.x)])
	var stunned: bool = false
	var flipped: bool = false
	for f: int in 120:
		await _frames(1)
		if machine.current_state.name == &"Stunned":
			stunned = true
			flipped = flipped or _boss.facing != -1
	_check(stunned, "investida: bate na parede e fica tonto")
	_check(not flipped, "tonto: não fica virando de lado")
	await _frames(90)

	# Antes, a investida de quatro patas entrava no corredor fora da câmera.
	_place_player(Vector2(712, 240), -1)
	_boss.global_position = Vector2(570, 240)
	var wall_x := 0.0
	machine.transition_to(&"Dash")
	for tick in 120:
		await _frames(1)
		if _boss.is_on_wall() and _boss.get_wall_normal().x < -.99:
			wall_x = _boss.position.x
		if machine.current_state.name == &"Stunned":
			break
	_check(machine.current_state.name == &"Stunned" and absf(wall_x - 748.) < 1.,
		"investida: o Tigre bate na parede direita da arena (x = %.1f)" % wall_x)
	await _frames(120)
	_check(machine.current_state.name == &"Idle", "o Tigre volta à luta depois de bater à direita")
	_place_player(Vector2(620, 240), 1)
	await _frames(2)
	_player.get_health().invulnerable = false
	_boss.health.current_health = _boss.health.max_health

	# 7. Derrotar o chefe desbloqueia a Forma Tigre.
	await _check_defeat(func() -> void: _boss.spawn_quake_wave())
	_check(GameState.is_boss_defeated(&"tiger"), "chefe marcado como derrotado")
	_check(not is_instance_valid(_boss), "chefe some depois da morte")
	await _frames(32)
	_check(is_equal_approx(water.volume_linear, SanctuaryWater.GARDEN_GAIN),
		"água volta ao nível do jardim depois da vitória")
	_check(GameState.is_form_unlocked(load("res://data/forms/tiger_form.tres")), "Forma Tigre desbloqueada")

	# 8. Troca para a Forma Tigre: ganha a escalada (e não quebra mais
	# paredes: isso fica para outra Forma). O caminho para a Girafa é livre.
	_place_player(Vector2(600, 240), 1)
	await _frames(2)
	_check(_player.get_form_component().cycle(1), "troca para a Forma Tigre")
	_check(_player.has_ability(&"wall_climb") and _player.can_wall_climb(), "Forma Tigre escala paredes")
	_check(not _player.has_ability(&"break_blocks"), "Forma Tigre não quebra mais blocos")
	await _hold(&"dash", 15)
	await _frames(10)
	_check(_player.global_position.x > 660.0, "o caminho até a porta da Girafa está livre")


func _check_platforms() -> void:
	var camera: Camera2D = _player.get_node("Camera2D")
	var view_width := _arena.get_viewport_rect().size.x / camera.zoom.x
	_check(absf(view_width - 800.) < 1. and camera.limit_right == 800,
		"a câmera mostra as duas paredes durante o combate")
	# Suba pela parede, atravesse os três apoios e desça pelo vão oposto.
	for side in [-1, 1]:
		var inward := &"move_right" if side == -1 else &"move_left"
		var outward := &"move_left" if side == -1 else &"move_right"
		_place_player(Vector2(400 + side * 312, 240), side)
		await _frames(3)
		Input.action_press(outward)
		await _frames(5)
		await _hold(&"jump", 23)
		await _frames(3)
		Input.action_press(&"jump")
		await _frames(2)
		Input.action_release(outward)
		Input.action_press(inward)
		await _frames(30)
		Input.action_release(&"jump")
		await _frames(12)
		_check(_player.is_on_floor() and absf(_player.position.y - 78.) < 1.,
			"Forma Base sobe pela parede até a plataforma alta %d" % side)
		await _frames(28)
		await _hold(&"jump", 62)
		_check(_player.is_on_floor() and absf(_player.position.y - 160.) < 1.,
			"Forma Base desce ao centro pelo lado %d sem dash" % side)
		# Cruze o vão com dash aéreo perto do ápice do salto.
		await _frames(29)
		Input.action_press(&"jump")
		await _frames(22)
		await _hold(&"dash", 15)
		Input.action_release(&"jump")
		await _frames(26)
		_check(_player.is_on_floor() and absf(_player.position.y - 78.) < 1.
			and (_player.position.x - 400.) * side < -188.,
			"Forma Base usa o dash aéreo do centro à lateral oposta %d" % -side)
		await _frames(49)
		Input.action_release(inward)
		await _frames(36)
		_check(_player.is_on_floor() and absf(_player.position.y - 240.) < 1.
			and (_player.position.x - 400.) * side < -316.,
			"há espaço para descer entre o apoio e a parede %d" % -side)
	_place_player(Vector2(710, 240), 1)
	await _hold(&"move_right", 40)
	_check(absf(_player.position.x - 769.) < 2. and not _arena.exit_door.active,
		"Miguel alcança a mesma parede direita com a porta fechada")


## Quantos brilhos de aviso (BossGlint) estão na cena agora.
func _count_glints() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is BossGlint).size()


## Ondas do pisão na cena agora.
func _quakes() -> Array:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is TigerQuake)


## Quantas explosões estão na cena agora.
func _count_explosions() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is Explosion).size()


## Pose atual do sprite do chefe.
func _pose() -> StringName:
	return (_boss.get_node("Visual/Sprite") as AnimatedSprite2D).animation


## Derrota: explosões em sequência, o chefe ainda pisca um tempo, os tiros
## dele somem e ele some no fim. Devolve quando terminou (ou desistiu).
func _check_defeat(projectile_maker: Callable) -> void:
	projectile_maker.call()
	await _frames(1)
	var boss_projectiles: int = get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).size()
	_check(boss_projectiles > 0, "antes da derrota há tiro do chefe na tela")
	_boss.health.take_damage(999, _player.global_position)
	await _frames(2)
	_check(get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).is_empty(), "na derrota, os tiros do chefe somem")
	_check(not _boss.contact_hitbox.active, "na derrota, encostar no chefe não machuca")
	var max_explosions: int = 0
	for i: int in 40:
		await _frames(1)
		max_explosions = maxi(max_explosions, _count_explosions())
	_check(max_explosions >= 2, "na derrota saem explosões em sequência (%d juntas)" % max_explosions)
	_check(is_instance_valid(_boss), "o chefe ainda está na tela durante a explosão")
	for i: int in 300:
		if not is_instance_valid(_boss):
			break
		await _frames(1)


func _place_player(position: Vector2, facing: int) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(facing)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


## Segura o botão por alguns frames (como um jogador segurando o dash).
func _hold(action: StringName, frame_count: int) -> void:
	Input.action_press(action)
	await _frames(frame_count)
	Input.action_release(action)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)


func _check_stomp_sprite(frames: Array, phase: String) -> void:
	var skin: Sprite2D = _boss.get_node("Visual/Armor/Tiger")
	var motion: Node2D = _boss.get_node("Visual/Armor/Motion")
	_check(skin.is_visible_in_tree() and not motion.visible and skin.frame in frames,
		"pisão: pose V3 de %s (quadro %d)" % [phase, skin.frame])
