extends Node2D
## Geometria em coordenadas da Rua 01. Arte e colisão usam as mesmas bordas.
const STREET := 352
const ACCESS := Vector2(992, STREET)
const EXIT := Vector2(5392, STREET)
const ABYSS := 640
const FALL_LIMIT := 436
const SLAB := preload("laje.gd")
# Início, fim e altura das pistas que permanecem de pé.
const SPANS := [Vector3i(1504, 1760, 192), Vector3i(1936, 2208, 192),
		Vector3i(2352, 2816, 96), Vector3i(3136, 3568, 96),
		Vector3i(3712, 4048, 96), Vector3i(4432, 4656, 96)]
# Índice da pista à esquerda, quantidade de lajes e aviso em centésimos de segundo.
const BREAKS := [Vector3i(0,3,72), Vector3i(2,5,62), Vector3i(4,6,55)]
const MASTS := [Vector2(1256,270), Vector2(1544,192), Vector2(2048,192),
		Vector2(2456,96), Vector2(2712,96), Vector2(3312,96), Vector2(3512,96),
		Vector2(3840,96), Vector2(3992,96), Vector2(4592,96),
		Vector2(4824,154), Vector2(5032,227), Vector2(5240,299)]

@onready var _hero: Player = $"../Player"


func _ready() -> void:
	# Uma estocada ou um empurrão pode lançar um guarda além da borda.
	var fall_zone := Area2D.new()
	fall_zone.collision_layer = 0
	fall_zone.collision_mask = 4 # Corpos inimigos.
	fall_zone.position = Vector2((ACCESS.x + EXIT.x) * .5, FALL_LIMIT)
	var border := CollisionShape2D.new()
	var bounds := RectangleShape2D.new()
	bounds.size = Vector2(EXIT.x - ACCESS.x, 32.)
	border.shape = bounds
	fall_zone.add_child(border)
	fall_zone.body_entered.connect(_on_fall)
	add_child(fall_zone)
	_slab(ACCESS, Vector2(SPANS[0].x, SPANS[0].z))
	_slab(Vector2(SPANS[-1].y, SPANS[-1].z), EXIT)
	for span: Vector3i in SPANS:
		_slab(Vector2(span.x, span.z), Vector2(span.y, span.z))
	for section: Vector3i in BREAKS:
		var left: Vector3i = SPANS[section.x]
		var width: float = float(SPANS[section.x + 1].x - left.y) / section.y
		for i in section.y:
			var piece := SLAB.new()
			piece.name = "Slab%d_%d" % [section.x, i]
			piece.position = Vector2(left.y + (i + .5) * width, left.z)
			piece.setup(_hero, width, section.z * .01, i)
			add_child(piece)


func _on_fall(body: Node2D) -> void:
	if body is SoldierWalker:
		body.queue_free()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_hero):
		return
	if _hero.position.y <= FALL_LIMIT or _hero.position.x < ACCESS.x or _hero.position.x > EXIT.x:
		return
	var health := _hero.get_health()
	if not health.is_dead():
		health.take_damage(health.current_health, _hero.global_position)


func _slab(a: Vector2, b: Vector2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionPolygon2D.new()
	var vertices := PackedVector2Array([a, b])
	vertices.append(Vector2(b.x, ABYSS))
	vertices.append(Vector2(a.x, ABYSS))
	shape.polygon = vertices
	body.add_child(shape)
	add_child(body)


# Perfil lateral. Os pilares das fraturas coincidem com a face de salto.
func _draw() -> void:
	# A névoa cobre a base horizontal dos cenários de fundo, atrás dos pilares.
	var mist := Color("101935")
	var clear := Color(mist, 0.)
	draw_polygon(PackedVector2Array([Vector2(ACCESS.x,260),Vector2(EXIT.x,260),
			Vector2(EXIT.x,383),Vector2(ACCESS.x,383)]), PackedColorArray([clear,clear,mist,mist]))
	draw_rect(Rect2(ACCESS.x,383,EXIT.x-ACCESS.x,ABYSS-383),mist)
	var first := Vector2(SPANS[0].x, SPANS[0].z)
	var last := Vector2(SPANS[-1].y, SPANS[-1].z)
	for x in [1120, 1336, 1584, 2080, 2496, 2672, 3264, 3440, 3880, 4576, 4824, 5032, 5232]:
		var top := 192.0
		if x < first.x:
			top = remap(x, ACCESS.x, first.x, STREET, first.y)
		elif x > last.x:
			top = remap(x, last.x, EXIT.x, last.y, STREET)
		elif x > SPANS[2].x:
			top = last.y
		_pier(x, roundi(top))
	_deck(ACCESS, first, false, false)
	_deck(last, EXIT, false, false)
	for i in SPANS.size():
		var span: Vector3i = SPANS[i]
		if i > 0:
			_abutment(span.x, span.z, 1)
		if i < SPANS.size()-1:
			_abutment(span.y, span.z, -1)
		_deck(Vector2(span.x, span.z), Vector2(span.y, span.z), i > 0, i < SPANS.size()-1)
	for mast in MASTS:
		_lamp(mast)
	_sign(Vector2(1440,212), "CENTRO", "VIA NORTE")
	_sign(Vector2(4888,177), "SAÍDA", "DISTRITO 02")


func _pier(x: int, top: int) -> void:
	draw_set_transform(Vector2(x, top))
	var height := ABYSS - top
	# Cabeceira de concreto em T, aparelhos de apoio e frisos verticais.
	draw_rect(Rect2(-22, 23, 44, height-23), Color("090e21"))
	draw_rect(Rect2(-18, 35, 34, height-35), Color("323d58"))
	draw_rect(Rect2(-17, 43, 7, height-43), Color("465572"))
	draw_rect(Rect2(7, 35, 7, height-35), Color("172137"))
	for dx in [-6, -1, 4]:
		draw_rect(Rect2(dx, 53, 2, height-53), Color("212b45"))
	draw_colored_polygon(PackedVector2Array([Vector2(-55,24),Vector2(55,24),Vector2(55,38),
		Vector2(23,67),Vector2(-23,67),Vector2(-55,38)]), Color("0b1124"))
	draw_colored_polygon(PackedVector2Array([Vector2(-52,30),Vector2(50,30),Vector2(50,37),
		Vector2(18,60),Vector2(-18,60),Vector2(-52,37)]), Color("28344f"))
	draw_line(Vector2(-50,37),Vector2(-19,59),Color("617496"),2.)
	draw_rect(Rect2(-54,31,108,3),Color("566688"))
	draw_rect(Rect2(-38,26,76,4),Color("0f1b30"))
	# Fôrmas, emendas e infiltrações na superfície de concreto.
	for i in 5:
		var dx := i * 12 - 25
		draw_rect(Rect2(dx,34,2,5+posmod(x+i*17,12)),Color("12183186"))
	for dy in range(78, height-12, 28):
		draw_rect(Rect2(-18,dy,34,2), Color("0e172980"))
		draw_rect(Rect2(-16,dy+2,25,1), Color("566078"))
		draw_rect(Rect2(-14,dy+6,2,2), Color("182039"))
	if height > 94:
		draw_rect(Rect2(-24,height-12,48,12), Color("192239"))
		draw_rect(Rect2(-24,height-12,48,2), Color("414968"))
	draw_set_transform(Vector2.ZERO)


func _deck(a: Vector2, b: Vector2, broken_left: bool, broken_right: bool) -> void:
	var length := int(b.x-a.x)
	# Cisalhamento mantém os montantes verticais e a superfície na colisão.
	draw_set_transform_matrix(Transform2D(Vector2(1., (b.y-a.y)/length), Vector2.DOWN, a))
	var inset := 20 if broken_left else 0
	var end := length - (20 if broken_right else 0)
	for x in range(inset, end, 24):
		draw_rect(Rect2(x,-19,4,19), Color("0c142a"))
		draw_rect(Rect2(x,-18,1,14), Color("7f96a6"))
	for y in [-20,-12]:
		draw_rect(Rect2(inset,y,end-inset,5),Color("0c142b"))
		draw_rect(Rect2(inset,y,end-inset,1),Color("8498ad"))
		draw_rect(Rect2(inset,y+1,end-inset,2),Color("404d67"))
	for x in range(inset+6, end-4, 48):
		draw_rect(Rect2(x,-19,5,2),Color("ffb351"))
	# Duas vigas longitudinais e juntas de dilatação.
	draw_rect(Rect2(0,0,length,27),Color("080f22"))
	draw_rect(Rect2(0,1,length,2),Color("c3eeff"))
	draw_rect(Rect2(0,4,length,3),Color("495d7d"))
	draw_rect(Rect2(0,8,length,5),Color("2b374f"))
	draw_rect(Rect2(0,14,length,1),Color("657c99"))
	draw_rect(Rect2(0,16,length,6),Color("151e34"))
	draw_rect(Rect2(0,23,length,2),Color("3a4963"))
	for x in range(4,length-5,16):
		draw_rect(Rect2(x,8,2,2),Color("131d32"))
		draw_rect(Rect2(x,17,2,5),Color("3a4963"))
		if x%64 == 4:
			draw_rect(Rect2(x,4,2,21),Color("0c1429"))
			draw_rect(Rect2(x+2,4,1,11),Color("68809b"))
			draw_rect(Rect2(x+6,5,9,2),Color("ffb14b"))
	if broken_left:
		_fracture(a, 1)
	if broken_right:
		_fracture(b, -1)
	draw_set_transform(Vector2.ZERO)


func _fracture(edge: Vector2, side: int) -> void:
	draw_set_transform(edge, 0., Vector2(side,1))
	draw_polyline(PackedVector2Array([Vector2(23,-19),Vector2(16,-19),Vector2(9,-8),
		Vector2(-8,-4)]),Color("0b1424"),4.)
	draw_line(Vector2(16,-20),Vector2(7,-9),Color("8b9ab3"),1.)
	for i in 3:
		draw_line(Vector2(1,6+i*5),Vector2(-9-i*3,10+i*7),Color("291923"),2.)
		draw_line(Vector2(2+i*7,5),Vector2(7+i*7,12),Color("ffad36"),4.)
	draw_rect(Rect2(0,0,42,2),Color("59ebff"))
	draw_rect(Rect2(12,-4,6,4), Color("526481"))
	for i in 3:
		var x := 48 + 10*i
		draw_polyline(PackedVector2Array([Vector2(x+5,4),Vector2(x,8),Vector2(x+5,12)]),
				Color("5aeaff"),2.)
	draw_rect(Rect2(21,-26,6,6),Color("ff652e"))
	draw_rect(Rect2(22,-26,4,3),Color("ffde8d"))


func _abutment(x: int, y: int, direction: int) -> void:
	draw_set_transform(Vector2(x,y),0.,Vector2(direction,1))
	var height := ABYSS-y
	draw_rect(Rect2(0,20,29,height-20),Color("0c1427"))
	draw_rect(Rect2(2,28,19,height-28),Color("334463"))
	draw_rect(Rect2(0,28,2,height-28),Color("90bad0"))
	draw_rect(Rect2(8,28,9,height-28),Color("19243a"))
	for dy in range(32,height,32):
		draw_rect(Rect2(2,dy,20,2),Color("121c2e"))
	for dy in [44,57,70]:
		draw_polyline(PackedVector2Array([Vector2(4,dy+5),Vector2(12,dy),Vector2(20,dy+5)]),
				Color("57ddff"),3.)
	draw_set_transform(Vector2.ZERO)


func _lamp(base: Vector2) -> void:
	draw_set_transform(base)
	for side in [-1,1]:
		var x: int = side*28
		var cone := PackedVector2Array([Vector2(x-7,-97),Vector2(x+7,-97),
			Vector2(x+48,0),Vector2(x-48,0)])
		draw_polygon(cone, PackedColorArray([Color("8efaff55"),Color("8efaff55"),
			Color("9ceeff00"),Color("9ceeff00")]))
	draw_rect(Rect2(-4,-9,8,9),Color("10162a"))
	draw_rect(Rect2(-2,-99,4,96),Color("09142a"))
	draw_rect(Rect2(-2,-99,1,96),Color("6c8aa8"))
	for side in [-1,1]:
		draw_polyline(PackedVector2Array([Vector2(0,-86),Vector2(19*side,-100),
			Vector2(35*side,-100)]),Color("0d1931"),3.)
		draw_rect(Rect2(28*side-9,-103,18,5),Color("132640"))
		draw_rect(Rect2(28*side-7,-98,14,2),Color("bdfaff"))
	draw_set_transform(Vector2.ZERO)


func _sign(origin: Vector2, text: String, subtitle: String) -> void:
	draw_set_transform(origin)
	draw_rect(Rect2(-4,-118,8,118),Color("101934"))
	draw_rect(Rect2(-3,-118,2,112),Color("50617b"))
	draw_rect(Rect2(-90,-119,92,39),Color("101930"))
	draw_rect(Rect2(-88,-117,88,35),Color("a9cfce"))
	draw_rect(Rect2(-87,-116,86,33),Color("07505c"))
	draw_string(ThemeDB.fallback_font,Vector2(-82,-102),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(-82,-90),subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("b6e8e6"))
	draw_line(Vector2(-12,-106),Vector2(-12,-91),Color.WHITE,2.)
	draw_polyline(PackedVector2Array([Vector2(-17,-101),Vector2(-12,-107),Vector2(-7,-101)]),Color.WHITE,2.)
	draw_set_transform(Vector2.ZERO)
