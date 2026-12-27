class_name TowerArch
extends Node2D

## A saída real tem vão livre e destino na verga. As portas minadas
## ficam fechadas por uma trava de aço.
@export var caption := ""


func _draw() -> void:
	draw_rect(Rect2(-28,-92,56,92),Color("081628"))
	for s: int in [-1,1]:
		var x := 23*s
		draw_rect(Rect2(x-3,-92,6,92),Color("c59054"))
		draw_rect(Rect2(x-3*s-1,-79,2,79),Color("85ffdf"))
		draw_rect(Rect2(x-5,-8,10,8),Color("fad685"))
		for i in 6:
			draw_rect(Rect2(s*(15-i*2)-1,-70+i*4,2,70-i*4),Color("32758c",0.48))
	draw_rect(Rect2(-28,-96,56,18), Color("08222b"))
	draw_rect(Rect2(-28,-96,56,18), Color("89e8d7"),false,1)
	draw_string(ThemeDB.fallback_font,Vector2(-28,-83),caption,HORIZONTAL_ALIGNMENT_CENTER,56,10,Color("daffff"))
