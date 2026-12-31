extends Node2D

## Oficina da Central. Veículos e caixas seguem as colisões de police_05().
const WORKSHOP := preload("res://assets/sprites/central/garage.png")
const KIT := preload("res://assets/sprites/central/fixtures.png")
const STREET := preload("res://assets/sprites/central/street.png")
const FLEET := preload("res://assets/sprites/central/fleet.png")
const DOOR := Rect2(127, 671, 515, 334)
const CRUISER := Rect2(224, 224, 192, 64)
const VAN := Rect2(544, 187, 208, 101)
const LAMP := Rect2(936, 464, 810, 165)
const EDGE := Rect2(9, 744, 1754, 137)
const NIGHT := Color("081428")
const STEEL := Color("8696b5")
var _cycle := 0.0
var _font := SystemFont.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_font.font_names = PackedStringArray(["Segoe UI", "DejaVu Sans"])
	_font.font_weight = 800


func _process(delta: float) -> void:
	_cycle = fmod(_cycle + 5.0 * delta, TAU)
	queue_redraw()


func _lightbar(center: Vector2, pulse: float) -> void:
	for side: int in [-1, 1]:
		var color := Color("338aff") if side < 0 else Color("ff4338")
		var lamp := center + Vector2(7 * side, 0)
		var intensity := (1.0 + pulse * side) * .5
		for i in range(5, 0, -1):
			draw_circle(lamp, 3.6 * i, Color(color, intensity * .035 * (6 - i)))
		draw_line(lamp - Vector2(3, 0), lamp + Vector2(3, 0), Color(Color.WHITE, intensity), 1.5)


func _label(x: float, y: float, title: String) -> void:
	draw_rect(Rect2(x - 54, y - 15, 108, 20), NIGHT)
	draw_line(Vector2(x - 54, y + 5), Vector2(x + 54, y + 5), Color("82e7ff"), 2)
	draw_string(_font, Vector2(x - 54, y), title, HORIZONTAL_ALIGNMENT_CENTER, 108, 12, Color.WHITE)


func _draw() -> void:
	draw_rect(Rect2(-480, -360, 2272, 1152), NIGHT)
	draw_texture_rect(WORKSHOP, Rect2(0, 48, 1152, 272), false, Color("9cacc9"))
	for x in [0, 1068]:
		draw_texture_rect_region(KIT, Rect2(x, 200, 84, 88), DOOR)
	_label(54, 182, "ARQUIVO")
	_label(1098, 182, "PÁTIO")
	for x in range(0, 1152, 192):
		draw_texture_rect_region(STREET, Rect2(x, 0, 192, 32), LAMP, Color("47576e"))
		draw_texture_rect_region(STREET, Rect2(x, 29, 192, 39), LAMP, STEEL)
		draw_texture_rect_region(STREET, Rect2(x, 288, 192, 42), EDGE)
		draw_texture_rect_region(STREET, Rect2(x, 328, 192, 40), LAMP, STEEL)
	for x in [455, 489]:
		draw_line(Vector2(x, 64), Vector2(x, 131), NIGHT, 4)
		draw_line(Vector2(x, 64), Vector2(x, 131), STEEL, 1)
	draw_texture_rect_region(STREET, Rect2(445, 126, 54, 21), LAMP)
	draw_line(Vector2(472, 143), Vector2(472, 151), Color("e9b366"), 3)
	draw_texture_rect_region(FLEET, CRUISER, Rect2(5, 740, 1244, 487))
	draw_texture_rect_region(FLEET, VAN, Rect2(8, 104, 1241, 597))
	draw_texture_rect_region(KIT, Rect2(752, 240, 48, 48), Rect2(1043, 339, 220, 294))
	_lightbar(Vector2(332, 227), sin(_cycle))
	_lightbar(Vector2(621, 191), -sin(_cycle))
