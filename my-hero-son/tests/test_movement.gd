extends Node

## Teste automático da movimentação do herói (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_movement.tscn
## Confere pulo (altura cheia e curta), dash no chão, limite de dash aéreo,
## dash-jump, coyote time, jump buffer e wall-slide/wall-jump. Também as
## tolerâncias novas (wall-jump logo depois de soltar a parede, correção de
## quina, queda rápida), a câmera (olhar à frente, folga vertical, tremor),
## o hit-stop e os efeitos de movimento (poeira, faíscas, rastro).
## Os valores esperados vêm da Forma base, então o teste continua valendo
## quando o dono ajustar a física (só a tolerância é fixa).

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const FPS: float = 60.0
## Tolerância (px) nas medidas de altura e distância.
const TOLERANCE: float = 8.0
const FLOOR_Y: float = 300.0
const LEDGE_X: float = 600.0
const LOW_FLOOR_Y: float = 600.0
## Teto baixo para a correção de quina (borda esquerda em x 1000, embaixo em y 496).
const CEILING: Rect2 = Rect2(1000, 480, 64, 16)
## Degrau baixo no chão de baixo (topo em y 560) para o dash "subir a quina".
const STEP: Rect2 = Rect2(1300, 560, 200, 40)
## Chão alto (x 0..600), chão baixo depois do buraco e parede à esquerda (x < 0).
const BLOCKS: Array[Rect2] = [
	Rect2(0, 300, 600, 40),
	Rect2(600, 600, 900, 40),
	Rect2(-40, -600, 40, 1240),
	CEILING,
	STEP,
]

var _failures: int = 0
var _player: Player


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(200, FLOOR_Y)
	add_child(_player)
	await _frames(10)
	await _run()
	# A última queda ainda está tocando ao terminar a suíte. Deixe o mixer
	# liberar as vozes antes de encerrar a árvore.
	_player.queue_free()
	for voice in Audio.get_children():
		if voice is AudioStreamPlayer or voice is AudioStreamPlayer2D:
			voice.stop()
	# O mixer usa tempo real mesmo com --fixed-fps.
	await get_tree().process_frame
	OS.delay_msec(150)
	await get_tree().process_frame
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var form: FormData = _player.form

	# 1. Pulo cheio: altura = v² / 2g.
	var expected_height: float = form.jump_velocity * form.jump_velocity / (2.0 * form.gravity)
	await _place(Vector2(200, FLOOR_Y))
	var ground_y: float = _player.global_position.y
	Input.action_press(&"jump")
	var height: float = await _measure_jump_height(ground_y)
	Input.action_release(&"jump")
	_check(absf(height - expected_height) <= TOLERANCE,
		"pulo cheio sobe ~%.0f px (subiu %.0f)" % [expected_height, height])

	# 2. Pulo curto: soltar cedo corta a subida.
	await _place(Vector2(200, FLOOR_Y))
	ground_y = _player.global_position.y
	Input.action_press(&"jump")
	await _frames(3)
	Input.action_release(&"jump")
	var short_height: float = await _measure_jump_height(ground_y)
	_check(short_height > 4.0 and short_height < expected_height * 0.5,
		"pulo curto sobe menos da metade (subiu %.0f)" % short_height)

	# 3. Dash no chão: distância = velocidade × duração.
	var expected_dash: float = form.dash_speed * form.dash_duration
	await _place(Vector2(100, FLOOR_Y))
	var start_x: float = _player.global_position.x
	Input.action_press(&"dash")
	await _frames(int(form.dash_duration * FPS) + 15)
	Input.action_release(&"dash")
	var dash_distance: float = _player.global_position.x - start_x
	_check(absf(dash_distance - expected_dash) <= TOLERANCE,
		"dash no chão anda ~%.0f px (andou %.0f)" % [expected_dash, dash_distance])

	# 4. Dash aéreo: só max_air_dashes por pulo.
	await _place(Vector2(150, FLOOR_Y))
	await _tap(&"jump")
	await _frames(8)
	await _tap(&"dash")
	_check(_state() == &"Dash", "dash no ar funciona")
	await _frames(int(form.dash_duration * FPS) + 2)
	_check(_player.air_dashes_left == form.max_air_dashes - 1, "dash aéreo gasta 1 uso")
	if _player.air_dashes_left == 0:
		await _tap(&"dash")
		_check(_state() != &"Dash", "sem usos, não dá outro dash no ar")
	await _wait_ground()
	_check(_player.air_dashes_left == form.max_air_dashes, "tocar o chão recarrega o dash aéreo")

	# 5. Dash-jump: pular no meio do dash mantém a velocidade do dash no ar.
	await _place(Vector2(100, FLOOR_Y))
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	await _frames(6)
	await _tap(&"jump")
	await _frames(6)
	_check(not _player.is_on_floor() and is_equal_approx(_player.velocity.x, form.dash_speed),
		"dash-jump mantém a velocidade do dash no ar")
	Input.action_release(&"dash")
	Input.action_release(&"move_right")
	await _wait_ground()

	# 6. Coyote time: ainda pula logo depois de sair da borda...
	_check(await _coyote_jump(2), "coyote time: pula 2 quadros depois de sair da borda")
	# ...mas não muito depois.
	var late_frames: int = int(_player.coyote_time * FPS) + 4
	_check(not await _coyote_jump(late_frames), "coyote time acaba (%d quadros depois não pula)" % late_frames)

	# 7. Jump buffer: apertar pulo pouco antes de tocar o chão já pula ao pousar.
	await _place(Vector2(300, FLOOR_Y - 120))
	var buffer_px: float = 10.0
	while _player.global_position.y < FLOOR_Y - buffer_px:
		await _frames(1)
	await _tap(&"jump")
	var jumped: bool = false
	for i: int in 20:
		await _frames(1)
		if _player.velocity.y < 0.0:
			jumped = true
			break
	_check(jumped, "jump buffer: pulo apertado antes de pousar acontece")
	await _wait_ground()

	# 8. Wall-slide e wall-jump na parede da esquerda.
	await _place(Vector2(40, FLOOR_Y - 200))
	Input.action_press(&"move_left")
	var slid: bool = false
	for i: int in 40:
		await _frames(1)
		if _state() == &"WallSlide":
			slid = true
			break
	_check(slid, "encostar na parede no ar entra em wall-slide")
	await _frames(10)
	_check(_player.velocity.y <= form.wall_slide_speed + 0.5, "wall-slide cai devagar (%.0f px/s)" % _player.velocity.y)
	# Segura o pulo e solta a direção (segurar contra a parede = escalar).
	var wall_x: float = _player.global_position.x
	Input.action_press(&"jump")
	Input.action_release(&"move_left")
	await _frames(8)
	Input.action_release(&"jump")
	_check(_player.global_position.x > wall_x + 10.0 and _player.velocity.y < 0.0,
		"wall-jump empurra para longe da parede e para cima")
	await _wait_ground()

	await _test_tolerances(form)
	await _test_camera()
	await _test_impact()
	await _test_effects()


## Wall-jump logo depois de soltar a parede, correção de quina e queda rápida.
func _test_tolerances(form: FormData) -> void:
	# 9. Soltou a parede (apertou para longe) e pulou um instante depois.
	await _place(Vector2(40, FLOOR_Y - 200))
	Input.action_press(&"move_left")
	for i: int in 40:
		await _frames(1)
		if _state() == &"WallSlide":
			break
	await _frames(5)
	Input.action_release(&"move_left")
	Input.action_press(&"move_right")
	await _frames(4)
	var gap: float = _player.global_position.x - form.body_size.x / 2.0
	await _tap(&"jump")
	_check(gap > Player.WALL_CHECK_DISTANCE and _player.velocity.y < 0.0,
		"wall-jump ainda sai %.0f px longe da parede (tolerância)" % gap)
	Input.action_release(&"move_right")
	await _wait_ground()

	# 10. Correção de quina: a cabeça pega só 2 px do teto e o herói passa.
	var overlap: float = 2.0
	var corner_x: float = CEILING.position.x - form.body_size.x / 2.0 + overlap
	await _place(Vector2(corner_x, LOW_FLOOR_Y))
	Input.action_press(&"jump")
	var top_y: float = LOW_FLOOR_Y
	for i: int in 40:
		await _frames(1)
		top_y = minf(top_y, _player.global_position.y)
	Input.action_release(&"jump")
	var blocked_feet_y: float = CEILING.end.y + form.body_size.y
	_check(top_y < blocked_feet_y - 10.0,
		"correção de quina: bateu só a quina e passou (pés em %.0f, teto pararia em %.0f)" % [top_y, blocked_feet_y])
	await _wait_ground()
	# Teto cheio (sem quina): continua batendo a cabeça.
	await _place(Vector2(CEILING.get_center().x, LOW_FLOOR_Y))
	Input.action_press(&"jump")
	top_y = LOW_FLOOR_Y
	for i: int in 40:
		await _frames(1)
		top_y = minf(top_y, _player.global_position.y)
	Input.action_release(&"jump")
	_check(top_y >= blocked_feet_y - 1.0, "teto cheio continua bloqueando o pulo")
	await _wait_ground()

	# 11. Dash no ar raspando o pé na quina de cima do degrau: sobe e passa.
	await _place(Vector2(STEP.position.x - 60.0, LOW_FLOOR_Y))
	# Põe no ar, uns 2 px abaixo do topo do degrau, e logo dá o dash.
	_player.global_position.y = STEP.position.y + 1.5
	_player.velocity = Vector2.ZERO
	await _frames(1)
	await _tap(&"dash")
	await _frames(20)
	_check(_player.global_position.x > STEP.position.x + 10.0 and _player.global_position.y <= STEP.position.y + 0.5,
		"dash no ar sobe a quina de um degrau baixo (x %.0f, y %.0f)" % [_player.global_position.x, _player.global_position.y])
	await _wait_ground()

	# 12. Queda rápida: segurar para baixo passa da velocidade máxima normal.
	if _player.fast_fall_enabled:
		await _place(Vector2(800, LOW_FLOOR_Y - 400))
		Input.action_press(&"move_down")
		var fastest: float = 0.0
		for i: int in 50:
			await _frames(1)
			fastest = maxf(fastest, _player.velocity.y)
		Input.action_release(&"move_down")
		_check(fastest > form.max_fall_speed + 1.0,
			"queda rápida segurando para baixo (%.0f > %.0f px/s)" % [fastest, form.max_fall_speed])
		await _wait_ground()


## Câmera: olha à frente, não sobe em pulo pequeno e treme quando pedem.
func _test_camera() -> void:
	var camera: PlayerCamera = _player.get_node("Camera2D") as PlayerCamera
	await _place(Vector2(300, FLOOR_Y))
	await _frames(90)
	var ahead: float = camera.global_position.x - _player.global_position.x
	_check(ahead > camera.look_ahead_distance * 0.8, "câmera olha à frente do herói (%.0f px)" % ahead)
	Input.action_press(&"move_left")
	await _frames(90)
	Input.action_release(&"move_left")
	ahead = camera.global_position.x - _player.global_position.x
	_check(ahead < -camera.look_ahead_distance * 0.8, "ao virar, a câmera passa para o outro lado (%.0f px)" % ahead)

	# Pulo curto: a câmera não acompanha a subida.
	await _place(Vector2(300, FLOOR_Y))
	await _frames(10)
	var camera_y: float = camera.global_position.y
	Input.action_press(&"jump")
	await _frames(4)
	Input.action_release(&"jump")
	var moved: float = 0.0
	for i: int in 30:
		await _frames(1)
		moved = maxf(moved, absf(camera.global_position.y - camera_y))
	_check(moved <= 2.0, "pulo curto não mexe a câmera na vertical (%.0f px)" % moved)
	await _wait_ground()

	EventBus.screen_shake_requested.emit(4.0, 0.2)
	await _frames(2)
	_check(camera.get_shake_strength() > 0.0, "pedido no EventBus faz a tela tremer")
	await _frames(20)
	_check(camera.get_shake_strength() == 0.0, "o tremor acaba sozinho")


## Hit-stop ao tomar dano (e o tremor de tela junto).
func _test_impact() -> void:
	await _place(Vector2(300, FLOOR_Y))
	var health: HealthComponent = _player.get_health()
	var camera: PlayerCamera = _player.get_node("Camera2D") as PlayerCamera
	health.take_damage(1, _player.global_position + Vector2(20, 0))
	_check(Engine.time_scale < 1.0, "tomar dano congela o jogo um instante (hit-stop)")
	_check(camera.get_shake_strength() > 0.0, "tomar dano treme a tela")
	await get_tree().create_timer(0.2, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, 1.0), "depois do hit-stop o jogo volta ao normal")
	await _frames(int(health.invincibility_time * FPS) + 5)
	health.heal(health.max_health)

	# Todo golpe que acerta congela um instante (hit-stop do MeleeAttackData);
	# o golpe final do combo congela mais tempo que o 1º.
	var target_health := HealthComponent.new()
	target_health.max_health = 999
	target_health.invincibility_time = 0.0
	add_child(target_health)
	var target := HurtboxComponent.new()
	target.health = target_health
	target.collision_layer = 64
	target.collision_mask = 0
	var target_shape := CollisionShape2D.new()
	target_shape.shape = RectangleShape2D.new()
	(target_shape.shape as RectangleShape2D).size = Vector2(16, 48)
	target.add_child(target_shape)
	target.position = Vector2(330, FLOOR_Y - 24)
	add_child(target)
	var hits: Array[Vector2] = []  # (hit-stop do golpe, escala de tempo no acerto)
	var melee: MeleeComponent = _player.get_node("Melee") as MeleeComponent
	var on_impact: Callable = func(attack: MeleeAttackData) -> void:
		hits.append(Vector2(attack.hit_stop, Engine.time_scale))
	melee.impact.connect(on_impact)
	await _place(Vector2(300, FLOOR_Y))
	for i: int in 3:
		await _tap(&"melee")
		await _frames(14)
	await get_tree().create_timer(0.2, true, false, true).timeout
	melee.impact.disconnect(on_impact)
	target.queue_free()
	target_health.queue_free()
	var all_froze: bool = hits.all(func(h: Vector2) -> bool: return h.y < 1.0)
	_check(hits.size() >= 3 and all_froze, "todo golpe que acerta dá hit-stop (%s)" % [hits])
	_check(hits.size() >= 3 and hits[hits.size() - 1].x > hits[0].x,
		"o golpe final congela mais que o 1º (%s)" % [hits])
	_check(is_equal_approx(Engine.time_scale, 1.0), "o jogo volta ao normal depois do golpe")


## Poeira ao pousar e arrancar, faíscas no wall-slide, rastro no dash.
func _test_effects() -> void:
	await _place(Vector2(300, FLOOR_Y - 150))
	await _wait_ground()
	await _frames(1)
	_check(_count_effects(&"DustLand") > 0, "pouso de uma queda alta levanta poeira")
	await _frames(40)
	Input.action_press(&"move_right")
	await _frames(2)
	_check(_count_effects(&"DustPuff") > 0, "arrancar a correr solta uma nuvenzinha")
	Input.action_release(&"move_right")
	await _place(Vector2(150, FLOOR_Y))
	Input.action_press(&"dash")
	await _frames(10)
	_check(_count_afterimages() >= 2, "dash deixa rastro (%d cópias)" % _count_afterimages())
	Input.action_release(&"dash")
	await _place(Vector2(40, FLOOR_Y - 200))
	Input.action_press(&"move_left")
	# Cada faísca dura pouco: conta se apareceu alguma durante a descida,
	# e não só no último quadro (falhava de vez em quando, entre duas faíscas).
	var saw_spark: bool = false
	for i: int in 40:
		await _frames(1)
		saw_spark = saw_spark or _count_effects(&"WallSpark") > 0
	_check(saw_spark, "deslizar na parede solta faíscas")
	Input.action_release(&"move_left")
	await _wait_ground()


func _count_effects(effect_name: StringName) -> int:
	var count: int = 0
	for child: Node in get_children():
		if String(child.name).begins_with(effect_name):
			count += 1
	return count


func _count_afterimages() -> int:
	var count: int = 0
	for child: Node in get_children():
		if child is Afterimage:
			count += 1
	return count


## Coloca o herói parado num ponto e espera assentar.
func _place(position: Vector2) -> void:
	for action: StringName in [&"move_left", &"move_right", &"jump", &"dash"]:
		Input.action_release(action)
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(4)


## Mede quanto o herói sobe até o topo do pulo (já com o pulo começando).
func _measure_jump_height(ground_y: float) -> float:
	var top_y: float = ground_y
	await _frames(2)
	while _player.velocity.y < 0.0 or _player.global_position.y < top_y:
		top_y = minf(top_y, _player.global_position.y)
		if _player.is_on_floor():
			break
		await _frames(1)
	await _wait_ground()
	return ground_y - top_y


## Anda para fora da borda e tenta pular `frames_after` quadros depois.
func _coyote_jump(frames_after: int) -> bool:
	await _place(Vector2(LEDGE_X - 30, FLOOR_Y))
	Input.action_press(&"move_right")
	while _player.is_on_floor():
		await _frames(1)
	await _frames(frames_after - 1)
	await _tap(&"jump")
	var jumped: bool = _player.velocity.y < 0.0
	Input.action_release(&"move_right")
	await _wait_ground()
	return jumped


func _wait_ground() -> void:
	for i: int in 300:
		if _player.is_on_floor():
			return
		await _frames(1)


func _state() -> StringName:
	return _player.get_node("StateMachine").current_state.name


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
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
