class_name TowerArch
extends Node2D

## Vão aberto com luz fria para distinguir a saída da porta minada.
const PORTAL := preload("res://assets/sprites/vertice/portal.png")
@export var caption := ""


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	draw_texture_rect_region(PORTAL,Rect2(-43,-112,86,112),Rect2(49,10,542,620))
	for s: int in [-1,1]:
		draw_rect(Rect2(s*15-1,-73,2,71),Color("9cffe8"))
		for i in 7:
			draw_rect(Rect2(s*(14-i)-1,-73+i*3,2,71-i*3),Color("45ffe5",0.16-i*0.02))
	draw_rect(Rect2(-30,-96,60,17),Color("082529"))
	draw_rect(Rect2(-30,-96,60,17),Color("efcc87"),false,1)
	draw_string(ThemeDB.fallback_font,Vector2(-30,-84),caption,HORIZONTAL_ALIGNMENT_CENTER,60,10,Color("daffff"))
