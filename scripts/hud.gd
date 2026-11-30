extends CanvasLayer
## Barra de vida, mensagens e controles de toque.

var _bar: HealthBar
var _msg: Label


func _ready() -> void:
	layer = 10
	_bar = HealthBar.new()
	_bar.position = Vector2(10, 10)
	_bar.size = Vector2(8, 62)
	add_child(_bar)

	_msg = Label.new()
	_msg.position = Vector2(0, 110)
	_msg.size = Vector2(480, 40)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_font_size_override("font_size", 20)
	_msg.add_theme_color_override("font_color", Color("ffd166"))
	_msg.add_theme_color_override("font_outline_color", Color("0d1020"))
	_msg.add_theme_constant_override("outline_size", 6)
	add_child(_msg)

	if DisplayServer.is_touchscreen_available():
		_touch_button("move_left", "◀", Vector2(38, 236), Vector2(56, 52))
		_touch_button("move_right", "▶", Vector2(100, 236), Vector2(56, 52))
		_touch_button("shoot", "TIRO", Vector2(378, 236), Vector2(56, 52))
		_touch_button("jump", "PULO", Vector2(442, 222), Vector2(60, 56))


func set_health(hp: int, max_hp: int) -> void:
	_bar.hp = hp
	_bar.max_hp = max_hp
	_bar.queue_redraw()


func show_message(text: String) -> void:
	_msg.text = text


func _touch_button(action: String, label: String, pos: Vector2, size: Vector2) -> void:
	var b := TouchScreenButton.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	b.shape = shape
	b.shape_centered = true
	b.action = action
	b.passby_press = true
	b.position = pos
	add_child(b)
	var vis := TouchVisual.new()
	vis.label = label
	vis.size = size
	b.add_child(vis)


class HealthBar extends Control:
	var hp := 10
	var max_hp := 10

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0d1020"))
		var seg_h := (size.y - 2.0) / max_hp
		for i in max_hp:
			var y := size.y - 1.0 - (i + 1) * seg_h
			var c := Color("ffd166") if i < hp else Color("2b2f45")
			draw_rect(Rect2(1, y + 0.5, size.x - 2.0, seg_h - 1.0), c)


class TouchVisual extends Node2D:
	var label := ""
	var size := Vector2(48, 48)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var pressed: bool = get_parent().is_pressed()
		var bg := Color(1, 1, 1, 0.35 if pressed else 0.15)
		var r := Rect2(-size * 0.5, size)
		draw_rect(r, bg)
		draw_rect(r, Color(1, 1, 1, 0.4), false, 1.0)
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(-size.x * 0.5, 5), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(1, 1, 1, 0.8))
