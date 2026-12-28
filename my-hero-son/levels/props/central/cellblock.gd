extends Node2D

## Galeria da Carceragem. A geometria de police_03() define os apoios.
const BLOCK := preload("res://assets/sprites/central/cellblock.png")
const MACHINES := preload("res://assets/sprites/central/mechanisms.png")
const KIT := preload("res://assets/sprites/central/fixtures.png")
const STREET := preload("res://assets/sprites/central/street.png")
const PLATFORM := Rect2(496, 752, 583, 111)
const PANEL := Rect2(141, 331, 487, 304)
const BEACON_HOUSING := Rect2(28, 654, 431, 283)
const BEACON_BASE := Rect2(1162, 272, 288, 268)
const DOOR := Rect2(127, 671, 515, 334)
const LAMP := Rect2(936, 464, 810, 165)
const EDGE := Rect2(9, 744, 1754, 137)
const NIGHT := Color("071024")
const STEEL := Color("8596b9")
var _font := SystemFont.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_font.font_names = PackedStringArray(["Segoe UI", "DejaVu Sans"])
	_font.font_weight = 800


func _label(x: float, y: float, title: String) -> void:
	draw_rect(Rect2(x - 57, y - 14, 114, 20), NIGHT)
	draw_line(Vector2(x - 57, y + 6), Vector2(x + 57, y + 6), Color("82e7ff"), 2)
	draw_string(_font, Vector2(x - 56, y), title, HORIZONTAL_ALIGNMENT_CENTER, 112, 12, Color.WHITE)


func _draw() -> void:
	draw_rect(Rect2(-480, -360, 2368, 1152), NIGHT)
	# Celas em dois níveis e guarita ao fundo da passarela.
	draw_texture_rect(BLOCK, Rect2(258, 64, 780, 224), false, Color("8a98bc"))
	draw_texture_rect_region(BLOCK, Rect2(0, 64, 258, 224), Rect2(0, 0, 796, 724), STEEL)
	draw_texture_rect_region(BLOCK, Rect2(1038, 64, 238, 224), Rect2(1376, 0, 796, 724), STEEL)
	draw_texture_rect_region(KIT, Rect2(1276, 64, 132, 224), PANEL, STEEL)
	draw_texture_rect_region(KIT, Rect2(1278, 184, 128, 104), DOOR)
	_label(127, 114, "CARCERAGEM")
	_label(1342, 162, "ARQUIVO")
	for x in range(0, 1408, 176):
		draw_texture_rect_region(STREET, Rect2(x, 0, 176, 32), LAMP, Color("485973"))
		draw_texture_rect_region(STREET, Rect2(x, 29, 176, 39), LAMP, STEEL)
		draw_texture_rect_region(STREET, Rect2(x, 328, 176, 40), LAMP, STEEL)
	for x in range(0, 1408, 352):
		draw_texture_rect_region(STREET, Rect2(x, 288, 352, 43), EDGE)
	# Posto de comando e divisória sob a segunda grade.
	draw_texture_rect_region(KIT, Rect2(224, 256, 64, 32), PANEL)
	draw_texture_rect_region(KIT, Rect2(832, 240, 48, 48), PANEL)
	# Suporte do farol. O próprio Checkpoint continua mostrando a luz e o sinal.
	draw_texture_rect_region(MACHINES, Rect2(978, 255, 44, 33), BEACON_BASE)
	draw_texture_rect_region(MACHINES, Rect2(972, 225, 56, 42), BEACON_HOUSING)
	# O tabuleiro começa em y=208. Preserve a passagem de 64 px por baixo.
	for x in [384, 536]:
		draw_texture_rect_region(MACHINES, Rect2(x, 207, 152, 18), PLATFORM)
	for x in [743, 777]:
		draw_line(Vector2(x, 80), Vector2(x, 147), NIGHT, 4)
		draw_line(Vector2(x, 80), Vector2(x, 147), STEEL, 1)
	draw_texture_rect_region(STREET, Rect2(733, 142, 54, 21), LAMP)
	draw_line(Vector2(760, 158), Vector2(760, 167), Color("e9b366"), 3)
