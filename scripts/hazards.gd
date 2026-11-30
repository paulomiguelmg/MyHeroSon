extends Area2D
## Espinhos (kind = "spikes") ou o ponto de chegada da fase (kind = "goal").

signal reached

var kind := "spikes"
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	if kind == "spikes":
		shape.size = Vector2(14, 6)
		col.position = Vector2(0, 5)
	else:
		shape.size = Vector2(12, 24)
		col.position = Vector2(0, -4)
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_t += delta
	if kind == "spikes":
		for b in get_overlapping_bodies():
			if b.is_in_group("player"):
				b.take_damage(4, global_position.x)
	else:
		queue_redraw()


func _on_body_entered(body) -> void:
	if kind == "goal" and body.is_in_group("player"):
		reached.emit()


func _draw() -> void:
	if kind == "spikes":
		for i in 3:
			var x := -8.0 + i * 16.0 / 3.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, 8), Vector2(x + 2.67, 1), Vector2(x + 5.33, 8)]), Color("b8c0d8"))
	else:
		var glow := Color("7fd1b9")
		glow.a = 0.35 + 0.25 * sin(_t * 4.0)
		draw_circle(Vector2(0, -4), 14.0, glow)
		draw_rect(Rect2(-5, -16, 10, 24), Color("7fd1b9"))
		draw_rect(Rect2(-3, -14, 6, 20), Color("e8fff8"))
