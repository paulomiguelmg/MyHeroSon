extends Node2D
## Gotas em coordenadas do mundo, sem interferência no HUD.
var crater := Vector2.ZERO
var elevated := Vector2.ZERO
var clock := 0.
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var origin := -get_canvas_transform().origin
	for i in 135:
		var near := i%4 == 0
		var y := fposmod(i*97.33 + clock*(303. if near else 176.), 560.) - 208.
		var x := origin.x + fposmod(i*241.23 - y*.18 - origin.x,660.) - 10.
		var p := Vector2(x,y).floor()
		draw_line(p, p+Vector2(-1,6 if near else 3), Color(.63,.86,1.,.26 if near else .13))
		if y > 339. and (x < elevated.x or x >= elevated.y) and (x < crater.x or x >= crater.y):
			draw_line(Vector2(x-1,352),Vector2(x+2,352),Color(.69,.94,1.,.53))
