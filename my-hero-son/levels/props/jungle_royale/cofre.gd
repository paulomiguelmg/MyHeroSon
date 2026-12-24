extends "res://levels/props/jungle_royale/salao.gd"

const SANCTUARY := preload("res://assets/backgrounds/tiger_sanctuary.png")
const VAULT_WIDTH := 5760
const INK := Color("0c1425")
const COPPER := Color("a96639")
const IVORY := Color("ffe4a0")
const BRASS := Color("d79a48")
const COLUMNS := [48,680,1216,1544,1952,2352,2584,3024,3328,3704,4184,4432,4816,5224,5670]

@onready var _hero: Player = $"../Player"

func _draw() -> void:
	var lens := get_viewport().get_camera_2d()
	if not lens or DisplayServer.get_name() == "headless":
		return
	_center = lens.get_screen_center_position()
	_span = get_viewport_rect().size.x * 0.5 + 40
	_panorama()
	box(0,-80,VAULT_WIDTH,550,Color("130f20e6"))
	for i in 13:
		var x := 192+i*408
		if not _near(x,230):
			continue
		var y := _floor_y(x)
		_vault_wall(x,y,i)
		if i in [0,4,6,9]:
			_dial(x,y-118,i==0)
		else:
			_bullion(x,y)
		if i in [1,3,5,7,10,12]:
			_chandelier(x,y-155)
	if _near(5500,360):
		_sanctuary()
	for x: int in COLUMNS:
		if _near(x,86):
			_pillar(x,_floor_y(x))
	if _center.y < get_viewport_rect().size.y * 0.5:
		box(-160,-320,VAULT_WIDTH+320,321,INK)
		for h in [-28,-11,-4]:
			box(0,h,VAULT_WIDTH,3,COPPER)
			box(0,h,VAULT_WIDTH,1,IVORY)
		for x: int in COLUMNS:
			if _near(x,86):
				box(x-24,-16,48,18,INK)
				box(x-25,-14,50,4,BRASS)
				box(x-24,-7,48,4,COPPER)
	for plate in [[345,85,"COFRE"],[1000,75,"BARRAS DE OURO"],[2024,129,"SUBSOLO"],
			[3380,135,"TESOURO"],[4040,71,"RESERVA"],[4690,79,"ÚLTIMA GUARDA"],[5010,86,"SANTUÁRIO"]]:
		if _near(plate[0],160):
			_plaque(plate[0],plate[1],plate[2])
	for i in steps.size():
		var pt := steps[i]
		var end := int(steps[i+1].x) if i+1 < steps.size() else VAULT_WIDTH
		if pt.x < _center.x+_span and end > _center.x-_span:
			_floor_strip(int(pt.x),int(pt.y),end)
			if pt.x in [800,1264,4432,4816]:
				platform(int(pt.x),int(pt.y),end-int(pt.x),64)
	for ledge in ledges:
		if _near(ledge.x,ledge.z):
			platform(int(ledge.x),int(ledge.y),int(ledge.z),12)

func _vault_wall(x: int,y: int,i: int) -> void:
	box(x-204,-16,408,430,Color("292036") if i%2 else Color("112c39"))
	for j in 12:
		var px := x-195+j*33
		for k in 7:
			var py := y-36*(k+1)
			box(px,py,32,35,INK)
			box(px+1,py+1,30,32,Color("664534") if i%2 else Color("274149"))
			box(px+2,py+2,28,30,Color("271d2b") if i%2 else Color("0d2432"))
			box(px+9,py+10,14,5,Color("a16d3f"))
			box(px+10,py+10,12,1,gold)
			draw_circle(Vector2(px+16,py+21),2.2,COPPER)
			draw_circle(Vector2(px+16,py+21),1,INK)
	for h in [y-108,y-216]:
		box(x-204,h-3,408,6,INK)
		box(x-204,h-2,408,1,COPPER)
	box(x-204,-50,408,100,Color("0b1827"))
	for h in [15,20,36,41]:
		box(x-204,h,408,2,COPPER)
		box(x-204,h,408,1,gold)

func _pillar(x: int,y: int) -> void:
	draw_texture_rect_region(SPRITES["fachada"],Rect2(x-22,-12,44,y+12),Rect2(144,482,110,422),Color("b3a57d"))
	for h in [27,34,y-57,y-49]:
		box(x-24,h,48,6,INK)
		box(x-24,h+1,48,4,COPPER)
		box(x-24,h+1,48,1,IVORY)
	diamond(x,111,8,COPPER)
	diamond(x,111,6,gold)
	diamond(x,111,4,Color("791d38"))
	if x%3 == 0 or x>4800:
		_leaf(x-30,y-55,60,55)
		art("vine",x-32,33,38,86,Color("83b386"))

func _dial(x: int,y: int,broken: bool) -> void:
	var hub := Vector2(x,y)
	var dim := Color("d7a462") if broken else Color("977150")
	for pair in [[117,INK],[113,dim],[110,INK],[103,COPPER],[98,INK],[88,Color("314451")]]:
		draw_circle(hub,pair[0],pair[1])
	for i in 40:
		var v := Vector2.from_angle(i*TAU/40)
		draw_line(hub+v*92,hub+v*(100 if i%5 else 107),dim,2,true)
		if i%5==0:
			draw_circle(hub+v*106,4,INK)
			draw_circle(hub+v*106,2.5,dim)
	for r in [77,69,48]:
		draw_arc(hub,r,0,TAU,80,dim,1.6,true)
	for i in 8:
		var a := TAU*i/8 + 0.24
		draw_set_transform(hub,a)
		draw_rect(Rect2(26,-8,52,16),INK)
		draw_rect(Rect2(28,-5,49,10),dim)
		draw_rect(Rect2(28,-4,49,2),Color("fadd92"))
		draw_rect(Rect2(77,-10,9,20),COPPER)
	draw_set_transform(Vector2.ZERO)
	draw_circle(hub,36,INK)
	draw_arc(hub,32,0,TAU,48,dim,3,true)
	draw_circle(hub,24,Color("732038"))
	diamond(x,y,16,dim)
	diamond(x,y,11,INK)
	if broken:
		# A porta saiu do eixo. Os dentes abertos dão passagem às raízes.
		for i in 5:
			var v := Vector2.from_angle(2.6+i*0.34)
			var tip := hub+v*122
			var elbow := hub+v.rotated(0.21)*72
			draw_polyline([tip,elbow,hub+v*36],INK,9,true)
			draw_polyline([tip,elbow,hub+v*36],Color("397d58"),4,true)
			art("vine",tip.x-16,tip.y,37,73,Color("8dbc7f"),i%2==0)
		_leaf(x-113,y+36,88,82)

func _bullion(x: int,y: int) -> void:
	for row in 2:
		var base := y-12-row*102
		box(x-168,base,336,10,INK)
		box(x-168,base,336,2,BRASS)
		for stack in 3:
			var start := x-160+stack*111
			for tier in range(3+(stack+row)%2):
				for j in 4-tier:
					var px := start+j*26+tier*13
					var py := base-10-tier*11
					draw_colored_polygon([Vector2(px,py+10),Vector2(px+4,py),Vector2(px+21,py),Vector2(px+25,py+10)],Color("8c5429"))
					box(px+4,py+1,17,8,Color("cc8535"))
					box(px+4,py,17,2,IVORY)
					box(px+9,py+4,7,2,COPPER)
	# Vidro fumê entre o ouro e a pista.
	box(x-175,y-185,350,185,Color("120e27a0"))
	for side: int in [-1,1]:
		box(x+side*175,y-185,2,185,BRASS)
		draw_colored_polygon([Vector2(x+side*80,y-185),Vector2(x+side*120,y-185),
			Vector2(x+side*33,y),Vector2(x-side*7,y)],Color("ecf3fd0d"))

func _sanctuary() -> void:
	# A mesma estátua da arena, vista de longe através da comporta.
	var drift := clampf((VAULT_WIDTH - 320.0 - _center.x) * 0.07, 0.0, 27.0)
	var vista := Rect2(5196 + drift, 52, 504, 284)
	box(5224, 0, 536, 272, INK)
	var scale_factor := SANCTUARY.get_size().x / vista.size.x
	var window := Rect2(5244, 52, 407, 182)
	var crop := Rect2((window.position - vista.position) * scale_factor, window.size * scale_factor)
	draw_texture_rect_region(SANCTUARY, window, crop, Color("ceecf5"))
	# Moldura de latão. Deixa os olhos, a lua e as quedas d'água livres.
	for h: int in [25, 38, 50]:
		box(5224, h, 536, 4, COPPER)
		box(5224, h, 536, 1, IVORY)
	for x: int in [5245, 5649]:
		var side := 1 if x == 5245 else -1
		for span: int in [50, 38, 26]:
			var a := Vector2(x, 54 + span)
			var b := Vector2(x + span * side, 54)
			draw_line(a, b, INK, 8, true)
			draw_line(a, b, BRASS, 2, true)
		art("vine", x - 24, 34, 50, 104, Color("76ae87"), side < 0)
		art("vine", x + side * 24 - 12, 39, 24, 48, Color("93ba82"))
	for ratio: float in [0.266, 0.730]:
		var fall_x := vista.position.x + vista.size.x * ratio
		for i in 9:
			var y := 176.0 + fposmod(t * 68.0 + i * 17.0, 53.0)
			var opacity := sin(PI * (y - 176.0) / 53.0)
			box(fall_x + (i * 5) % 9 - 4, y, 0.9, 6, Color(0.77, 0.97, 1.0, opacity * 0.36))
		aura(fall_x, 232, 38, 12, Color("69deed"), 0.6)
	# Reflexo quebrado em faixas. As ondas acabam na borda do piso sólido.
	box(5245, 234, 405, 38, Color("082c3e"))
	for j in 19:
		var wave := sin(t * 2.3 + j * 2.1) * (1.0 + j * 0.27)
		var source := Rect2(49 - drift + wave, 181 - j * 3, 405, 2)
		source = Rect2(source.position * scale_factor, source.size * scale_factor)
		draw_texture_rect_region(SANCTUARY, Rect2(5245, 234 + j * 2, 405, 2), source, Color("72ccdc92"))
		var shimmer := 5579 + drift + sin(t * 1.6 + j * 3.7) * 14
		box(shimmer, 235 + j * 2, 9 + j % 3 * 4, 0.8, Color("90eae35c"))
	for x: int in [5282, 5615]:
		_leaf(x - 47, 188, 94, 84)
		for i in 5:
			var sx := x + cos(t * 0.65 + i * 4) * 37
			var sy := 167 + sin(t * 0.8 + i * 5) * 24
			draw_circle(Vector2(sx, sy), 1, Color(1, 0.9, 0.52, 0.5 + 0.4 * sin(i + t * 2)))
	_sanctuary_door()


func _sanctuary_door() -> void:
	# A fresta abre quando Miguel se aproxima. A saída física continua em X 5720.
	const CENTER := 5720
	var open := smoothstep(5580, 5688, _hero.position.x)
	var gap := roundi(open * 20)
	box(5690, 0, 70, 272, INK)
	for h: int in [25, 38, 50, 123, 131]:
		box(5690, h, 70, 4, COPPER)
		box(5690, h, 70, 1, IVORY)
	diamond(CENTER, 91, 22, BRASS)
	diamond(CENTER, 91, 19, Color("082a34"))
	diamond(CENTER, 91, 12, gold)
	diamond(CENTER, 91, 9, Color("831c34"))
	draw_texture_rect_region(SANCTUARY, Rect2(5698, 146, 44, 126),
		Rect2(117, 245, 161, 465), Color("9ed2e1"))
	for side: int in [-1, 1]:
		var edge := CENTER + side * gap
		var left := edge if side == 1 else CENTER - 23
		var width := 23 - gap
		box(left, 146, width, 126, Color("10333c"))
		box(edge - 1, 146, 2, 126, BRASS)
		for j in 3:
			var inset := 4 + j * 5
			if width > inset + 1:
				box(edge + side * inset, 151 + j * 7, 1, 111 - j * 14, COPPER)
		var post := CENTER + side * 26
		box(post - 3, 139, 6, 133, COPPER)
		box(post - 1, 139, 2, 133, IVORY)
		for y: int in [146, 261]:
			diamond(post, y, 6, BRASS)
			diamond(post, y, 3, INK)
	box(5693, 138, 54, 6, BRASS)
	box(5693, 138, 54, 1, IVORY)
	if gap > 0:
		aura(CENTER, 264, gap * 1.3, 7, mint, 0.65 * open)
