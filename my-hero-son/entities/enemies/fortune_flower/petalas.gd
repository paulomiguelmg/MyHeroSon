extends Node2D

const FLOWER = preload("res://assets/sprites/jungle_royale/flor.png")
@onready var sprite: Sprite2D = get_parent()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	sprite.frame_changed.connect(queue_redraw)


func _draw() -> void:
	draw_texture_rect(FLOWER, Rect2(-34, -69, 72, 72), false)
	if sprite.frame >= JungleSpitter.FRAME_OPEN:
		return
	var center := Vector2(6, -35)
	var gap := 6 if sprite.frame == JungleSpitter.FRAME_HALF else 0
	for i in 6:
		var angle := i * PI / 3.0
		draw_set_transform(center + Vector2.RIGHT.rotated(angle) * gap, angle)
		var petal := PackedVector2Array([Vector2(-2, 0), Vector2(14,-10), Vector2(19,-7), Vector2(17,0), Vector2(19,7), Vector2(14,10)])
		draw_colored_polygon(petal, Color("bb3152") if i % 2 else Color("762038"))
		draw_polyline(petal, Color("ffb455"), 1.2, true)
	draw_set_transform(Vector2.ZERO)
	if gap == 0:
		draw_circle(center, 8, Color("ffd785"))
		draw_circle(center, 6, Color("163539"))
		draw_colored_polygon([center+Vector2(0,-4),center+Vector2(3,0),center+Vector2(0,4),center+Vector2(-3,0)],Color("ffcb56"))
