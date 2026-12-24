class_name StationPanel
extends CanvasLayer

signal activated
signal selected(index: int)

const ACCENT := Color("70ebff")
const AMBER := Color("ffc061")
const PARENTS := preload("res://levels/hq/pais_miguel.png")

@onready var prompt: Button = $Prompt
@onready var overlay: ColorRect = $Overlay
@onready var center: CenterContainer = $Overlay/Center


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	prompt.hide()
	prompt.pressed.connect(_activate)
	prompt.add_theme_font_override("font", ThemeDB.fallback_font)
	prompt.add_theme_constant_override("outline_size", 0)
	prompt.add_theme_stylebox_override("normal", _frame(Color("122337"), ACCENT))
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.set_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE, 22)


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if overlay.visible:
		if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			close()
	elif prompt.visible and event.is_action_pressed(&"move_up") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		_activate()


func _activate() -> void:
	if not get_tree().paused and not RoomTransition.is_active():
		activated.emit()


func offer(text: String) -> void:
	prompt.visible = not text.is_empty() and not overlay.visible
	prompt.text = "↑    " + text


func present(title: String, hint: String, choices: Array[String], active: int = -1) -> void:
	prompt.hide()
	overlay.show()
	get_tree().paused = true
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 368
	panel.add_theme_stylebox_override("panel", _frame(Color("0e1a2d"), ACCENT, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var portrait := TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = PARENTS
	crop.region = Rect2(0 if active >= 0 else 627, 0, 627, 724)
	portrait.texture = crop
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.custom_minimum_size = Vector2(143, 165)
	row.add_child(portrait)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 356
	row.add_child(column)
	column.add_child(_label(title, 16, ACCENT))
	column.add_child(_label(hint, 13, Color.WHITE))
	var menu := MenuList.new()
	menu.add_theme_constant_override("separation", 2)
	column.add_child(menu)
	for i: int in choices.size():
		var button := _button(choices[i])
		if i == active:
			button.add_theme_color_override("font_color", AMBER)
		menu.add_child(button)
		button.pressed.connect(_pick.bind(i))
	var back := _button("Voltar ao QG")
	menu.add_child(back)
	back.pressed.connect(close)
	center.add_child(panel)
	Audio.play(&"menu_move")
	# O toque para cima abre a estação, sem avançar o cursor para o último item.
	menu.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(menu):
		menu.set_process(true)


func _pick(index: int) -> void:
	close()
	selected.emit(index)


func close() -> void:
	overlay.hide()
	for child: Node in center.get_children():
		center.remove_child(child)
		child.queue_free()
	# A mesma tecla confirma e pula. Consumir a borda antes de soltar o herói.
	await get_tree().create_timer(0.065, true).timeout
	if not overlay.visible and not RoomTransition.is_active():
		get_tree().paused = false


func _frame(color: Color, edge: Color, padding: int = 4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(padding)
	return box


func _label(text: String, font_size: int, tint: Color) -> Label:
	var line := Label.new()
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.text = text
	line.add_theme_font_override("font", ThemeDB.fallback_font)
	line.add_theme_constant_override("outline_size", 0)
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", tint)
	return line


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = "  " + text.get_slice("|", 0)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	button.add_theme_constant_override("outline_size", 0)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_stylebox_override("normal", _frame(Color("192c44"), Color("29415d")))
	button.add_theme_stylebox_override("focus", _frame(Color("254963"), ACCENT))
	button.add_theme_stylebox_override("hover", _frame(Color("254963"), ACCENT))
	button.add_theme_stylebox_override("pressed", _frame(Color("254963"), AMBER))
	if text.contains("|"):
		var detail := _label(text.get_slice("|", 1), 13, ACCENT)
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(detail)
		detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		detail.offset_right = -12
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return button
