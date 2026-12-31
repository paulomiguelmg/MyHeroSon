extends "res://levels/props/central/courtyard.gd"

## Sala de operações. As passarelas e os guinchos seguem as posições físicas.
const DISPATCH := preload("res://assets/sprites/central/dispatch.png")
const STEEL := Color("8398b6")
const NIGHT := Color("061024")


func _draw() -> void:
	draw_rect(Rect2(-400, -680, 1800, 1200), NIGHT)
	# Estrutura acima do teto e alicerce visíveis em telas altas.
	for x in range(0, 960, 240):
		draw_texture_rect_region(KIT, Rect2(x, -440, 240, 212), Rect2(141, 331, 487, 304), STEEL)
		draw_texture_rect_region(STREET, Rect2(x, -265, 240, 35), BEAM, STEEL)
		draw_texture_rect_region(KIT, Rect2(x, 288, 240, 130), Rect2(141, 331, 487, 304), Color("465776"))
	# Vista do pátio entre os dois salões de monitoramento.
	draw_texture_rect(COURT, Rect2(0, -230, 960, 540), false, Color("94a4bf"))
	var size := Vector2(DISPATCH.get_size())
	for side in [0, 1]:
		draw_set_transform(Vector2(side * 960, 0), 0, Vector2(1 - 2 * side, 1))
		draw_texture_rect_region(DISPATCH, Rect2(0, 62, 381, 186),
			Rect2(size * Vector2(0.507, 0.45), size * Vector2(0.493, 0.55)), Color("687fa0"))
		draw_texture_rect_region(STREET, Rect2(0, 58, 382, 14), EDGE, STEEL)
		draw_set_transform(Vector2(side * 960, 248), -PI / 2, Vector2(1, 1 - 2 * side))
		draw_texture_rect_region(STREET, Rect2(0, 0, 478, 16), EDGE, STEEL)
	draw_set_transform(Vector2.ZERO)
	_draw_post()
	_draw_winches()
	for block: Rect2 in ($"../Steps" as GreyboxLayout).blocks:
		draw_texture_rect_region(STREET, Rect2(block.position, Vector2(block.size.x, 18)), BEAM)
		draw_line(block.position, block.position + Vector2(block.size.x, 0), Color("affaff"), 3)
	for x in [0, 480]:
		draw_texture_rect_region(STREET, Rect2(x, 248, 480, 40), EDGE)
	_draw_weather()
