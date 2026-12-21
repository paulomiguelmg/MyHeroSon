extends Node

## Teste automático dos controles de toque:
##   godot --headless --path my-hero-son res://tests/test_touch_controls.tscn
## Simula toques (InputEventScreenTouch/Drag com índices diferentes) e
## confere: escondido sem toque; aparece no 1º toque; direcional aperta e
## troca a direção ao arrastar (e diagonal); direcional que pula para o
## dedo e segue o polegar; multitoque (andar + pular + atirar); segurar
## carrega o tiro; deslizar de um botão para outro; pausa por toque; some
## ao usar o teclado.

const ROOM_SCENE: PackedScene = preload("res://levels/rooms/room_city_01.tscn")
## Quadros de física para tudo assentar no chão.
const SETTLE_FRAMES: int = 30
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

var _failures: int = 0
var _touch: TouchControls
var _dpad: TouchDpad


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TouchControls.force_visible = false
	var room: Room = ROOM_SCENE.instantiate() as Room
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	await _physics_frames(SETTLE_FRAMES)
	_touch = room.get_node("Hud/TouchControls") as TouchControls
	_dpad = _touch.get_node("Left/Dpad") as TouchDpad
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	var home: Vector2 = _dpad.get_home()

	_check(not _touch.visible, "escondido sem tela de toque")

	# direcional: toca à direita do centro
	var start_x: float = player.global_position.x
	await _touch_event(0, home + Vector2(20, 0), true)
	_check(_touch.visible, "aparece no primeiro toque")
	_check(_pressed() == [&"move_right"], "direcional: direita")
	await _physics_frames(20)
	_check(player.global_position.x > start_x + 10.0, "direcional: o herói anda para a direita")

	# arrasta para a esquerda sem levantar o dedo
	await _drag_event(0, home + Vector2(-20, 0))
	_check(_pressed() == [&"move_left"], "arrastar: troca para a esquerda")
	await _drag_event(0, home + Vector2(14, 14))
	_check(_pressed() == [&"move_right", &"move_down"], "arrastar: diagonal direita + baixo")
	await _drag_event(0, home + Vector2(2, -20))
	_check(_pressed() == [&"move_up"], "arrastar: cima")
	await _drag_event(0, home + Vector2(2, 2))
	_check(_pressed().is_empty(), "arrastar: no meio não aperta nada")

	# segue o polegar: arrasta longe para a direita e volta um pouco
	await _drag_event(0, home + Vector2(80, 0))
	_check(_pressed() == [&"move_right"], "seguir: longe à direita")
	_check(_dpad.global_position.x > home.x + 40.0, "seguir: o direcional vai atrás do dedo")
	# o centro ficou follow_radius atrás do dedo: voltar um pouco mais que isso já vira
	await _drag_event(0, home + Vector2(80.0 - _dpad.follow_radius - _dpad.deadzone - 2.0, 0))
	_check(_pressed() == [&"move_left"], "seguir: voltar um pouco já vira para a esquerda")

	# multitoque: andar + pular + atirar
	await _drag_event(0, home + Vector2(80, 0))
	var jump: TouchButton = _button(&"jump")
	var shoot: TouchButton = _button(&"shoot")
	var buster: BusterComponent = player.get_node("Buster") as BusterComponent
	await _touch_event(1, jump.global_position, true)
	await _touch_event(2, shoot.global_position + Vector2(3, 3), true)
	_check(Input.is_action_pressed(&"move_right") and Input.is_action_pressed(&"jump") \
			and Input.is_action_pressed(&"shoot"), "multitoque: direita + pulo + tiro juntos")
	await _physics_frames(5)
	_check(not player.is_on_floor(), "multitoque: o herói pulou")
	await _touch_event(1, jump.global_position, false)
	_check(not Input.is_action_pressed(&"jump") and Input.is_action_pressed(&"shoot"),
		"multitoque: soltar o pulo não solta o tiro")
	# Volta antes dos tambores em chamas. Dano interrompe a carga.
	var hold_frames := roundi(buster.charge_level_2_time * Engine.physics_ticks_per_second) + 10
	var forward_frames := 0
	var first_fire := float(room.FIRES[0].x)
	var life := player.get_health().current_health
	while forward_frames < 30 and player.position.x < first_fire - 48.0:
		await _physics_frames(1)
		forward_frames += 1
	await _drag_event(0, home + Vector2(-20, 0))
	_check(Input.is_action_pressed(&"move_left") and Input.is_action_pressed(&"shoot"),
		"multitoque: inverter a corrida mantém o tiro pressionado")
	await _physics_frames(hold_frames - forward_frames)
	_check(player.get_health().current_health == life, "carga testada sem dano do fogo")
	_check(Input.is_action_pressed(&"shoot") and buster.get_charge_level() == 2,
		"segurar: o tiro carrega até o nível máximo")

	# deslizar do tiro para o pulo
	await _drag_event(2, jump.global_position)
	_check(not Input.is_action_pressed(&"shoot") and Input.is_action_pressed(&"jump"),
		"deslizar: do tiro para o pulo")
	await _touch_event(2, jump.global_position, false)
	await _touch_event(0, home, false)
	_check(_pressed().is_empty() and not Input.is_action_pressed(&"jump"), "soltar: nada fica apertado")
	_check(_dpad.global_position.is_equal_approx(home), "soltar: o direcional volta para casa")

	# toque longe da casa: o direcional pula para o dedo (sem direção)
	var far: Vector2 = Vector2(_touch.size.x * 0.3, _touch.size.y * 0.5)
	await _touch_event(3, far, true)
	_check(_dpad.global_position.is_equal_approx(far.round()) and _pressed().is_empty(),
		"flutuante: pula para o dedo sem apertar direção")
	await _drag_event(3, far + Vector2(-16, 0))
	_check(_pressed() == [&"move_left"], "flutuante: arrastar dá a direção")
	await _touch_event(3, far, false)

	# os outros botões apertam as ações certas
	for action: StringName in [&"dash", &"melee", &"special", &"form_next"]:
		var button: TouchButton = _button(action)
		await _touch_event(4, button.global_position, true)
		var ok: bool = Input.is_action_pressed(action)
		await _touch_event(4, button.global_position, false)
		_check(ok and not Input.is_action_pressed(action), "botão %s aperta e solta" % action)

	# pausa por toque
	var menu: PauseMenu = room.get_node("Hud/PauseMenu") as PauseMenu
	var pause: TouchButton = _touch.get_node("Top/Pause") as TouchButton
	await _touch_event(0, home + Vector2(20, 0), true)
	await _touch_event(5, pause.global_position, true)
	await _touch_event(5, pause.global_position, false)
	_check(menu.visible and get_tree().paused, "pausa: o botão abre o menu")
	_check(not _touch.visible and _pressed().is_empty(), "pausa: controles somem e soltam tudo")
	menu.close()
	await _physics_frames(15)
	_check(not get_tree().paused and _touch.visible, "pausa: ao continuar os controles voltam")
	await _touch_event(0, home, false)

	# teclado de novo: somem
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_RIGHT
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	_check(not _touch.visible, "teclado: os controles somem")
	key = key.duplicate() as InputEventKey
	key.pressed = false
	Input.parse_input_event(key)
	await _frames(3)

	# forçar a exibição (testes e imagens)
	TouchControls.force_visible = true
	_touch.release_all()
	_touch.call(&"_refresh_visibility")
	_check(_touch.visible, "force_visible mostra sem toque")
	TouchControls.force_visible = false

	room.queue_free()
	await _frames(2)
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _button(action: StringName) -> TouchButton:
	for button: TouchButton in _touch.get_buttons():
		if button.action == action:
			return button
	return null


## Ações de direção apertadas agora (na ordem de MOVE_ACTIONS).
func _pressed() -> Array[StringName]:
	var list: Array[StringName] = []
	for action: StringName in MOVE_ACTIONS:
		if Input.is_action_pressed(action):
			list.append(action)
	return list


func _touch_event(index: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	# coordenadas da janela (o Godot converte para a tela de 640×360)
	event.position = get_viewport().get_screen_transform() * point
	event.pressed = pressed
	Input.parse_input_event(event)
	await _frames(3)


func _drag_event(index: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	# coordenadas da janela (o Godot converte para a tela de 640×360)
	event.position = get_viewport().get_screen_transform() * point
	Input.parse_input_event(event)
	await _frames(3)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASSOU: " + label)
	else:
		_failures += 1
		print("FALHOU: " + label)
