extends Node2D
## Último apoio sobre o piso existente da Cidade 02, até a primeira mureta.
const ROAD := preload("pista.gd")


func _draw() -> void:
	draw_rect(Rect2(0,0,160,160),Color("101935"))
	draw_rect(Rect2(57,26,38,138),Color("344461"))
	draw_rect(Rect2(64,26,12,138),Color("18253b"))
	draw_colored_polygon(PackedVector2Array([Vector2(18,22),Vector2(136,22),
			Vector2(96,66),Vector2(57,66)]),Color("41536e"))
	draw_rect(Rect2(18,26,118,7), Color("172137"))
	ROAD.draw_section(self,0,160)
