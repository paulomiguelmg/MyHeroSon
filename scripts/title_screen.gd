extends Control
## Tela de título com a introdução da história.

signal start_requested

var _started := false
var _blink := 0.0
var _press_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color("0d1020")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_add_label("MY HERO SON", Vector2(0, 30), 32, Color("3fa9f5"))
	_add_label(
		"Um cientista perdeu a esposa e o filho em um atentado.\n"
		+ "Com tudo o que sabia, ele reconstruiu o filho.\n"
		+ "Agora, juntos, vão atrás de quem destruiu sua família.",
		Vector2(0, 90), 10, Color("d8dcef"))
	_press_label = _add_label("Toque na tela ou aperte qualquer botão", Vector2(0, 190), 11, Color("ffd166"))
	_add_label("Teclado: setas andam · Z/Espaço pula · X atira", Vector2(0, 240), 8, Color("7a80a0"))


func _add_label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(480, 60)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _process(delta: float) -> void:
	_blink += delta
	_press_label.visible = fmod(_blink, 1.0) < 0.7


func _input(event: InputEvent) -> void:
	if _started:
		return
	var pressed := false
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch or event is InputEventMouseButton:
		pressed = event.is_pressed() and not event.is_echo()
	if pressed:
		_started = true
		start_requested.emit()
