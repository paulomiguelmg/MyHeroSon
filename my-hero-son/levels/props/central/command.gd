extends Node2D

## Sala de operações. As passarelas e os guinchos seguem as posições físicas.
const DISPATCH := preload("res://assets/sprites/central/dispatch.png")
const STREET := preload("res://assets/sprites/central/street.png")
const KIT := preload("res://assets/sprites/central/fixtures.png")
const STEEL := Color("8398b6")
const EDGE := Rect2(9, 744, 1754, 137)
const BEAM := Rect2(936, 464, 810, 165)
const NIGHT := Color("061024")


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR


func _draw() -> void:
	draw_rect(Rect2(-400, -680, 1800, 1200), NIGHT)
	# Estrutura acima do teto e alicerce visíveis em telas altas.
	for x in range(0, 960, 240):
		draw_texture_rect_region(KIT, Rect2(x, -440, 240, 212), Rect2(141, 331, 487, 304), STEEL)
		draw_texture_rect_region(STREET, Rect2(x, -265, 240, 35), BEAM, STEEL)
		draw_texture_rect_region(KIT, Rect2(x, 288, 240, 130), Rect2(141, 331, 487, 304), Color("465776"))
	# Brasão central, dois salões de monitoramento e janelas da cidade.
	var size := Vector2(DISPATCH.get_size())
	var crest := Rect2(0.322, 0, 0.185, 1)
	draw_texture_rect_region(DISPATCH, Rect2(381, -230, 198, 478),
		Rect2(size * crest.position, size * crest.size), Color("adbad2"))
	for side in [0, 1]:
		draw_set_transform(Vector2(side * 960, 0), 0, Vector2(1 - 2 * side, 1))
		draw_texture_rect_region(DISPATCH, Rect2(0, -230, 381, 478),
			Rect2(Vector2.ZERO, size * Vector2(0.322, 1)), STEEL)
		draw_texture_rect_region(DISPATCH, Rect2(0, 62, 381, 186),
			Rect2(size * Vector2(0.507, 0.45), size * Vector2(0.493, 0.55)), Color("687fa0"))
		draw_texture_rect_region(STREET, Rect2(0, 58, 382, 14), EDGE, STEEL)
		draw_set_transform(Vector2(side * 960, 248), -PI / 2, Vector2(1, 1 - 2 * side))
		draw_texture_rect_region(STREET, Rect2(0, 0, 478, 16), EDGE, STEEL)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(KIT, Rect2(410, 146, 140, 102), Rect2(141, 331, 487, 304), STEEL)
	for marker: Marker2D in $"../Perches".get_children():
		var pos := marker.position
		for dx: int in [-25, 25]:
			if pos.x == 480:
				continue
			var foot := pos + Vector2(dx, -5)
			draw_line(Vector2(foot.x, -230), foot, NIGHT, 4)
			draw_line(Vector2(foot.x, -230), foot, STEEL, 1)
		draw_texture_rect_region(STREET, Rect2(pos - Vector2(43, 9), Vector2(86, 17)), BEAM)
		draw_line(pos + Vector2(-12, 4), pos + Vector2(12, 4), Color("ff9d53"), 3)
	for block: Rect2 in ($"../Steps" as GreyboxLayout).blocks:
		draw_texture_rect_region(STREET, Rect2(block.position, Vector2(block.size.x, 18)), BEAM)
		draw_line(block.position, block.position + Vector2(block.size.x, 0), Color("affaff"), 3)
	for x in [0, 480]:
		draw_texture_rect_region(STREET, Rect2(x, 248, 480, 40), EDGE)
