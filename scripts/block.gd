extends StaticBody2D
## Faixa horizontal de blocos sólidos do cenário.

const TILE := 16

var width_tiles := 1
var surface: Array = []  # true quando o bloco tem espaço vazio em cima


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width_tiles * TILE, TILE)
	col.shape = shape
	col.position = shape.size * 0.5
	add_child(col)


func _draw() -> void:
	for i in width_tiles:
		var o := Vector2(i * TILE, 0)
		draw_rect(Rect2(o, Vector2(TILE, TILE)), Color("2b2f45"))
		draw_rect(Rect2(o + Vector2(1, 1), Vector2(TILE - 2, TILE - 2)), Color("4b5275"))
		draw_rect(Rect2(o + Vector2(3, 3), Vector2(2, 2)), Color("2b2f45"))
		draw_rect(Rect2(o + Vector2(TILE - 5, TILE - 5), Vector2(2, 2)), Color("2b2f45"))
		if i < surface.size() and surface[i]:
			draw_rect(Rect2(o, Vector2(TILE, 3)), Color("7fd1b9"))
