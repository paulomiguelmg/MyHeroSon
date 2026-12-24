extends Node2D


func _draw() -> void:
	draw_circle(Vector2.ZERO, 7, Color("44172c"))
	draw_circle(Vector2.ZERO, 6, Color("ffbf58"))
	for i in 8:
		draw_arc(Vector2.ZERO, 5, i*PI/4, i*PI/4+0.38, 4, Color("b92342"), 2.0)
	draw_circle(Vector2.ZERO, 3.5, Color("fff6bc"))
	draw_circle(Vector2.ZERO, 2.2, Color("d12343"))
