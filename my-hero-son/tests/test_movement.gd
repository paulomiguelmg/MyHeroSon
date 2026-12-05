extends Node

## Teste automático da movimentação do herói (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_movement.tscn
## Confere pulo (altura cheia e curta), dash no chão, limite de dash aéreo,
## dash-jump, coyote time, jump buffer e wall-slide/wall-jump.
## Os valores esperados vêm da Forma base, então o teste continua valendo
## quando o dono ajustar a física (só a tolerância é fixa).

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const FPS: float = 60.0
## Tolerância (px) nas medidas de altura e distância.
const TOLERANCE: float = 8.0
const FLOOR_Y: float = 300.0
const LEDGE_X: float = 600.0
## Chão alto (x 0..600), chão baixo depois do buraco e parede à esquerda (x < 0).
const BLOCKS: Array[Rect2] = [
	Rect2(0, 300, 600, 40),
	Rect2(600, 600, 900, 40),
	Rect2(-40, -600, 40, 1240),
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
