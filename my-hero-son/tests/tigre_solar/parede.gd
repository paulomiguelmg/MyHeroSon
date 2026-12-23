extends StaticBody2D
## Parede de treino no final da Avenida. A origem fica no centro do bloco.
const FONT := preload("res://assets/fonts/silkscreen.ttf")


func _draw() -> void:
	draw_rect(Rect2(-32, -80, 64, 160), Color("#101728"))
	for side: int in [-1, 1]:
		var x := side * 27.0
		draw_rect(Rect2(x - 4, -77, 8, 157), Color("#314968"))
		draw_rect(Rect2(x - 1, -77, 2, 157), Color("#587494"))
		for i in 10:
			draw_rect(Rect2(x - 3, -73 + 16*i, 6, 2), Color("#8fd7fb"))
	for i in 5:
		draw_rect(Rect2(-21, -76 + i*31, 42, 29), Color("#1c2b45"))
		draw_rect(Rect2(-19, -75 + i*31, 38, 2), Color("#34496a"))
		if i == 0:
			draw_string(FONT, Vector2(-18, -54), "04", HORIZONTAL_ALIGNMENT_CENTER, 36, 18, Color("#a4c5df"))
		else:
			for j in 2:
				var y := -68 + i*31 + 7*j
				draw_polyline(PackedVector2Array([Vector2(-9,y+5), Vector2(0,y), Vector2(9,y+5)]),
						Color("#62dbff") if j == 0 else Color("#3384ac"), 2.0)
	draw_rect(Rect2(-32, -80, 64, 3), Color("#97dafa"))
