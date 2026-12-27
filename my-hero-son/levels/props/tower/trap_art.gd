class_name TowerTrapArt
extends Node2D

## As folhas e as rodas acompanham o sinal físico de cada mecanismo.
const SAW := preload("res://assets/sprites/vertice/serra.png")
const DOOR := preload("res://assets/sprites/vertice/porta.png")
const CART := preload("res://assets/sprites/vertice/carrinho.png")
const INK := Color("120f20")
const BRASS := Color("b2602e")
const EDGE := Color("ffdc81")
const PEARL := Color("fff6d4")
const RED := Color("cc3832")
const IRON := Color("43445b")
const SILVER := Color("a0c6d4")

@onready var trap := get_parent() as TowerTrap


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var spent := trap.phase == TowerTrap.Phase.SPENT
	var windup := trap.phase == TowerTrap.Phase.WARN
	var t := trap.elapsed
	match trap.kind:
		TowerTrap.Kind.DOOR:
			_door(windup, spent, t)
		TowerTrap.Kind.CART:
			if not spent:
				_cart(windup, t)
		TowerTrap.Kind.SAW:
			_saw(windup, t)
	if spent and t < 0.65:
		_fragments(t)


func _panel(x: float, y: float, w: float, h: float, c: Color) -> void:
	var rect := Rect2(x, y, w, h)
	draw_rect(rect, INK)
	draw_rect(rect.grow(-1.5), c.darkened(0.42))
	draw_rect(rect.grow(-2.5), c)
	draw_line(Vector2(x+2, y+2), Vector2(x+w-2, y+2), c.lightened(0.55), 1.4)


func _door(warn: bool, spent: bool, t: float) -> void:
	draw_rect(Rect2(-34,-88,68,88), INK)
	draw_texture_rect_region(DOOR,Rect2(-40,-93,80,16),Rect2(10,31,620,96))
	draw_texture_rect_region(DOOR,Rect2(-40,-77,20,77),Rect2(10,127,155,483))
	draw_texture_rect_region(DOOR,Rect2(20,-77,20,77),Rect2(475,127,155,483))
	if spent:
		for i in 6:
			draw_line(Vector2(-25+i*9, -82), Vector2(-23+i*9, -73+5*sin(i*34.0)), IRON, 2)
			draw_line(Vector2(-25+i*9, -2), Vector2(-22+i*9, -4-4*cos(i*45.0)), BRASS, 5)
		return
	var loosen := t / TowerTrap.DOOR_DELAY if warn else 0.0
	for s: int in [-1, 1]:
		var shift := s * (loosen * 4.0 + sin(t*48)*loosen*2)
		draw_set_transform(Vector2(shift, -loosen*absf(sin(t*27))*3), -s*loosen*0.045)
		var x := -20 if s < 0 else 0
		var start := 165 if s < 0 else 320
		draw_texture_rect_region(DOOR, Rect2(x,-77,20,77), Rect2(start,127,155,483))
	draw_set_transform(Vector2(0, -loosen*absf(sin(t*44))*3), loosen*sin(t*44)*0.18)
	_panel(-30,-42,60,11,RED)
	for i in 7:
		draw_line(Vector2(-27+i*8,-33), Vector2(-22+i*8,-40), INK, 3)
	draw_circle(Vector2(0,-36),9,EDGE)
	draw_circle(Vector2(0,-36),7,INK)
	draw_circle(Vector2(0,-36),4,Color("ff5632"))
	draw_circle(Vector2(-1,-37),1.5,PEARL)
	if warn:
		_sparks(Vector2(0,-36), t)


func _cart(warn: bool, t: float) -> void:
	var run := trap.phase == TowerTrap.Phase.LIVE
	var roll := trap.distance / 6
	var bounce := sin(roll*1.6) if run else 0.0
	var shake := sin(t*38)*0.09 if warn else bounce*0.035
	draw_set_transform(Vector2(0,-absf(bounce)),shake)
	draw_texture_rect_region(CART,Rect2(-29,-79,58,79),Rect2(59,10,522,620))
	for side: int in [-1,1]:
		var hub := Vector2(side*18.5,-7)
		draw_line(hub,hub+Vector2.from_angle(roll*trap.direction)*4,EDGE,1.4,true)
	draw_circle(Vector2(0,-27),5,INK)
	draw_circle(Vector2(0,-27),3.6,Color("ff4221"))
	draw_circle(Vector2(-1,-28),1.5,PEARL)
	if warn or run:
		_sparks(Vector2(0,-27), t)


func _saw(warn: bool, t: float) -> void:
	var cutting := trap.phase in [TowerTrap.Phase.LIVE, TowerTrap.Phase.RETRACT]
	var x := trap.distance if cutting else -TowerTrap.BLADE_RADIUS
	if warn:
		x += 10.0 * minf(t*5, 1.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2(trap.direction, 1))
	_panel(-29, -26, 31, 52, IRON)
	_panel(-24, -22, 26, 44, INK)
	if x > 0:
		_panel(-8,-6,x+10,12,SILVER)
		draw_line(Vector2(0,2),Vector2(x,2),IRON,2)
	var angle := 0.0
	if warn:
		angle = t*t*24
	elif cutting:
		angle = (t + (TowerTrap.EXTEND + TowerTrap.HOLD if trap.phase == TowerTrap.Phase.RETRACT else 0.0))*20
	draw_set_transform(Vector2(x*trap.direction,0),angle*trap.direction)
	var radius := TowerTrap.BLADE_RADIUS
	draw_texture_rect_region(SAW, Rect2(-radius,-radius,2*radius,2*radius), Rect2(10,10,620,620))
	draw_set_transform(Vector2.ZERO,0,Vector2(trap.direction,1))
	for side: int in [-1,1]:
		draw_texture_rect_region(DOOR, Rect2(-28,side*23-5,34,10), Rect2(45,34,159,65))
	if warn:
		_sparks(Vector2(2, 15), t)


func _sparks(p: Vector2, t: float) -> void:
	for i in 7:
		var u := fmod(t*3.0 + float(i)/7, 1.0)
		var v := Vector2.from_angle(i*2.4) * (13+i*3)
		var end := p+v*u+Vector2.DOWN*u*u*16
		draw_line(end-v*0.22,end,PEARL if i%2 else EDGE,1.4,true)


func _fragments(t: float) -> void:
	var u := t / 0.65
	for i in 16:
		var v := Vector2.from_angle(i * 2.4) * (56 + i*3)
		var p := Vector2(0,-26) + v*u + Vector2.DOWN*(80*u*u-31*u)
		if p.y < 0:
			draw_line(p, p+Vector2.from_angle(t*16+i)*9*(1-u), EDGE if i%2 else RED, 3)
	if t < 0.23:
		draw_arc(Vector2(0,-26), TowerTrap.BLAST_RADIUS*sqrt(t/0.23), 0, TAU, 48,
			Color(1,0.72,0.33,1-t/0.23), 3, true)
