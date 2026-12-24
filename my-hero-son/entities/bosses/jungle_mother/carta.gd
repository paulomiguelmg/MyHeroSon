extends Node2D

func _draw() -> void:
	draw_rect(Rect2(-8,-11,16,22),Color("290d2a"))
	draw_rect(Rect2(-7,-10,14,20),Color("fff1cb"))
	draw_rect(Rect2(-6,-9,12,18),Color("db9843"),false,1)
	for side in [-1,1]:
		draw_circle(Vector2(side*2.3,-1.5),2.8,Color("c91937"))
	draw_colored_polygon([Vector2(-5,-1),Vector2(5,-1),Vector2(0,5)],Color("c91937"))
