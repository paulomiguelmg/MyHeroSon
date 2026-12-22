extends StaticBody2D
## Rua 01. Coordenadas locais a partir da borda esquerda do asfalto rompido.
const BURN := preload("incendio.gd")
const SEDAN := preload("res://assets/sprites/props/car_wreck.png")
const PATROL := preload("res://assets/sprites/props/police_car_flipped.png")
const RUBBLE := preload("res://assets/sprites/props/rubble.png")
const WIDTH := 192
const ENGINES := [Vector2(71,47), Vector2(120,40)]
const DAMAGE := 2
# Os pontos de apoio seguem os tetos amassados e as duas bordas quebradas.
const PROFILE := [Vector2(0,0), Vector2(12,4), Vector2(12,37),
		Vector2(39,37), Vector2(82,54), Vector2(107,54),
		Vector2(148,31), Vector2(173,31), Vector2(173,8),
		Vector2(183,8), Vector2(WIDTH,0)]

var engines: Array[BURN] = []


func bounds() -> Vector2:
	return Vector2(position.x, position.x + WIDTH)


func _ready() -> void:
	var floor_shape := CollisionPolygon2D.new()
	var points := PackedVector2Array(PROFILE)
	points.append(Vector2(WIDTH,96))
	points.append(Vector2(0,96))
	floor_shape.polygon = points
	add_child(floor_shape)
	_wreck(SEDAN, Vector2(51,52), .32, .85, Color("ffcbb5"))
	_wreck(PATROL, Vector2(140,47), -.38, 1., Color("ded3cf"))
	_flame(Vector2(95,55)).scale = Vector2(.84,.41)
	for engine: Vector2 in ENGINES:
		engines.append(_flame(engine))
	# Uma mesma poça de combustível une os focos. O empurrão parte do centro.
	var heat := HitboxComponent.new()
	heat.name = "Heat"
	heat.position = Vector2(WIDTH / 2., 36)
	heat.collision_layer = 0
	heat.collision_mask = 32
	heat.damage = DAMAGE
	var zone := CollisionPolygon2D.new()
	zone.polygon = PackedVector2Array([Vector2(-43,16), Vector2(-43,-6), Vector2(-24,-21),
			Vector2(0,-6), Vector2(22,-25), Vector2(42,-14), Vector2(42,19), Vector2(-43,23)])
	heat.add_child(zone)
	heat.hit_landed.connect(_ignite)
	heat.area_exited.connect(func(area: Area2D) -> void:
		if area is HurtboxComponent:
			heat.reset_hits())
	add_child(heat)


func _flame(at: Vector2) -> BURN:
	var flame := BURN.new()
	flame.position = at
	flame.source = BURN.Source.ENGINE
	add_child(flame)
	return flame


func _ignite(target: HurtboxComponent) -> void:
	var index := 0 if to_local(target.global_position).x < WIDTH / 2. else 1
	engines[index].explode()


func _wreck(texture: Texture2D, at: Vector2, tilt: float, scale_factor: float, tint: Color) -> void:
	var body := Sprite2D.new()
	body.texture = texture
	body.position = at
	body.rotation = tilt
	body.scale = Vector2.ONE * scale_factor
	body.modulate = tint
	add_child(body)


func _draw() -> void:
	# Fundo escavado, betume carbonizado e pedras sob os carros.
	draw_rect(Rect2(0,1,WIDTH,95), Color("100f1d"))
	var bed := PackedVector2Array([Vector2(0,26),Vector2(38,57),Vector2(96,68),
			Vector2(151,42),Vector2(WIDTH,22),Vector2(WIDTH,96),Vector2(0,96)])
	draw_colored_polygon(bed, Color("382333"))
	for i in 12:
		var x := i * 15
		var y := 71 - absi(x-90) / 4 + posmod(17*i,9)
		draw_texture(RUBBLE,Vector2(x,y),Color("c07c68"))
	for i in 32:
		var x := posmod(i*71, WIDTH-6)
		var y := 70 + posmod(i*23,26)
		draw_rect(Rect2(x,y,2+i%5,2),Color("6d3730") if i%4 == 0 else Color("17152a"))
	_bank(false)
	_bank(true)


func _bank(right: bool) -> void:
	var origin := Vector2(WIDTH if right else 0,0)
	draw_set_transform(origin,0.,Vector2(-1. if right else 1.,1.))
	var rim := PackedVector2Array([Vector2(0,0),Vector2(9,8),Vector2(19,8),
			Vector2(14,14),Vector2(20,19),Vector2(15,20),Vector2(18,32)]) if right else \
			PackedVector2Array([Vector2(0,0),Vector2(12,4),Vector2(8,11),
			Vector2(14,14),Vector2(9,21),Vector2(13,30),Vector2(12,37)])
	var wall := rim.duplicate()
	wall.append_array(PackedVector2Array([Vector2(32,57),Vector2(40,83),Vector2(57,96),Vector2(23,96),Vector2(7,80),Vector2(-9,69),
			Vector2(-3,58),Vector2(-15,47),Vector2(-5,34),Vector2(-12,25),Vector2(0,14)]))
	draw_colored_polygon(wall,Color("26304a"))
	draw_polyline(rim,Color("a17567"),2.)
	for i in 3:
		var y := 11 + i*7
		draw_polyline(PackedVector2Array([Vector2(5,y),Vector2(15+i*2,y-1),
				Vector2(24+i*4,y+3+i*2)]),Color("8f4832"),2.)
		draw_line(Vector2(11,y-1),Vector2(19+i*2,y),Color("e89459"))
	# O corte atravessa camadas diferentes nas duas margens.
	for i in 7:
		var x := -12 + posmod(i*7,11)
		var y := 15 + i*11 + (4 if right else 0)
		var end := 7 + i*i + posmod(i * (7 if right else 4),9)
		draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(end-4,y-1),
				Vector2(end,y+4),Vector2(x+6,y+7)]),Color("14192f"))
		draw_line(Vector2(x,y), Vector2(end-4,y-1),Color("3c4761"))
		if (i + int(right)) % 3 != 1:
			draw_texture(RUBBLE, Vector2(end-16,y-5), Color("8b7e93"))
	for i in 3:
		draw_texture(RUBBLE,Vector2(-24+i*8, i*4-5), Color("9a9dba"))
	draw_line(rim[0],rim[1],Color("97a4b0"),3.)
	draw_polyline(PackedVector2Array([Vector2(-25,1),Vector2(-14,5),Vector2(-17,9),
			Vector2(-8,11),Vector2(1,18)]),Color("0b1224"),2.)
	draw_set_transform(Vector2.ZERO)
