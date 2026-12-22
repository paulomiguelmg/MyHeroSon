extends Node2D
## Travessia de mão única por visita. A primeira aproximação define o sentido.
enum Phase { PARKED, WARNING, MOVING, CRASHED }

const CAR := preload("res://assets/sprites/props/police_car.png")
const VAN := preload("res://assets/sprites/props/police_van.png")
const WALK := preload("res://assets/sprites/props/police_catwalk.png")
const BARRIER := preload("res://assets/sprites/props/police_sawhorse.png")
const TRIGGER := 240.
const START := 218.
const STOP := -200.
const WARNING_TIME := 1.
const SHELTER := Vector2(-132, -68)

@export var van := false
var phase := Phase.PARKED
var vehicle := HitboxComponent.new()
var _side := 1
var _time := 0.
var _shelter := StaticBody2D.new()
@onready var _room: Room = get_parent() as Room


func _ready() -> void:
	z_index = -1
	_shelter.name = "Refuge"
	_shelter.collision_layer = 256
	var platform := CollisionShape2D.new()
	var deck := RectangleShape2D.new()
	deck.size = Vector2(WALK.get_width(), 6)
	platform.shape = deck
	platform.position.y = 3
	platform.one_way_collision = true
	_shelter.add_child(platform)
	add_child(_shelter)

	vehicle.name = "Vehicle"
	vehicle.active = false
	vehicle.collision_layer = 0
	vehicle.collision_mask = 32
	vehicle.damage = 2
	var body := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(72, 40 if van else 24)
	body.position.y = -rect.size.y / 2.
	body.shape = rect
	vehicle.add_child(body)
	add_child(vehicle)
	_face(1)


func _face(side: int) -> void:
	_side = side
	vehicle.position.x = START * side
	_shelter.position = Vector2(SHELTER.x * side, SHELTER.y)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_room.player):
		return
	_time += delta
	match phase:
		Phase.PARKED:
			var x := to_local(_room.player.global_position).x
			if x * _side > 0:
				_face(-_side)
			if absf(x) <= TRIGGER:
				phase = Phase.WARNING
				_time = 0.
				Audio.play(&"aurora_horn", _shelter.global_position)
			else:
				return
		Phase.WARNING:
			if _time >= WARNING_TIME:
				phase = Phase.MOVING
				_time = 0.
				vehicle.active = true
		Phase.MOVING:
			var speed := 360. if van else 288.
			vehicle.position.x = move_toward(vehicle.position.x, STOP * _side, speed * delta)
			if vehicle.position.x == STOP * _side:
				vehicle.active = false
				phase = Phase.CRASHED
				_time = 0.
				Audio.play(&"block_break", vehicle.global_position)
		Phase.CRASHED:
			if _time > .65:
				set_physics_process(false)
	queue_redraw()


func _draw() -> void:
	# O mesmo eixo espelha carro, sinalização e ponto de impacto na volta.
	var mirror := Vector2(_side, 1)
	draw_set_transform(Vector2.ZERO, 0, mirror)
	_draw_crossing()
	draw_set_transform(vehicle.position.round(), 0, mirror)
	_draw_vehicle()


func _draw_crossing() -> void:
	for x in [-248, 248]:
		draw_texture(BARRIER, Vector2(x-16, -16))
	for x in [-166, -98]:
		draw_rect(Rect2(x-4,-62,8,62), Color("152239"))
		draw_rect(Rect2(x-3,-62,2,62), Color("385177"))
		for y in [-25,-19,-13]:
			draw_rect(Rect2(x-3,y,6,3), Color("d89042"))
	draw_texture(WALK, SHELTER - Vector2(48,0))
	draw_rect(Rect2(-180,-68,96,2), Color("8efaff"))
	# Painel de direção e luzes de pista legíveis mesmo sem a buzina.
	draw_rect(Rect2(-166,-58,68,22), Color("475973"))
	draw_rect(Rect2(-165,-57,66,20), Color("0a182a"))
	var alert := phase == Phase.WARNING or phase == Phase.MOVING
	var icon := Color("ffce56") if alert else Color("647189")
	draw_rect(Rect2(-125,-49,21,6), icon)
	draw_rect(Rect2(-121,-53,13,5), icon)
	draw_rect(Rect2(-119,-52,9,3), Color("17263b"))
	for hub in [-121,-108]:
		draw_circle(Vector2(hub,-43), 2.5, Color("0a182a"))
		draw_circle(Vector2(hub,-43), 1.5, icon)
	for i in 3:
		var lit := alert and (int(_time*10.)+i)%5 < 3
		var tint := Color("ffe58a") if lit else (Color("ff7324") if alert else Color("505468"))
		var x := -156+i*12
		draw_polyline(PackedVector2Array([Vector2(x+4,-53), Vector2(x-2,-47), Vector2(x+4,-41)]), tint, 3)
	if alert:
		for i in 5:
			var pulse := (int(_time*10.)+i)%5 == 0
			draw_rect(Rect2(-205+i*90,-3,23,2), Color("fff5af") if pulse else Color("ff9d37"))


func _draw_vehicle() -> void:
	var moving := phase == Phase.MOVING
	var lit := moving or phase == Phase.WARNING
	var roof := -44 if van else -29
	var lamp := Vector2(-37, -23 if van else -18)
	var wheel := 23 if van else 25
	draw_rect(Rect2(-42,-3,84,4), Color("13152bb5"))
	if phase == Phase.CRASHED:
		# Na freada a traseira levanta em torno do pneu dianteiro.
		var kick := sin(minf(_time*15., PI))
		var pivot := Vector2(-wheel, -5)
		var shift := pivot - pivot.rotated(-.17*kick) + Vector2(4.*kick,0)
		draw_set_transform(vehicle.position + Vector2(shift.x*_side,shift.y), -.17*kick*_side, Vector2(_side,1))
	var paint := Color("7385a0") if phase == Phase.CRASHED else Color.WHITE
	draw_texture(VAN if van else CAR, Vector2(-40, -48 if van else -31), paint)
	_draw_trim(paint)
	for x in ([-24,21] if van else [-26,24]):
		draw_circle(Vector2(x,-5), 6, Color("0a1023"))
		draw_circle(Vector2(x,-5), 3, Color("899bb8"))
		var spoke := Vector2.RIGHT.rotated(vehicle.position.x*_side/5.)*2.
		draw_line(Vector2(x,-5)-spoke,Vector2(x,-5)+spoke,Color("29374d"),2.)
	for x in [-9,-5,-1]:
		draw_line(Vector2(x,-12),Vector2(x+3,-16),Color("c6ffff"),2)
	draw_rect(Rect2(34,-16,4,4), Color("ff4a32") if lit else Color("8a4144"))
	if lit:
		var bright := int(_time*8.)%2 == 0
		var beacon := Color("ff5726") if bright else Color("4cceff")
		draw_rect(Rect2(-6,roof-2,12,3),beacon)
		draw_rect(Rect2(-4,roof-2,7,1), Color.WHITE)
		_glow(Vector2(-1,roof),beacon,26.)
		_glow(lamp,Color("ffe293"),37.)
		draw_rect(Rect2(lamp-Vector2(1,2),Vector2(6,4)),Color("ffffd3"))
		var reach := 148 if bright or moving else 96
		draw_colored_polygon(PackedVector2Array([lamp,Vector2(-reach,-1),Vector2(-80,-1)]),Color("ffe68740"))
		draw_rect(Rect2(-reach,-2,reach-78,2),Color("ffe792a1"))
	if moving or phase == Phase.WARNING:
		for i in 12:
			var t := fposmod(_time*5.+i*.19,1.)
			var drop := Vector2(wheel+4+t*(45 if moving else 18), -2.-t*(1.-t)*(14+i*3))
			draw_rect(Rect2(drop,Vector2(2+i%4,1)),Color(.65,.87,1.,1.-t))
	elif phase == Phase.CRASHED and _time < .6:
		for i in 18:
			var t := _time
			var chip := Vector2(-38+(i%5-2)*54*t,-10-(48+i*8)*t+380*t*t)
			if chip.y < -2:
				draw_rect(Rect2(chip,Vector2(3,2)), Color("ffc04a") if i%2 else Color("a2c1d4"))


func _draw_trim(paint: Color) -> void:
	# Blindagem e reflexos locais. As viaturas estacionadas das outras salas mantêm a arte original.
	var dark := Color("111b34")
	var steel := Color("607fa2") * paint
	var light := Color("b8ebff") * paint
	draw_rect(Rect2(-36,-14,72,2), Color("4185aa") * paint)
	draw_rect(Rect2(-39,-10,77,3), dark)
	draw_rect(Rect2(-40,-13,6,6), steel)
	draw_rect(Rect2(-40,-12,6,2), dark)
	draw_rect(Rect2(-37,-16,72,2), steel)
	draw_rect(Rect2(-16,-8,30,1), steel)
	if van:
		draw_rect(Rect2(-17,-41,2,25), steel)
		draw_rect(Rect2(-15,-28,43,8), dark)
		draw_rect(Rect2(27,-41,3,31), steel)
		draw_rect(Rect2(-37,-28,19,2), dark)
		draw_line(Vector2(-34,-30),Vector2(-26,-38), steel, 2.)
		draw_line(Vector2(-34,-32),Vector2(-28,-38), light)
		for x in [-13,1,15]:
			draw_rect(Rect2(x,-26,10,1), steel)
			draw_rect(Rect2(x,-23,10,1), steel)
	else:
		for x in [-14, 4, 22]:
			draw_rect(Rect2(x,-27,3,7), dark)
			draw_rect(Rect2(x-6,-19,5,1), dark)
		draw_line(Vector2(-32,-22),Vector2(-28,-27),light,2.)
		draw_rect(Rect2(-27,-28,48,1),steel)
		draw_rect(Rect2(-30,-21,54,1),dark)
	draw_rect(Rect2(-37,-20,7,3), Color("ffe58a") * paint)


func _glow(center: Vector2, color: Color, radius: float) -> void:
	for i in range(1, 7):
		draw_circle(center, radius*i/6., Color(color, .32/i))
