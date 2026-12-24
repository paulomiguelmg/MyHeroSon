class_name SegmentBar
extends Control

## Barra de vida em gomos. Na horizontal, a vida se esvazia pela direita.

var horizontal := false:
	set(v):
		horizontal = v
		_resize()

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
		var offset := 2.0 + i * (segment_height + segment_gap)
		var color: Color = fill_color if i < value else empty_color
		if horizontal:
			draw_rect(Rect2(offset, 2.0, segment_height, segment_width), color)
		else:
			draw_rect(Rect2(2.0, size.y - offset - segment_height, segment_width, segment_height), color)


func _resize() -> void:
	var extent := Vector2(
		segment_width + 4.0,
		max_value * (segment_height + segment_gap) - segment_gap + 4.0
	)
	custom_minimum_size = Vector2(extent.y, extent.x) if horizontal else extent
	size = custom_minimum_size
	queue_redraw()
