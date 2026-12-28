extends Node2D

## Arquivo de evidências. Os apoios seguem os blocos de police_04().
const RECORDS := preload("res://assets/sprites/central/records.png")
const KIT := preload("res://assets/sprites/central/fixtures.png")
const STREET := preload("res://assets/sprites/central/street.png")
const MECHANISMS := preload("res://assets/sprites/central/mechanisms.png")
const DOOR := Rect2(127, 671, 515, 334)
const PANEL := Rect2(141, 331, 487, 304)
const LAMP := Rect2(936, 464, 810, 165)
const EDGE := Rect2(9, 744, 1754, 137)
const NIGHT := Color("081428")
const STEEL := Color("8696b5")
var _font := SystemFont.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_font.font_names = PackedStringArray(["Segoe UI", "DejaVu Sans"])
	_font.font_weight = 800


func _label(x: float, y: float, title: String) -> void:
	draw_rect(Rect2(x - 54, y - 15, 108, 20), NIGHT)
	draw_line(Vector2(x - 54, y + 5), Vector2(x + 54, y + 5), Color("82e7ff"), 2)
	draw_string(_font, Vector2(x - 54, y), title, HORIZONTAL_ALIGNMENT_CENTER, 108, 12, Color.WHITE)


func _draw() -> void:
	draw_rect(Rect2(-480, -360, 2272, 1152), NIGHT)
	draw_texture_rect(RECORDS, Rect2(0, 64, 792, 224), false, Color("97a6c4"))
	draw_texture_rect_region(RECORDS, Rect2(792, 64, 216, 224), Rect2(924, 0, 728, 724), Color("788ba5"))
	draw_texture_rect_region(KIT, Rect2(1008, 64, 144, 160), PANEL, STEEL)
	draw_texture_rect_region(KIT, Rect2(1068, 136, 84, 88), DOOR)
	_label(215, 110, "ARQUIVO")
	_label(1090, 118, "GARAGEM")
	for x in range(0, 1312, 164):
		draw_texture_rect_region(STREET, Rect2(x, 0, 164, 32), LAMP, Color("47576e"))
		draw_texture_rect_region(STREET, Rect2(x, 29, 164, 39), LAMP, STEEL)
	for x in [0, 256, 512]:
		draw_texture_rect_region(STREET, Rect2(x, 288, 256, 42), EDGE)
		draw_texture_rect_region(STREET, Rect2(x, 328, 256, 40), LAMP, STEEL)
	# Caixas de evidências baixas e o armário duplo do meio.
	for x in [224, 608]:
		draw_texture_rect_region(KIT, Rect2(x, 256, 48, 32), Rect2(818, 339, 221, 163))
	draw_texture_rect_region(KIT, Rect2(416, 240, 48, 48), Rect2(1043, 339, 220, 294))
	for x in [327, 361]:
		draw_line(Vector2(x, 64), Vector2(x, 131), NIGHT, 4)
		draw_line(Vector2(x, 64), Vector2(x, 131), STEEL, 1)
	draw_texture_rect_region(STREET, Rect2(317, 126, 54, 21), LAMP)
	draw_line(Vector2(344, 143), Vector2(344, 151), Color("e9b366"), 3)
	# A travessa termina antes da laje. A abertura de 48 px dá acesso ao duto.
	for i in 2:
		var start := Vector2(768 + i * 64, 256 - i * 32)
		draw_texture_rect_region(KIT, Rect2(start, Vector2(64, 368 - start.y)), PANEL)
		draw_texture_rect_region(STREET, Rect2(start, Vector2(64, 12)), EDGE)
	draw_texture_rect_region(KIT, Rect2(896, 272, 16, 48), PANEL)
	draw_texture_rect_region(KIT, Rect2(944, 240, 208, 80), PANEL, Color("57647b"))
	draw_texture_rect_region(MECHANISMS, Rect2(944, 223, 208, 18), Rect2(496, 752, 583, 111))
	# O conduíte do mecanismo termina junto à estante.
	for y in [257, 266]:
		draw_line(Vector2(952, y), Vector2(1152, y), NIGHT, 7)
		draw_line(Vector2(952, y - 1), Vector2(1152, y - 1), Color("617088"), 3)
	for x in [954, 1041, 1127]:
		draw_texture_rect_region(MECHANISMS, Rect2(x, 250, 16, 23), Rect2(377, 664, 75, 241))
	draw_texture_rect_region(STREET, Rect2(896, 320, 416, 48), EDGE)
	# Trilhos da porta e compartimento interno, atrás do refém.
	draw_texture_rect_region(KIT, Rect2(1152, 64, 160, 160), PANEL, STEEL)
	draw_texture_rect_region(RECORDS, Rect2(1152, 224, 160, 96), Rect2(934, 53, 661, 356), Color("907c69"))
	for x in [1156, 1308]:
		draw_line(Vector2(x, 66), Vector2(x, 320), NIGHT, 8)
		draw_line(Vector2(x, 66), Vector2(x, 320), STEEL, 2)
