extends Node2D
## Travessia de mão única por visita. A primeira aproximação define o sentido.
enum Phase { PARKED, WARNING, MOVING, FALLING, GONE, CRASHED }

enum Model { COUPE, FAMILY, DELIVERY }
const BODIES := [preload("veiculos/coupe.svg"), preload("veiculos/familiar.svg"),
		preload("veiculos/entrega.svg")]
const WHEEL := preload("veiculos/roda.svg")
const AXLES := [Vector2(-47,49), Vector2(-47,45), Vector2(-53,50)]
const LIGHTS := [Vector2(-67,-23), Vector2(-65,-25), Vector2(-74,-28)]
const SPEEDS := [300.,288.,360.]
# Perfis em coordenadas do desenho, com margem para o contorno e as rodas.
const HULLS := [
	[Vector2(-72,-7),Vector2(-67,-24),Vector2(-32,-30),Vector2(-4,-44),
		Vector2(25,-44),Vector2(70,-29),Vector2(70,-7),Vector2(49,-2),Vector2(-47,-2)],
	[Vector2(-70,-8),Vector2(-67,-26),Vector2(-40,-32),Vector2(-16,-49),
		Vector2(49,-49),Vector2(68,-30),Vector2(69,-9),Vector2(45,-2),Vector2(-47,-2)],
	[Vector2(-78,-9),Vector2(-74,-31),Vector2(-45,-57),Vector2(-34,-61),
		Vector2(70,-61),Vector2(76,-53),Vector2(76,-11),Vector2(50,-2),Vector2(-53,-2)]
]
const SLAB := preload("laje.gd")
const WALK := preload("res://assets/sprites/props/police_catwalk.png")
const BARRIER := preload("res://assets/sprites/props/police_barricade.png")
const TRIGGER := 240.
const START := 170.
const RAMP_BARRIER := 252.
const PANEL_CENTER := 272.
const HALF_GAP := 64.
const SAFE_TRAVEL := PANEL_CENTER - HALF_GAP + 8.
const REAR_SUPPORT := .18
const SLIDE := .16
const EDGE_ANGLE := .31
const PITCH_SPEED := 2. * EDGE_ANGLE / REAR_SUPPORT
const DROP_GRAVITY := 1140.
const WARNING_TIME := 1.
const SHELTER := Vector2(-132, -80)

@export var model := Model.FAMILY
@export var ramp := false
var phase := Phase.PARKED
var vehicle: HitboxComponent
var _side := 1
var _panel: SLAB
var _start_axle := 0.
var _time := 0.
var _shelter: StaticBody2D
var _body: CollisionPolygon2D
@onready var _room: Room = get_parent() as Room
@onready var _bridge := $"../Viaduct"


func _ready() -> void:
	if not ramp:
		_shelter = StaticBody2D.new()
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
	vehicle = HitboxComponent.new()
	vehicle.name = "Vehicle"
	vehicle.active = false
	vehicle.collision_layer = 0
	vehicle.collision_mask = 32
	vehicle.damage = 2
	_body = CollisionPolygon2D.new()
	vehicle.add_child(_body)
	add_child(vehicle)
	_face(1)


func _face(side: int) -> void:
	_side = side
	vehicle.position.x = START * side
	var points := PackedVector2Array(HULLS[model])
	for i in points.size():
		points[i].x *= side
	_body.polygon = points
	if _shelter:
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
				Audio.play(&"aurora_horn", to_global(Vector2(SHELTER.x * _side,0)))
			else:
				return
		Phase.WARNING:
			if _time >= WARNING_TIME:
				phase = Phase.MOVING
				_time = 0.
				vehicle.active = true
		Phase.MOVING:
			var speed: float = SPEEDS[model]
			vehicle.position.x -= _side * speed * delta
			var travel := -vehicle.position.x * _side
			if ramp:
				if travel + BODIES[model].get_width()*.25 >= RAMP_BARRIER - 24.:
					vehicle.active = false
					phase = Phase.CRASHED
					_time = 0.
					Audio.play(&"block_break", vehicle.global_position)
			else:
				var axle: Vector2 = AXLES[model]
				if not _panel and travel - axle.x >= PANEL_CENTER - HALF_GAP:
					_panel = _bridge.break_panel(position.x - _side * PANEL_CENTER)
				# As duas travessias podem dividir um vão. Se a outra já o
				# abriu, espere o centro entrar antes de iniciar a queda.
				if travel >= SAFE_TRAVEL:
					vehicle.active = false
					if _panel and _panel.phase in [SLAB.Phase.FALLING,SLAB.Phase.ABSENT]:
						_start_axle = travel - axle.y
						phase = Phase.FALLING
						_time = 0.
		Phase.FALLING:
			_fall(_time)
			if vehicle.position.y > 230.:
				phase = Phase.GONE
				set_physics_process(false)
		Phase.CRASHED:
			if _time > .65:
				set_physics_process(false)
	queue_redraw()


# No desenho o veículo aponta para a esquerda. A roda traseira ainda rola
# sobre a pista, depois a borda desliza pelo assoalho até soltar o para-choque.
func _fall(age: float) -> void:
	var axle: Vector2 = AXLES[model]
	var half: Vector2 = BODIES[model].get_size() * .25
	var edge := PANEL_CENTER - HALF_GAP
	var elapsed := age - REAR_SUPPORT
	var angle := -EDGE_ANGLE - PITCH_SPEED * elapsed
	var tail := Vector2(half.x - 3., -7.)
	var origin: Vector2
	if elapsed < 0.:
		var t := age / REAR_SUPPORT
		angle = -EDGE_ANGLE * t * t
		var distance := edge - _start_axle
		var roll: float = distance * t + (SPEEDS[model] * REAR_SUPPORT - distance) * t * (1.-t)
		origin = Vector2(-_start_axle-roll,-12) - Vector2(axle.y,-12).rotated(angle)
	elif elapsed < SLIDE:
		var t := elapsed / SLIDE
		var support := Vector2(axle.y,-12).lerp(tail,t)
		origin = Vector2(-edge,lerpf(-12.,0.,t)) - support.rotated(angle)
	else:
		# Sem apoio, a gravidade age no centro de massa e o giro continua.
		var air := elapsed - SLIDE
		var center := Vector2(0,-half.y)
		var release := -EDGE_ANGLE - PITCH_SPEED * SLIDE
		var start := Vector2(-edge,0) + (center-tail).rotated(release)
		var drift := Vector2(-54.,355. + .5 * DROP_GRAVITY * air)
		origin = start + drift * air - center.rotated(angle)
	vehicle.position = origin * Vector2(_side,1)
	vehicle.rotation = angle * _side


func _draw() -> void:
	# O mesmo eixo espelha carro, sinalização e ponto de impacto na volta.
	var mirror := Vector2(_side, 1)
	draw_set_transform(Vector2.ZERO, 0, mirror)
	_draw_crossing()
	draw_set_transform(vehicle.position.round(), 0, mirror)
	if phase != Phase.GONE:
		_draw_vehicle()


func _draw_crossing() -> void:
	if ramp:
		draw_texture(BARRIER, Vector2(-RAMP_BARRIER-24, -32))
	var alert := phase == Phase.WARNING or phase == Phase.MOVING
	if alert:
		for i in 5:
			var pulse := (int(_time*10.)+i)%5 == 0
			draw_rect(Rect2(-205+i*90,-3,23,2), Color("fff5af") if pulse else Color("ff9d37"))
	if ramp:
		return
	for x in [-166, -98]:
		draw_rect(Rect2(x-4,-74,8,74), Color("152239"))
		draw_rect(Rect2(x-3,-74,2,74), Color("385177"))
		for y in [-25,-19,-13]:
			draw_rect(Rect2(x-3,y,6,3), Color("d89042"))
	draw_texture(WALK, SHELTER - Vector2(48,0))
	draw_rect(Rect2(-180,-80,96,2), Color("8efaff"))
	draw_set_transform(Vector2(0,-12), 0., Vector2(_side,1))
	# Painel de direção e luzes de pista legíveis mesmo sem a buzina.
	draw_rect(Rect2(-166,-58,68,22), Color("475973"))
	draw_rect(Rect2(-165,-57,66,20), Color("0a182a"))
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


func _draw_vehicle() -> void:
	var axle: Vector2 = AXLES[model]
	var lamp: Vector2 = LIGHTS[model]
	var texture: Texture2D = BODIES[model]
	var size := texture.get_size() * .5
	var origin := Vector2(-size.x/2., -size.y)
	var crashed := phase == Phase.CRASHED
	var paint := Color("70839b") if crashed else Color.WHITE
	var mirror := Vector2(_side,1)
	var offset := vehicle.position.round()
	var angle := 0.
	if phase == Phase.FALLING:
		angle = vehicle.rotation * _side
	else:
		draw_rect(Rect2(origin.x,-4,size.x,5), Color("090e21c0"))
	if crashed:
		# O impacto levanta a traseira sem afundar a roda da frente.
		angle = -.095 * sin(minf(_time*15., PI))
		var pivot := Vector2(axle.x, -12)
		offset += (pivot - pivot.rotated(angle)) * mirror
	draw_set_transform(offset, angle*_side, mirror)
	draw_texture_rect(texture, Rect2(origin,size), false, paint)
	if phase == Phase.WARNING or phase == Phase.MOVING:
		_headlights(lamp, size.x, axle.y)
	elif phase == Phase.FALLING:
		var power := 1. - smoothstep(.04,.46,_time)
		_glow(lamp,Color(1.,.88,.52,power),30.)
		draw_colored_polygon(PackedVector2Array([lamp,lamp+Vector2(-91,22),lamp+Vector2(-55,26)]),
				Color(1.,.90,.55,.25 * power))
	elif crashed and _time < .6:
		for i in 18:
			var chip := Vector2(origin.x+(i%5-2)*54*_time,-13-(48+i*8)*_time+380*_time*_time)
			if chip.y < -2:
				draw_rect(Rect2(chip,Vector2(3,2)), Color("ffc04a") if i%2 else Color("a2c1d4"))
	var wheel := vehicle.position.x / 12.
	if phase == Phase.FALLING:
		wheel = vehicle.rotation - _side * (_start_axle + axle.y + SPEEDS[model] * _time) / 12.
	for x: float in [axle.x, axle.y]:
		var hub := Vector2(x,-12).rotated(angle)
		draw_set_transform(offset + hub*mirror, wheel, mirror)
		draw_texture_rect(WHEEL, Rect2(-12,-12,24,24), false, paint)


func _headlights(lamp: Vector2, length: float, rear_axle: float) -> void:
	var moving := phase == Phase.MOVING
	var bright := int(_time*5.)%2 == 0 or moving
	var reach := lamp.x - (146 if bright else 96)
	draw_colored_polygon(PackedVector2Array([lamp,Vector2(reach,-1),Vector2(lamp.x-40,-1)]),Color("ffe68740"))
	draw_rect(Rect2(reach,-2,lamp.x-reach-38,2),Color("ffe792a1"))
	_glow(lamp,Color("ffe293"),41. if bright else 23.)
	draw_rect(Rect2(lamp-Vector2(4,1),Vector2(9,3)),Color("ffffeb"))
	_glow(Vector2(length/2.-6,lamp.y-2),Color("ff3826"),17.)
	for i in 16:
		var t := fposmod(_time*5.+i*.19,1.)
		var drop := Vector2(rear_axle+8+t*(58 if moving else 19), -2.-t*(1.-t)*(14+i*3))
		draw_rect(Rect2(drop,Vector2(2+i%4,1)),Color(.65,.87,1.,1.-t))


func _glow(center: Vector2, color: Color, radius: float) -> void:
	for i in range(1, 7):
		draw_circle(center, radius*i/6., Color(color, color.a * .32/i))
