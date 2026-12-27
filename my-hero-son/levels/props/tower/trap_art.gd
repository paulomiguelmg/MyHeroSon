class_name TowerTrapArt
extends Node2D

## Um desenho local por mecanismo. O cubo e a área de corte usam a
## mesma extensão. A carga vermelha vibra independente das rodas.
const INK := Color("120f20")
const BRASS := Color("b2602e")
const EDGE := Color("ffdc81")
const PEARL := Color("fff6d4")
const RED := Color("cc3832")
const IRON := Color("43445b")
const SILVER := Color("a0c6d4")

@onready var trap := get_parent() as TowerTrap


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
	_panel(-35, -88, 70, 88, IRON)
	_panel(-37, -91, 74, 8, BRASS)
	draw_rect(Rect2(-28, -83, 56, 83), INK)
	for s: int in [-1, 1]:
		_panel(s*31-3, -84, 6, 84, BRASS)
		for y in [-74, -16]:
			draw_circle(Vector2(31*s, y), 2, EDGE)
	if spent:
		for i in 6:
			draw_line(Vector2(-25+i*9, -82), Vector2(-23+i*9, -73+5*sin(i*34.0)), IRON, 2)
			draw_line(Vector2(-25+i*9, -2), Vector2(-22+i*9, -4-4*cos(i*45.0)), BRASS, 5)
		return
	var loosen := t / TowerTrap.DOOR_DELAY if warn else 0.0
	for s: int in [-1, 1]:
		var shift := s * (loosen * 4.0 + sin(t*48)*loosen*2)
		draw_set_transform(Vector2(shift, -loosen*absf(sin(t*27))*3), -s*loosen*0.045)
		var x := -27 if s < 0 else 0
		_panel(x, -82, 27, 82, Color("80333c"))
		_panel(x+4, -76, 19, 19, IRON)
		for i in 3:
			draw_line(Vector2(x+8, -70+i*4), Vector2(x+16, -70+i*4), INK, 2)
		_panel(x+5, -53, 17, 48, Color("4f2531"))
		draw_line(Vector2(x+10, -48), Vector2(x+10, -11), BRASS, 1)
	draw_set_transform(Vector2(0, -loosen*absf(sin(t*44))*3), loosen*sin(t*44)*0.18)
	_panel(-33, -43, 66, 14, RED)
	for i in 7:
		draw_line(Vector2(-29+i*9, -32), Vector2(-23+i*9, -40), INK, 4)
	_panel(-10, -46, 20, 20, BRASS)
	draw_circle(Vector2(0,-36), 6, INK)
	draw_circle(Vector2(0,-36), 3.5, Color("ff6738"))
	if warn:
		_sparks(Vector2(0,-36), t)


func _cart(warn: bool, t: float) -> void:
	var run := trap.phase == TowerTrap.Phase.LIVE
	var roll := trap.distance / 6
	for s: int in [-1, 1]:
		var center := Vector2(s * 20, -6)
		draw_circle(center, 7, INK)
		draw_circle(center, 5, SILVER)
		draw_circle(center, 3, IRON)
		draw_line(center, center+Vector2.from_angle(roll*trap.direction)*4, PEARL, 1.5)
	var bounce := sin(roll*1.6) if run else 0.0
	var shake := sin(t*38)*0.09 if warn else bounce*0.035
	draw_set_transform(Vector2(0, -absf(bounce)), shake)
	for s: int in [-1, 1]:
		draw_line(Vector2(24*s,-10), Vector2(24*s,-48), INK, 6)
		draw_line(Vector2(24*s,-10), Vector2(24*s,-48), BRASS, 4)
		draw_line(Vector2(24*s-1,-10), Vector2(24*s-1,-48), EDGE, 1)
	for color: Color in [INK, BRASS, EDGE]:
		draw_arc(Vector2(0,-48), 24, PI, TAU, 24, color, 6 if color == INK else (3.8 if color == BRASS else 1.2), true)
	draw_circle(Vector2(0,-75), 4, EDGE)
	draw_circle(Vector2(-1,-76), 1.6, PEARL)
	_panel(-20,-31,40,19, Color("894338"))
	_panel(-13,-49,31,18, Color("1d8496"))
	for i in [-12, 9]:
		draw_rect(Rect2(i,-30,3,16), EDGE)
		draw_rect(Rect2(i+5,-48,2,16), SILVER)
	draw_rect(Rect2(-2,-53,10,5), EDGE, false, 1.5)
	_panel(-14,-36,28,17, RED)
	for i in [-7, 5]:
		draw_rect(Rect2(i,-34,3,13), INK)
	draw_circle(Vector2(0,-28), 3, EDGE)
	_panel(-30,-15,60,8, BRASS)
	if warn or run:
		_sparks(Vector2(-trap.direction*15,-29), t)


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
	var center := Vector2(x, 0)
	var angle := 0.0
	if warn:
		angle = t*t*24
	elif cutting:
		angle = (t + (TowerTrap.EXTEND + TowerTrap.HOLD if trap.phase == TowerTrap.Phase.RETRACT else 0.0))*20
	for i in 12:
		var a := TAU*i/12 + angle
		draw_colored_polygon(PackedVector2Array([center+Vector2.from_angle(a)*11,
			center+Vector2.from_angle(a+0.38)*19, center+Vector2.from_angle(a+0.52)*12]), SILVER if i%2 else PEARL)
	draw_circle(center, 13, SILVER)
	draw_circle(center, 11, IRON)
	draw_arc(center, 9, angle, angle+4, 15, EDGE, 1.6, true)
	draw_circle(center, 6, INK)
	draw_circle(center, 4, RED)
	draw_circle(center, 1.5, PEARL)
	for s: int in [-1, 1]:
		_panel(-27, s*22-5, 33, 10, BRASS)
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
