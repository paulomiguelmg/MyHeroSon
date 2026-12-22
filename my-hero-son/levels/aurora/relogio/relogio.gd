extends Node2D
## As lajes só têm colisão por cima. O jogador pode subir pelos destroços.
const LAJE := preload("../laje.gd")
# Coluna inicial, largura em células, fila, tempo de reação em centésimos.
const FRAGILE := [Vector4i(12,6,92,84), Vector4i(24,5,73,70),
		Vector4i(10,5,29,72), Vector4i(20,6,17,76)]


func _ready() -> void:
	var hero: Player = $"../Player"
	for spec: Vector4i in FRAGILE:
		var deck := LAJE.new()
		deck.name = "Laje%d" % spec.z
		deck.position = Vector2(spec.x*16 + spec.y*8, spec.z*16)
		deck.setup(hero, spec.y*16., spec.w*.01, spec.z)
		add_child(deck)
	queue_redraw()


# Lê as superfícies do próprio TileMap. A borda de luz termina onde acaba
# a colisão, inclusive nos dois cantos de cada poço de salto.
func _draw() -> void:
	var map: TileMapLayer = $"../Ground"
	for cell in map.get_used_cells():
		if cell.x < 2 or cell.x >= 38 or cell.y < 4 or cell.y > 135:
			continue
		if map.get_cell_source_id(cell + Vector2i.UP) != -1:
			continue
		var p := Vector2(cell*16)
		var beam := map.get_cell_atlas_coords(cell).y == 4
		var h := 12 if beam else (16 if cell.y == 121 and cell.x >= 33 else 24)
		draw_rect(Rect2(p, Vector2(16,h)), Color("091123"))
		draw_rect(Rect2(p+Vector2(0,3), Vector2(16,3)), Color("53789c"))
		draw_rect(Rect2(p+Vector2(0,1), Vector2(16,2)), Color("b9f2ff"))
		draw_rect(Rect2(p+Vector2(3,7), Vector2(10,2)), Color("26374d"))
		draw_rect(Rect2(p+Vector2(1,4), Vector2(1,5)), Color("112336"))
		if h == 24:
			draw_rect(Rect2(p+Vector2(0,12),Vector2(16,6)),Color("253650"))
			draw_rect(Rect2(p+Vector2(1,14),Vector2(2,2)),Color("7894ac"))
		for side in [-1, 1]:
			if map.get_cell_source_id(cell + Vector2i(side,0)) != -1:
				continue
			if beam:
				_bracket(p+Vector2(8,12),side)
			var edge := p + Vector2(0 if side < 0 else 9,0)
			draw_rect(Rect2(edge,Vector2(7,h-2)),Color("824524"))
			draw_rect(Rect2(edge,Vector2(7,4)),Color("ffe0a2"))
			draw_rect(Rect2(edge+Vector2(2,5),Vector2(3,h-8)),Color("ffab45"))
	for origin: Vector2 in [Vector2(480,1600),Vector2(112,832)]:
		var depth := 240 if origin.x == 480 else 112
		draw_rect(Rect2(origin+Vector2(0,24),Vector2(48,depth-24)),Color("0c182c"))
		for i in [3,39]:
			draw_rect(Rect2(origin+Vector2(i,18),Vector2(6,depth-21)),Color("476285"))
			draw_rect(Rect2(origin+Vector2(i+2,18),Vector2(2,depth-25)),Color("92cef1"))
		for j in range(35,depth-9,27):
			var tip := origin+Vector2(24,j)
			draw_polyline(PackedVector2Array([tip+Vector2(-9,6),tip,tip+Vector2(9,6)]), Color("6fe1ff"),3.)
	# Longarinas da base e do bloco fechado no canto do segredo.
	for wall: Rect2i in [Rect2i(0,2184,640,56),Rect2i(480,1960,32,136),
			Rect2i(592,2040,48,200),Rect2i(528,1936,80,16)]:
		draw_rect(wall, Color("091123"))
		draw_rect(wall.grow(-3), Color("253752"))
		draw_rect(wall.grow(-5), Color("101d34"))
		for x in range(wall.position.x+7,wall.end.x-6,16):
			draw_rect(Rect2(x,wall.position.y+6,2,wall.size.y-12),Color("32415a"))
	draw_rect(Rect2(528,1936,80,2), Color("b9f2ff"))
	for y in [161,1937]:
		for j in 3:
			var a := Vector2(550+j*13,y+18)
			draw_line(a,a+Vector2(6,-10),Color("d89541"),3.)


func _bracket(p: Vector2, side: int) -> void:
	var support := p - Vector2(side*12,0)
	var end := support + Vector2(0,17)
	draw_line(support,end, Color("0c1529"),5)
	draw_line(p,end, Color("0a1226"),5)
	draw_line(p,end, Color("476481"),2)
	draw_circle(end,3,Color("0c1529"))
	draw_circle(end,1,Color("7a92ad"))
