class_name TouchControls
extends Control

## Controles de toque na tela (fica na HUD, então vale em todas as salas).
## Esquerda: direcional (`TouchDpad`). Direita: pulo, dash, tiro, golpe,
## especial e Forma (`TouchButton`). Em cima: pausa.
##
## Cada dedo (índice do toque) é ligado a um controle, então dá para correr,
## pular e atirar ao mesmo tempo, e segurar funciona (carga, mira...).
## Os botões disparam as mesmas ações de input do teclado (InputEventAction),
## então o jogo não sabe se veio do toque.
##
## Escondido no PC: aparece no primeiro toque na tela e some se o jogador
## usar teclado ou controle de novo. Para testes e imagens sem tela de toque:
## `TouchControls.force_visible = true` ou rodar com `-- --touch-controls`.

## Mudou entre modo toque e teclado/controle (a HUD esconde o aviso de teclas).
signal touch_mode_changed(active: bool)

const TABLET := preload("res://ui/tablet_layout.gd")

## Argumento de linha de comando (depois de `--`) que força a exibição.
const FORCE_ARG: String = "--touch-controls"
## Valor de eixo do controle que conta como "usou o controle".
const JOY_AXIS_WAKE: float = 0.5

## Força os controles visíveis (testes, `--write-movie`).
static var force_visible: bool = false
## Já tocaram na tela nesta sessão (vale ao trocar de sala).
static var _touch_mode: bool = TABLET.enabled()

## Opacidade dos controles (o PNG já é semitransparente por dentro).
@export_range(0.0, 1.0) var idle_alpha: float = 0.65
## O direcional pega toques à esquerda desta fração da largura da tela.
@export_range(0.0, 1.0) var dpad_zone_width: float = 0.45
## O direcional ignora toques acima desta altura (px), onde ficam a
## barra de vida e a pausa.
@export var dpad_zone_top: float = 72.0
## Esconder de novo quando o jogador usa teclado ou controle.
@export var hide_on_other_input: bool = true

var _fingers: Dictionary = {}  # índice do toque → Node2D (TouchDpad, TouchButton) ou null

@onready var _dpad: TouchDpad = $Left/Dpad
@onready var _buttons_root: Control = $Right
@onready var _pause_button: TouchButton = $Top/Pause


## Aperta ou solta uma ação de input como se fosse uma tecla.
static func send_action(action: StringName, pressed: bool) -> void:
	if not InputMap.has_action(action):
		return
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


## Está em modo toque (alguém tocou na tela e não voltou ao teclado)?
static func is_touch_mode() -> bool:
	return _touch_mode


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = idle_alpha
	if TABLET.enabled():
		modulate.a = .80
		get_viewport().size_changed.connect(_fit_tablet)
		_fit_tablet()
	if FORCE_ARG in OS.get_cmdline_user_args():
		force_visible = true
	_refresh_visibility()


func _exit_tree() -> void:
	release_all()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PAUSED:
			# pausado: nenhum dedo continua segurando nada
			release_all()
			visible = false
		NOTIFICATION_UNPAUSED:
			_refresh_visibility()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			_set_touch_mode(true)
			_begin(touch.index, touch.position)
		else:
			_end(touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		_set_touch_mode(true)
		_drag(drag.index, drag.position)
	elif hide_on_other_input and _touch_mode and _is_other_device(event):
		_set_touch_mode(false)


## Solta tudo o que os dedos estavam segurando.
func release_all() -> void:
	for target: Variant in _fingers.values():
		_release(target)
	_fingers.clear()
	if _dpad and _dpad.is_active:
		_dpad.end()


func get_buttons() -> Array[TouchButton]:
	var list: Array[TouchButton] = []
	for child: Node in _buttons_root.get_children():
		if child is TouchButton:
			list.append(child as TouchButton)
	return list


func _begin(index: int, point: Vector2) -> void:
	if _fingers.has(index):
		_end(index)
	var target: Node2D = null
	if _pause_button.contains(point):
		target = _pause_button
	if target == null:
		target = _button_at(point)
	if target == null and _in_dpad_zone(point) and not _dpad.is_active:
		target = _dpad
	_fingers[index] = target
	if target == _dpad:
		_dpad.begin(point)
	elif target is TouchButton:
		(target as TouchButton).set_pressed(true)


func _drag(index: int, point: Vector2) -> void:
	if not _fingers.has(index):
		# dedo que já estava na tela (ex.: segurando ao trocar de sala)
		_begin(index, point)
		return
	var target: Variant = _fingers[index]
	if target == _dpad:
		_dpad.drag(point)
		return
	# deslizar de um botão para outro troca o botão (ex.: tiro → pulo);
	# sair para um lugar vazio mantém o botão (o dedo escorrega segurando a carga)
	var other: TouchButton = _button_at(point)
	if other == null or other == target:
		return
	if target == _pause_button:
		return
	if target is TouchButton:
		_release_finger(index, target)
	_fingers[index] = other
	other.set_pressed(true)


func _end(index: int) -> void:
	if not _fingers.has(index):
		return
	var target: Variant = _fingers[index]
	_release_finger(index, target)
	_fingers.erase(index)


## Solta o alvo do dedo, a não ser que outro dedo ainda segure o mesmo botão.
func _release_finger(index: int, target: Variant) -> void:
	for other_index: int in _fingers:
		if other_index != index and _fingers[other_index] == target:
			return
	_release(target)


func _release(target: Variant) -> void:
	if target == _dpad:
		_dpad.end()
	elif target is TouchButton:
		(target as TouchButton).set_pressed(false)


func _button_at(point: Vector2) -> TouchButton:
	var best: TouchButton = null
	var best_distance: float = INF
	for button: TouchButton in get_buttons():
		var distance: float = button.global_position.distance_to(point)
		if button.contains(point) and distance < best_distance:
			best = button
			best_distance = distance
	return best


func _in_dpad_zone(point: Vector2) -> bool:
	return point.x < size.x * dpad_zone_width and point.y > dpad_zone_top


func _is_other_device(event: InputEvent) -> bool:
	if event is InputEventKey:
		return (event as InputEventKey).pressed and not event.is_echo()
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) > JOY_AXIS_WAKE
	return false


func _set_touch_mode(active: bool) -> void:
	if active == _touch_mode:
		return
	_touch_mode = active
	if not active:
		release_all()
	_refresh_visibility()
	touch_mode_changed.emit(active)


func _refresh_visibility() -> void:
	visible = (force_visible or _touch_mode) and not get_tree().paused


func _fit_tablet() -> void:
	# Não manter o dedo preso a uma posição antiga após redimensionar a janela.
	release_all()
	var safe := TABLET.safe_rect(get_viewport())
	$Left.position = Vector2(safe.position.x - 16., safe.end.y + 20.)
	_buttons_root.position = safe.end
	_pause_button.position = safe.position + Vector2(40, 22)
	# Um arco baixo à direita mantém a área de ação livre acima dos polegares.
	$Right/Jump.position = Vector2(-30, -29)
	$Right/Shoot.position = Vector2(-79, -33)
	$Right/Dash.position = Vector2(-128, -35)
	$Right/Melee.position = Vector2(-177, -33)
	# O especial pode ser segurado enquanto o polegar esquerdo mira.
	$Right/Special.position = Vector2(-226, -29)
	$Right/FormNext.global_position = Vector2(safe.position.x + 117, safe.end.y - 30)
	for button in get_buttons():
		button.hit_radius = 24.
	_dpad.scale = Vector2.ONE * .8
