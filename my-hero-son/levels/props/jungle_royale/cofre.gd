extends "res://levels/props/jungle_royale/salao.gd"

const VAULT_WIDTH := 5760
const INK := Color("0c1425")
const COPPER := Color("a96639")
const IVORY := Color("ffe4a0")
const BRASS := Color("d79a48")
const COLUMNS := [48,680,1216,1544,1952,2352,2584,3024,3328,3704,4184,4432,4816,5224,5670]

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
			[3380,135,"TESOURO"],[4040,71,"RESERVA"],[4690,79,"ÚLTIMA GUARDA"],[5330,127,"SANTUÁRIO"]]:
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
	box(5224,0,536,280,Color("102b43"))
	aura(5490,134,188,169,Color("6ad3d4"),0.9)
	draw_circle(Vector2(5490,144),49,Color("ffe8ad"))
	for i in 23:
		var x := 5224+i*23
		var h := 32 + (i*37)%53
		draw_rect(Rect2(x,232-h,24,h),Color("0e2733"))
		if i%3 == 0:
			line(x+9,232-h,x+9,217-h,INK,2)
		for j in 3:
			box(x+4+j*5,237-h,2,3,Color("5d9484"))
	for r in [183,189,201]:
		draw_arc(Vector2(5484,258),r,PI,TAU,96,INK,6,true)
		draw_arc(Vector2(5484,258),r,PI,TAU,96,gold,1.5,true)
	for i in 7:
		art("canopy",5170+i*90,175+sin(i*2.1)*19,187,102,Color("3d837d"))
	for j in 11:
		box(5230,234+j*4,512,4,Color("1c5160"))
		var px := 5422+fposmod(j*37+sin(t*2+j)*19,128)
		box(px,235+j*4,24+j%3*14,1,Color("97e3d2"))
	for x in [5300,5616]:
		_leaf(x-48,190,96,82)
		art("vine",x-9,42,31,78,Color("76ae87"))
	box(5692,119,68,153,INK)
	for x in [5694,5701,5740,5747]:
		box(x,121,3,151,BRASS)
		box(x,121,1,151,IVORY)
	diamond(5720,166,14,gold)
	diamond(5720,166,10,Color("7e233b"))
	for j in 3:
		var x := 5712+j*8
		draw_polyline([Vector2(x,223),Vector2(x+7,230),Vector2(x,237)],mint,2,true)
