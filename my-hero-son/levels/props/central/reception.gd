extends Node2D

## Recepção e arquivo. As quinas coincidem com o Ground de police_02().
const DISPATCH := preload("res://assets/sprites/central/dispatch.png")
const KIT := preload("res://assets/sprites/central/fixtures.png")
const STREET := preload("res://assets/sprites/central/street.png")
const DESK := Rect2(35, 60, 693, 214)
const TABLE := Rect2(816, 55, 681, 220)
const PANEL := Rect2(141, 331, 487, 304)
const FILES := Rect2(816, 338, 673, 296)
const DOOR := Rect2(127, 671, 515, 334)
const SCREEN := Rect2(1019, 670, 268, 338)
const LAMP := Rect2(936, 464, 810, 165)
const EDGE := Rect2(9, 744, 1754, 137)
const DARK := Color("081329")
const STEEL := Color("7887a6")
var _font := SystemFont.new()
var _time := 0.0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_font.font_names = PackedStringArray(["Segoe UI", "DejaVu Sans"])
	_font.font_weight = 800


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _plate(x: float, y: float, width: float, title: String) -> void:
	draw_rect(Rect2(x, y, width, 18), DARK)
	draw_line(Vector2(x, y + 18), Vector2(x + width, y + 18), Color("67e2ff"), 1.5)
	draw_string(_font, Vector2(x, y + 13), title, HORIZONTAL_ALIGNMENT_CENTER, width, 11, Color.WHITE)


func _suspension(x: float) -> void:
	for offset in [-19, 19]:
		draw_line(Vector2(x + offset, 42), Vector2(x + offset, 132), DARK, 4)
		draw_line(Vector2(x + offset, 42), Vector2(x + offset, 132), STEEL, 1)
	draw_texture_rect_region(STREET, Rect2(x - 27, 126, 54, 21), LAMP)
	draw_line(Vector2(x, 143), Vector2(x, 152), Color("e9b366"), 3)


func _archive() -> void:
	# O corredor livre abaixo tem 80 px. A faixa central de 48 px é escalável.
	draw_texture_rect_region(DISPATCH, Rect2(928, 256, 384, 80), Rect2(1115, 399, 1044, 304), Color("607692"))
	draw_texture_rect_region(DISPATCH, Rect2(1088, 128, 48, 128), Rect2(1851, 65, 105, 302), Color("6c819c"))
	draw_texture_rect_region(KIT, Rect2(928, 48, 64, 80), PANEL)
	draw_texture_rect_region(KIT, Rect2(1264, 48, 48, 80), PANEL)
	for x in [992, 1128]:
		draw_texture_rect_region(KIT, Rect2(x, 58, 136, 70), FILES, STEEL)
	for x in [928, 1008, 1136, 1224]:
		var w := 80 if x < 1100 else 88
		draw_texture_rect_region(KIT, Rect2(x, 128, w, 128), PANEL)
		draw_texture_rect_region(STREET, Rect2(x, 128, w, 9), EDGE)
	for x in [1088, 1136]:
		draw_line(Vector2(x, 128), Vector2(x, 256), Color("66dfff"), 2)
	_plate(962, 189, 92, "ARQUIVO")
	draw_texture_rect_region(KIT, Rect2(1312, 48, 224, 288), PANEL, STEEL)
	draw_texture_rect_region(DISPATCH, Rect2(1389, 86, 70, 86), Rect2(794, 181, 203, 235))
	draw_texture_rect_region(KIT, Rect2(1327, 210, 194, 126), DOOR)
	_plate(1360, 181, 128, "CARCERAGEM")


func _draw() -> void:
	draw_rect(Rect2(-480, -360, 2496, 1152), DARK)
	# O brasão fica centrado sobre o balcão. O vidro termina na coluna do arquivo.
	draw_texture_rect(DISPATCH, Rect2(-142, 44, 930, 300), false, Color("bbc7df"))
	draw_texture_rect_region(DISPATCH, Rect2(788, 44, 140, 300), Rect2(1765, 0, 349, 724), STEEL)
	var light := .65 + .28 * sin(_time * 3.5)
	for x in [526, 709, 850]:
		draw_circle(Vector2(x, 226), 2, Color(.3, .98, 1, light))
	_plate(186, 222, 108, "RECEPÇÃO")
	_archive()
	for x in range(0, 1536, 192):
		draw_texture_rect_region(STREET, Rect2(x, 0, 192, 48), LAMP, STEEL)
		draw_texture_rect_region(STREET, Rect2(x, 376, 192, 40), LAMP, STEEL)
	for x in range(0, 1536, 384):
		draw_texture_rect_region(STREET, Rect2(x, 336, 384, 42), EDGE)
	for x in [344, 664]:
		_suspension(x)
	draw_texture_rect_region(KIT, Rect2(192, 304, 96, 32), DESK)
	draw_texture_rect_region(KIT, Rect2(416, 288, 32, 48), SCREEN)
	draw_texture_rect_region(KIT, Rect2(528, 304, 64, 32), TABLE)
