extends "res://levels/props/jungle_royale/salao.gd"

const VIP_WIDTH := 5760
@onready var wheel := get_node("../Roleta")

func _enter_tree() -> void:
	get_node("../Player/Camera2D").position.y = -52

func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera or DisplayServer.get_name() == "headless":
		return
	_center = camera.get_screen_center_position()
	_span = get_viewport_rect().size.x * 0.5 + 40.0
	_panorama()
	for i in 12:
		var x := i * 480 + 240
		if _near(x, 300):
			_window(x, _floor_y(x), i)
	for item in [[318,23,"SALA VIP"], [1510,91,"CAMAROTES"], [2656,96,"GRANDE ROLETA"],
			[3740,150,"SALÃO DE COPAS"], [4640,153,"GALERIA DE CRISTAL"], [5500,171,"JARDIM IMPERIAL"]]:
		if _near(item[0],184):
			_plaque(item[0],item[1],item[2])
	if _near(2656,260):
		_roulette()
	for i in steps.size():
		var p := steps[i]
		var end := steps[i+1].x if i+1 < steps.size() else float(VIP_WIDTH)
		if p.x < _center.x+_span and end > _center.x-_span:
			_floor_strip(int(p.x), int(p.y), int(end))
			if end == 2368 or p.x == 2944:
				var edge := 2320 if end == 2368 else 2944
				for j in 6:
					platform(edge,224+j*64,48,64)
			if p.x == 4352 or p.x == 4896:
				platform(p.x,p.y,64,64)
	for ledge in ledges:
		if _near(ledge.x,ledge.z):
			platform(ledge.x,ledge.y,ledge.z,12)

func _window(x: int, floor_y: int, index: int) -> void:
	var y := floor_y
	if index == 5:
		y = 278
	var rose := index in [0,1,2,4,7]
	var color := Color("53213d") if rose else Color("084350")
	box(x-240,-330,480,1050,Color(color,0.68))
	var middle := Vector2(x,y-80)
	for i in range(-6,7):
		var ray := Vector2.from_angle(-PI/2+i*0.23)
		draw_line(middle,middle+ray*202,Color("eecc853f"),1.3,true)
	for r in [178,185,203]:
		draw_arc(middle,r,PI,TAU,72,Color("08182a"),8,true)
		draw_arc(middle,r,PI,TAU,72,Color("b78451"),1.5,true)
	for j in range(-5,6):
		var point := middle + Vector2.from_angle(-PI/2 + j*.25)*194
		diamond(point.x,point.y,4,Color("d7ac69"))
	for side: int in [-1,1]:
		var px := x+side*216
		var bottom := _floor_y(px)
		draw_set_transform(Vector2(px, y-195),0,Vector2(-side,1))
		for i in 13:
			var w := 74-4*i
			var tone := Color("401531").lightened(0.17*pow(sin(i*.83),2))
			if not rose:
				tone = Color("092339").lightened(0.12*pow(sin(i*.83),2))
			draw_colored_polygon([Vector2(0,-175),Vector2(w,-175),Vector2(w*.45,130),
				Vector2(0,164)],tone)
		draw_set_transform(Vector2.ZERO)
		box(px-21,-330,42,1030,Color("0a1426"))
		draw_texture_rect_region(SPRITES["fachada"],Rect2(px-20,y-330,40,330+bottom-y),
			Rect2(144,482,110,422),Color("beb7ab"))
		for h in [0,7,14]:
			box(px-22,bottom-237+h,44,4,Color("805230"))
			box(px-22,bottom-237+h,44,1,gold)
		_leaf(px-22,bottom-42,46,42)
		_chandelier(x+side*137,y-144)
	if index != 5:
		if index in [0,1,2,3,6,7,11]:
			_booth(x,y)
		if index in [4,8,9,10,11]:
			_glass(x,y,index)
		return
	for side: int in [-1,1]:
		draw_set_transform(Vector2(x+side*76,578),side*.23,Vector2(side,1))
		draw_texture_rect_region(SPRITES["balcao"],Rect2(-106,-60,166,90),Rect2(101,342,439,390),Color("8597a0"))
		draw_set_transform(Vector2.ZERO)

func _glass(x: int,y: int,index: int) -> void:
	var crack := Vector2(x+58 if index%2==0 else x-48,y-188)
	for i in 9:
		var v := Vector2.from_angle(i*TAU/9)
		var knee := crack+v*(48+i%3*9)
		var tip := knee+v.rotated(.27 if i%2 else -.25)*(54+i*4)
		draw_polyline([crack,knee,tip],Color("abebe994"),1.0,true)
		draw_line(knee,knee+v.rotated(-.53)*28,Color("a1dddd73"),.8,true)
		if i%3 == 0:
			draw_colored_polygon([crack,knee,knee+v.rotated(1.95)*32],Color("9ad2d62e"))
	for i in 4:
		art("vine",crack.x-48+i*26,crack.y-26,24,68+i%3*23,Color("88c7ac"))
	art("fern",crack.x-66,crack.y-57,132,61,Color("98d7b1"))
	for i in 3:
		art("canopy",x-212+i*129,y-263-23*(i%2),178,90,Color("78ae96"),i==1)

func _roulette() -> void:
	var center: Vector2 = wheel.position
	_wheel(center.x,center.y,166,wheel.angle)
	for j in 3:
		draw_arc(center, 54+j*3, 0, TAU, 80, [Color("9a6634"),Color("f7d889"),Color("63361f")][j],2,true)
	for i in 24:
		var a: float = wheel.angle + i*TAU/24
		var at := center+Vector2.from_angle(a)*152
		draw_set_transform(at,a)
		draw_polyline([Vector2(-4,-3),Vector2(0,2),Vector2(4,-3)],Color("6f4627"),1.8,true)
	draw_set_transform(Vector2.ZERO)
	for pad in wheel.pads:
		var pt: Vector2 = center+pad.position
		platform(pt.x-46,pt.y,92,12)
		diamond(pt.x,pt.y+6,5,Color("ffd47e"))
		diamond(pt.x,pt.y+6,3,Color("7c1335"))
