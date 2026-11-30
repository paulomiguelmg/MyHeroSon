extends Node2D
## Pequena explosão visual.

var color := Color.WHITE
var max_radius := 16.0
var duration := 0.35
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := _t / duration
	var c := color
	c.a = 1.0 - k
	draw_arc(Vector2.ZERO, max_radius * k, 0.0, TAU, 24, c, 2.0)
	for i in 8:
		var a := TAU * i / 8.0
		draw_circle(Vector2.from_angle(a) * max_radius * k * 0.8, 2.0, c)
