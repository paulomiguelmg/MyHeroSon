extends Node2D
## Cidade ao fundo com efeito de profundidade (parallax).

var level_width := 2048.0
var _buildings: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := 0.0
	while x < level_width * 0.3 + 520.0:
		var w := rng.randf_range(24, 56)
		var h := rng.randf_range(50, 150)
		_buildings.append(Rect2(x, 270.0 - h, w, h))
		x += w + rng.randf_range(2, 10)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		position.x = -(cam.get_screen_center_position().x - 240.0) * 0.3


func _draw() -> void:
	draw_circle(Vector2(380, 60), 26.0, Color("2a2f52"))
	for r in _buildings:
		draw_rect(r, Color("161a30"))
		var wy: float = r.position.y + 8.0
		while wy < 260.0:
			var wx: float = r.position.x + 5.0
			while wx < r.end.x - 6.0:
				if int(wx * 7.0 + wy * 3.0) % 5 == 0:
					draw_rect(Rect2(wx, wy, 3, 4), Color("3a3560"))
				wx += 8.0
			wy += 12.0
