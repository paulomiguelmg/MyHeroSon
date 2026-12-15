class_name MenuList
extends VBoxContainer

## Lista vertical de botões de menu, navegável por teclado, controle,
## mouse e toque. Cima/baixo trocam a opção (setas, WASD, direcional ou
## alavanca do controle) e Enter/Espaço/Z/botão A confirmam.
## Quem usa a lista só conecta o `pressed` de cada Button filho.
##
## A navegação é feita aqui (e não pelo foco automático do Godot) para
## aceitar também as ações de jogo (`move_up`, `jump`...) sem andar dois
## itens de uma vez quando a mesma tecla está nas duas ações.

## Ações que sobem/descem na lista e que confirmam.
const UP_ACTIONS: Array[StringName] = [&"ui_up", &"move_up"]
const DOWN_ACTIONS: Array[StringName] = [&"ui_down", &"move_down"]
const ACCEPT_ACTIONS: Array[StringName] = [&"ui_accept", &"jump"]
## Sons de andar na lista e de confirmar (qualquer jeito de apertar).
const MOVE_SOUND: StringName = &"menu_move"
const CONFIRM_SOUND: StringName = &"menu_confirm"


func _ready() -> void:
	for button: Button in get_buttons():
		# o foco automático não anda sozinho: quem anda é este script
		var own: NodePath = button.get_path()
		button.focus_neighbor_top = own
		button.focus_neighbor_bottom = own
		button.focus_neighbor_left = own
		button.focus_neighbor_right = own
		button.focus_next = own
		button.focus_previous = own
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(Audio.play.bind(CONFIRM_SOUND))
	visibility_changed.connect(_on_visibility_changed)
	if is_visible_in_tree():
		focus_first.call_deferred()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _just_pressed(UP_ACTIONS):
		_move_focus(-1)
	elif _just_pressed(DOWN_ACTIONS):
		_move_focus(1)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	for action: StringName in ACCEPT_ACTIONS:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			var focused: Button = _focused_button()
			if focused:
				get_viewport().set_input_as_handled()
				focused.pressed.emit()
			return


## Botões visíveis e ativos, na ordem da lista.
func get_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child: Node in get_children():
		var button: Button = child as Button
		if button and button.visible and not button.disabled:
			buttons.append(button)
	return buttons


func focus_first() -> void:
	if not is_inside_tree():  # chamada adiada depois de trocar de cena
		return
	var buttons: Array[Button] = get_buttons()
	if not buttons.is_empty():
		buttons[0].grab_focus()


func _move_focus(step: int) -> void:
	var buttons: Array[Button] = get_buttons()
	if buttons.is_empty():
		return
	var index: int = buttons.find(_focused_button())
	index = 0 if index == -1 else wrapi(index + step, 0, buttons.size())
	buttons[index].grab_focus()
	Audio.play(MOVE_SOUND)


func _focused_button() -> Button:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused and focused.get_parent() == self:
		return focused as Button
	return null


func _just_pressed(actions: Array[StringName]) -> bool:
	for action: StringName in actions:
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			return true
	return false


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		focus_first.call_deferred()
