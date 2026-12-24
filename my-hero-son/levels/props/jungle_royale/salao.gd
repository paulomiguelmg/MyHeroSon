extends "res://levels/props/jungle_royale/recepcao.gd"

@export var steps: PackedVector2Array
@export var ledges: PackedVector3Array

# Este nó entra antes do jogador. A câmera registra o enquadramento local no próprio _ready.
func _enter_tree() -> void:
	var lens: PlayerCamera = get_node("../Player/Camera2D")
	lens.position.y = -84

func _ready() -> void:
	super._ready()
	if DisplayServer.get_name() == "headless":
		set_process(false)


const WIDTH := 8640
const TITLES := {
	285: "SALÃO DE APOSTAS", 1140: "MESAS REAIS", 2400: "GALERIA DOS SETES",
	3180: "ROLETA IMPERIAL", 4328: "JARDIM DE INVERNO", 5200: "OURO VERDE",
	6550: "MESA DE DADOS", 8070: "SALA VIP"
}
var _center: Vector2
var _span: float

func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera or DisplayServer.get_name() == "headless":
		return
	_center = camera.get_screen_center_position()
	_span = get_viewport_rect().size.x * 0.5 + 40.0
	_panorama()
	for i in 18:
		var x := i * 480 + 240
		if _near(x, 300):
			_bay(x, _floor_y(x), i)
	_landmarks()
	for x: int in TITLES:
		if _near(x, 174):
			var y := _floor_y(x) - (195 if x < 7000 else 188)
			if x in [1140, 3180, 5200]:
				y -= 96
			_plaque(x, y, TITLES[x])
	for i in steps.size():
		var point := steps[i]
		var end := steps[i+1].x if i+1 < steps.size() else float(WIDTH)
		if point.x < _center.x+_span and end > _center.x-_span:
			_floor_strip(int(point.x), int(point.y), int(end))
	for ledge in ledges:
		if _near(ledge.x, ledge.z):
			platform(int(ledge.x), int(ledge.y), int(ledge.z), 12)

func _near(x: float, extra: float) -> bool:
	return absf(x - _center.x) < _span + extra

func _floor_y(x: int) -> int:
	var y := 688
	for step in steps:
		if x < step.x:
			break
		y = int(step.y)
	return y

func _panorama() -> void:
	var left := _center.x - _span
	var top := _center.y - 410
	var right := _center.x + _span
	draw_polygon([Vector2(left,top), Vector2(right,top), Vector2(right,top+850), Vector2(left,top+850)],
		[Color("070e28"), Color("070e28"), Color("319392"), Color("319392")])
	# A cidade recua atrás das janelas enquanto a arquitetura fica presa ao chão.
	var offset := _center.x - fposmod(_center.x*0.34,640)
	for i in range(-1,2):
		art("city",offset+i*640,_center.y-195,642,395,Color(0.57,0.75,0.9,0.44))
	for i in 50:
		var x := left + fposmod(i*173 - _center.x*0.45, _span*2)
		var y := top + 220 + fposmod(i*57 - t*7, 390)
		box(x,y,1,1,Color("ffdf95",0.46))

func _bay(x: int, y: int, index: int) -> void:
	var glass := Color("184050",0.61)
	if index in [2,4,5,10,13,16,17]:
		glass = Color("52213d",0.57)
	elif index in [6,8,9,11]:
		glass = Color("0b6557",0.48)
	box(x-240,-340,480,1190,glass)
	var center := Vector2(x,y-122)
	for radius in [223,214,198]:
		draw_arc(center,radius,PI,TAU,70,Color("0c2433"),8,true)
		draw_arc(center,radius,PI,TAU,70,Color("ba9159"),1.4,true)
	for i in range(-4,5):
		var ray := Vector2.from_angle(-PI/2+i*0.31)
		line(x,y-122,x+ray.x*198,y-122+ray.y*198,Color("dcb879",0.42),1.2)
		diamond(x+ray.x*207,y-122+ray.y*207,3,gold)
	for side: int in [-1,1]:
		var ax := x+side*164
		box(ax-2,y-255,5,267,Color("122937"))
		box(ax,y-255,1,267,Color("83d5be"))
	if index in [1,3,4,5,9,10,12,16]:
		box(x-212,y-40,424,40,Color("0e1b2b"))
		for row: int in [1,0]:
			var base := y-36-row*66
			box(x-212,base-68,424,70,Color("100e23",0.54))
			for j in 9:
				var slot := x-182+j*45
				art("jackpot",slot-24,base-49,48,51,Color(0.39,0.42,0.55))
				box(slot-12,base-32,22,13,Color("0a172ae0"))
			box(x-214,base,428,9,Color("071c23"))
			box(x-214,base,428,1,Color("a47746"))
			box(x-214,base+5,428,1,Color("57aca0"))
	else:
		_booth(x,y)
	for side: int in [-1,1]:
		var pillar := x+side*216
		box(pillar-22,-320,44,1170,Color("061e29"))
		for j in 4:
			box(pillar-17+j*10,-320,2,1170,Color("96703e"))
			box(pillar-17+j*10,-320,1,1170,Color("daae72"))
		draw_texture_rect_region(SPRITES["fachada"],Rect2(pillar-20,y-280,40,280),Rect2(144,482,110,422),Color(0.64,0.74,0.74))
		# Capitel escalonado, com o mesmo friso polido das varandas.
		draw_texture_rect_region(SPRITES["balcao"], Rect2(pillar-23,y-281,46,18),Rect2(404,447,276,218),Color(0.55,0.68,0.66))
		for dy in [-283,-265]:
			box(pillar-24,y+dy,48,4,Color("75452a"))
			box(pillar-24,y+dy,48,1,gold)
		draw_texture_rect_region(SPRITES["balcao"],Rect2(pillar-24,y-292,48,10),Rect2(391,398,308,46),Color(0.8,0.78,0.76))
		box(pillar-24,y-293,48,1,Color("d8a65a"))
		art("vine",pillar-32,y-270,17,106,Color(0.58,0.73,0.63))
		_leaf(pillar-22,y-43,48,42)
		if index in [0,6,8,13,16]:
			_chandelier(x+side*125,y-162)
	if index not in [0,6,8,13,16]:
		_chandelier(x,y-193)

func _leaf(x: int,y: int,w: int,h: int) -> void:
	# Duas metades espelhadas evitam cortar os ramos junto ao tampo do balcão.
	var mid := x + w*0.5
	for side: int in [-1,1]:
		draw_set_transform(Vector2(mid,y),0,Vector2(side,1))
		draw_texture_rect_region(SPRITES["balcao"],Rect2(-w*0.58,0,w*0.6,h*0.80),Rect2(33,285,119,185),Color(0.54,0.76,0.69))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(SPRITES["balcao"],Rect2(x+w*0.22,y+h*0.63,w*0.56,h*0.37),Rect2(402,399,294,321),Color(0.67,0.75,0.73))

func _booth(x: int,y: int) -> void:
	for j in [-1,1]:
		_leaf(x+j*119-45,y-147,86,88)
	art("balcao",x-185,y-181,370,253,Color(0.48,0.64,0.62))
	for i in 6:
		var cx := x-86+i*35
		for j in 3+i%3:
			ellipse(cx,y-94-j*2,6,2,Color("9b642c") if i%2 else Color("802039"))
			ellipse(cx,y-95-j*2,6,1,Color("ead295") if i%2 else Color("cd6263"))

func _chandelier(x: int,y: int) -> void:
	line(x,-320,x,y-45,gold,1.2)
	aura(x,y-5,79,91,Color("ffc47a"),0.77)
	for side: int in [-1,1]:
		for j in 3:
			var dx: int = side*(12+11*j)
			draw_arc(Vector2(x+dx*0.5,y-43),absf(dx*0.5),0,PI,16,Color("d5a856"),1.4,true)
			line(x+dx,y-43,x+dx,y-7-6*j,Color("edbe68"))
			diamond(x+dx,y-6-6*j,4,Color("ffde91"))
			diamond(x+dx,y-7-6*j,2,Color("fffbe1"))
	for j in 4:
		box(x-34+j*7,y-29+j*6,68-j*14,3,Color("9e562b"))
		box(x-34+j*7,y-29+j*6,68-j*14,1,Color("fff2b7"))
	diamond(x,y,8,Color("f7ad52"))
	diamond(x,y,5,Color("fff9d5"))
	aura(x,y,22,34,Color("ffcd82"),0.94)

func _plaque(x: int, y: int, title: String) -> void:
	var width := int(serif.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)+46
	var left := x-width*0.5
	for dx in [-1,1]:
		box(x+dx*(width*0.5-12),y-132,1,120,gold)
		diamond(x+dx*(width*0.5+1),y,10,Color("ac7434"))
	box(left-3,y-18,width+6,36,Color("291426"))
	box(left-1,y-16,width+2,32,Color("e4b469"))
	box(left,y-15,width,30,Color("083633"))
	for i in [-1,1]:
		diamond(x+i*(width*0.5-11),y,3,gold)
		box(x-53,y+i*13,106,1,Color("c8914a"))
	label(title,x,y+6,17,Color("ffedb4"),true)

func _landmarks() -> void:
	for x in [1136,3180,5200]:
		if _near(x,180):
			_wheel(x,_floor_y(x)-150, 106 if x==3180 else 84)
	if _near(6550,210):
		for dx: int in [-1,1]:
			draw_set_transform(Vector2(6550+dx*67,198), dx*0.22)
			draw_rect(Rect2(-36,-50,72,100),Color("251629"))
			draw_rect(Rect2(-34,-48,68,96),Color("d3bc89"))
			draw_rect(Rect2(-31,-45,62,90),Color("523344") if dx>0 else Color("153c43"))
			draw_rect(Rect2(-28,-42,56,84),Color("aa8754"),false,1.0)
			diamond(0,0,21,Color("c89254"))
			diamond(0,0,18,Color("681f30") if dx>0 else Color("0b2e3b"))
			diamond(0,0,11,Color("ffe596"))
			diamond(0,-29,4,gold)
			diamond(0,29,4,gold)
			label("A", -22,-30,11,gold,true)
			label("A",22,39,11,gold,true)
			draw_set_transform(Vector2.ZERO)
	for x in [1670,3780,5850,7470]:
		if _near(x,260):
			_staircase(x,_floor_y(x))
	if _near(4328,280):
		box(4188,191,280,244,Color("052631"))
		aura(4328,354,112,143,Color("2acbd8"),0.53)
		art("fachada",4103,133,450,344,Color(0.73,0.83,0.85))
		for dx: int in [-1,1]:
			var fx := 4328+dx*82
			aura(fx,334,36,104,Color("22f2dd"),0.72)
			for i in 24:
				var y := 265 + fmod(i*29+t*101,142)
				box(fx + i%8*3-10,y,1,16,Color("91fff6",0.38))
			_leaf(fx-40,370,77,61)
	for x in [32,8608]:
		if _near(x,100):
			var y := _floor_y(x)
			box(x-32,y-170,64,170,Color("051522"))
			for side in [-1,1]:
				box(x+side*29,y-170,2,170,gold)
				box(x+side*25,y-168,1,168,mint)
			label("RECEPÇÃO" if x==32 else "VIP", x, y-119, 9, gold)
			for i in 2:
				var direction := -1 if x==32 else 1
				var px: int = x+(i*8-6)*direction
				draw_polyline([Vector2(px,y-45),Vector2(px+6*direction,y-39),Vector2(px,y-33)],mint,2,true)

func _staircase(x: int,y: int) -> void:
	for i in 23:
		var sx := x-252+i*22
		var sy := y+48-i*6
		box(sx,sy,22,208,Color("321e32"))
		box(sx,sy,22,3,Color("bd8756"))
		box(sx,sy+3,22,2,Color("914352"))
		line(sx+10,sy,sx+10,sy-44,Color("a76b43"),2)
		diamond(sx+10,sy-44,3,gold)
	line(x-248,y+6,x+252,y-130,Color("edba66"),2)
	for j in 4:
		_leaf(x-226+j*120,y+10-j*32,70,54)

func _wheel(x: int, y: int, r: int) -> void:
	draw_set_transform(Vector2(x,y), t*0.19)
	for ring in [[1.0,"110f21"],[0.97,"c38a49"],[0.92,"52302b"],[0.88,"f7dc99"],[0.85,"153830"]]:
		draw_circle(Vector2.ZERO, r*float(ring[0]), Color(ring[1]))
	for i in 32:
		var angle := i*TAU/32.0
		var c := Color("842441") if i%2 else Color("10252f")
		draw_arc(Vector2.ZERO, r*0.72, angle, angle+0.195, 5, c, r*0.22,true)
		draw_line(Vector2.from_angle(angle)*r*0.61,Vector2.from_angle(angle)*r*0.85,gold,1.0)
		draw_circle(Vector2.from_angle(angle+0.095)*r*0.73,1.6,Color("fbe8bf"))
	draw_arc(Vector2.ZERO,r*0.61,0,TAU,64,gold,2,true)
	for i in 8:
		var v := Vector2.from_angle(i*PI/4)
		draw_line(v*r*0.22,v*r*0.5,gold,2.0)
		draw_circle(v*r*0.5,4,gold)
	draw_circle(Vector2.ZERO,r*0.29,Color("bb864a"))
	draw_circle(Vector2.from_angle(-t*1.4)*r*0.78,4,Color("ffffd0"))
	draw_set_transform(Vector2.ZERO)
	var rim := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 32:
		var v := Vector2.from_angle(i*TAU/32)
		rim.append(Vector2(x,y)+v*21.0)
		uv.append((Vector2(499,252)+v*62.0)/1024.0)
	draw_colored_polygon(rim, Color.WHITE, uv, SPRITES["fachada"])
	draw_arc(Vector2(x,y),21,0,TAU,40,gold,1.3,true)

func _floor_strip(x: int, y: int, end: int) -> void:
	var first := maxi(x, int(_center.x-_span))
	var last := mini(end, int(_center.x+_span))
	var w := last-first
	box(first,y,w,720,Color("081b2a"))
	draw_polygon([Vector2(first,y),Vector2(last,y),Vector2(last,y+150),Vector2(first,y+150)],
		[Color("385863"), Color("385863"),Color("081b2a"),Color("081b2a")])
	for i in range(first-posmod(first,64),last,64):
		var top := clampi(i,first,last)
		line(top,y,clampi(i-47,first,last),y+173,Color("142836"),1.5)
	for dy in [27,50,80,120]:
		box(first,y+dy,w,1,Color("a6fdef",0.21))
	for j in range(first-posmod(first,160),last,160):
		if j > x+28 and j < end-28:
			aura(j,y+26,30,58,Color("ffce84"),0.36)
	box(first,y,w,2,Color("aaeee2"))
	box(first,y+2,w,9,Color("8d1831"))
	box(first,y+3,w,2,Color("c93e50"))
	box(first,y+11,w,1,Color("ffdc87"))
	for j in range(first-posmod(first,32),last,32):
		if j>=first:
			diamond(j,y+6,2,gold)
	if x > 0 and _floor_y(x-1)>y and _near(x,60):
		platform(x,y,48,_floor_y(x-1)-y)
	if end<WIDTH and _floor_y(end)>y and _near(end,60):
		platform(end-48,y,48,_floor_y(end)-y)
