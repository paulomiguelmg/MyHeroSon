class_name SegmentBar
extends Control

## Barra de vida vertical em "gomos", desenhada de baixo para cima.

@export var max_value: int = 16:
	set(v):
		max_value = maxi(v, 1)
		_resize()
@export var value: int = 16:
	set(v):
		value = clampi(v, 0, max_value)
		queue_redraw()
@export var fill_color: Color = Color(0.45, 0.95, 0.55)
@export var empty_color: Color = Color(0.12, 0.12, 0.16)
@export var border_color: Color = Color(0.85, 0.87, 0.95)
@export var segment_width: float = 6.0
@export var segment_height: float = 2.0
@export var segment_gap: float = 1.0


func _ready() -> void:
	_resize()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), border_color, false, 1.0)
	for i: int in max_value:
		var y: float = size.y - 2.0 - (i + 1) * (segment_height + segment_gap) + segment_gap
		var color: Color = fill_color if i < value else empty_color
		draw_rect(Rect2(2.0, y, segment_width, segment_height), color)


func _resize() -> void:
	custom_minimum_size = Vector2(
		segment_width + 4.0,
		max_value * (segment_height + segment_gap) - segment_gap + 4.0
	)
	size = custom_minimum_size
	queue_redraw()
