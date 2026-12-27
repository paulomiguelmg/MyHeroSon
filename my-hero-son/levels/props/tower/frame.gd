extends Node2D

## Revestimento independente da colisão dos tiles.
const MARBLE := preload("res://assets/sprites/vertice/portal.png")
const TRIM := preload("res://assets/sprites/vertice/porta.png")
const SHADOW := Color("0a121c")
@export var height := 0
@export var shaft := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	for x in [0,608]:
		_pier(x,0,32,height)
	if shaft:
		_pier(112,224,48,1088)
	for x in range(0,640,128):
		draw_texture_rect_region(TRIM,Rect2(x,0,128,32),Rect2(26,32,584,65))
		draw_rect(Rect2(x,height-64,128,64),SHADOW)
	for x in range(0,640,64):
		draw_texture_rect_region(MARBLE,Rect2(x,height-32,64,32),Rect2(85,523,90,92),Color("9094ad"))


func _pier(x: int, y: int, width: int, length: int) -> void:
	draw_rect(Rect2(x,y,width,length),SHADOW)
	var count := ceili(length / 192.0)
	var h := float(length) / count
	for i in count:
		var dy := i * h
		draw_texture_rect_region(TRIM, Rect2(x,y+dy,width,h), Rect2(43,95,93,515), Color("cdd3dc"))
