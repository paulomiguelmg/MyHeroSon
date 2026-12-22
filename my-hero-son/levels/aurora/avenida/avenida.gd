extends Node2D
## Avenida das Torres. Toda a arte se apoia na malha de colisão original.
const FONT := preload("res://assets/fonts/silkscreen.ttf")
const LAMP := preload("res://levels/props/street_lamp.tscn")
const ANTENNA := preload("res://assets/sprites/props/tower_antenna.png")
const FENCE := preload("res://assets/sprites/props/airbase_fence.png")
const VAN := preload("../veiculos/entrega.svg")
const WHEEL := preload("../veiculos/roda.svg")
const RUBBLE := preload("res://assets/sprites/props/rubble.png")
const FLOOR := 272
const SUPPORTS := [Rect2i(160,240,48,32),Rect2i(288,224,48,48),Rect2i(592,240,32,32),
		Rect2i(656,208,48,64),Rect2i(704,144,80,128),Rect2i(784,208,48,64),
		Rect2i(1104,240,48,32),Rect2i(1216,240,32,32)]
const WALKS := [Vector3i(400,176,192),Vector3i(448,112,80),Vector3i(880,208,80),Vector3i(992,160,80)]
const SKYLINE := [Vector2(-20,145),Vector2(117,164),Vector2(393,52),Vector2(624,157),
		Vector2(846,95),Vector2(1100,130),Vector2(1292,98),Vector2(1408,38)]
@onready var _signs: Node2D = $Signs
@onready var _grid: Node2D = $Grid
var _halo := GradientTexture2D.new()
var _add := CanvasItemMaterial.new()


func _ready() -> void:
	_grid.draw.connect(_draw_grid)
	_signs.draw.connect(_draw_signs)
	# A moldura de luz substitui o retângulo da porta. Preserva o som e a área.
	$"../DoorToPolice/Visual".hide.call_deferred()
	$Rain.elevated = Vector2(0,160)
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1.,.5)
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.,.18,.53,1.])
	_halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.46),Color(1,1,1,.11),Color.TRANSPARENT])
	for x in [119,365,639,863,1194,1330]:
		var lamp := LAMP.instantiate() as Node2D
		lamp.position = Vector2(x,FLOOR)
		add_child(lamp)
		_light(Vector2(x+10,205),Color("6aceff"),83.)
	_light(Vector2(520,87),Color("2586aa"),82.)
	for x in [1431,1502]:
		_light(Vector2(x,161),Color("51d9ff"),63.)
	for bulb: Vector2 in [Vector2(439,18),Vector2(553,18),Vector2(222,216),Vector2(234,216)]:
		var red := bulb.x in [553.,234.]
		var light := _light(bulb,Color("ff344c") if red else Color("268bff"),62.)
		var flash := light.create_tween().set_loops()
		flash.tween_property(light,"modulate:a",.08 if red else .95,.43)
		flash.tween_property(light,"modulate:a",.95 if red else .08,.43)


func _light(at: Vector2, shade: Color, diameter: float) -> Sprite2D:
	var lamp := Sprite2D.new()
	lamp.position = at
	lamp.texture = _halo
	lamp.scale = Vector2.ONE * diameter / _halo.width
	lamp.material = _add
	lamp.modulate = shade
	lamp.z_index = -2
	add_child(lamp)
	return lamp


func _draw_grid() -> void:
	for pos: Vector2 in [Vector2(62,76),Vector2(847,22),Vector2(1250,55)]:
		_grid.draw_texture_rect(ANTENNA,Rect2(pos,Vector2(82,248)),false,Color("8395ac"))
		_grid.draw_circle(pos+Vector2(41,2),2.,Color("ff606d"))
	for i in SKYLINE.size()-1:
		var a: Vector2 = SKYLINE[i]
		var b: Vector2 = SKYLINE[i+1]
		_grid.draw_rect(Rect2(a.x-3,a.y,6,FLOOR-a.y),Color("121c32"))
		_grid.draw_rect(Rect2(a.x-2,a.y,1,FLOOR-a.y),Color("566b86"))
		_grid.draw_rect(Rect2(a.x-11,a.y+3,22,4),Color("17243a"))
		for k in 2:
			var curve := PackedVector2Array()
			for j in 25:
				var t := j/24.
				curve.append(a.lerp(b,t)+Vector2(6*k-3,k*6+t*(1.-t)*(86.+k*38.)))
			_grid.draw_polyline(curve,Color("0b1429"),1.6)
	for x in range(160,1350,32):
		_grid.draw_texture(FENCE,Vector2(x,232),Color("7393b0"))
	# A viatura abandonada fica atrás da cobertura da primeira bateria.
	var paint := Color("697ca6")
	_grid.draw_texture_rect(VAN,Rect2(187,218,136,54),false,paint)
	for x in [201,285]:
		_grid.draw_texture_rect(WHEEL,Rect2(x,252,20,20),false,paint)
	_grid.draw_rect(Rect2(216,214,25,6),Color("0c1730"))
	_grid.draw_rect(Rect2(217,215,10,3),Color("67deff"))
	_grid.draw_rect(Rect2(229,215,10,3),Color("ff636e"))
	for x in [354,568,606,961,1170,1333]:
		_grid.draw_texture(RUBBLE,Vector2(x-16,258),Color("7e90ab"))


func _draw_signs() -> void:
	_signs.draw_string(FONT,Vector2(474,51),"POLÍCIA",HORIZONTAL_ALIGNMENT_CENTER,69,14,Color("bcefff"))
	_signs.draw_string(FONT,Vector2(1401,143),"SETOR 03",HORIZONTAL_ALIGNMENT_CENTER,94,14,Color("97f8ff"))
	for x in [439,553]:
		_signs.draw_rect(Rect2(x-6,16,12,4),Color("91edff") if x==439 else Color("ffa597"))
	for x in [886,950,1000,1060]:
		var y := 208 if x < 960 else 160
		_signs.draw_rect(Rect2(x-3,y,6,FLOOR-y),Color("10182b"))
		_signs.draw_rect(Rect2(x-2,y,2,FLOOR-y),Color("425772"))
		_signs.draw_line(Vector2(x,y+36),Vector2(x+(25 if x in [886,1000] else -25),y+11),Color("263750"),4.)


func _draw() -> void:
	draw_rect(Rect2(160,FLOOR,1376,96),Color("0e172b"))
	for y in range(292,368,19):
		draw_line(Vector2(160,y),Vector2(1536,y),Color("1b283e"))
	for i in 90:
		var at := Vector2(160+(i*137)%1360,281+(i*23)%86)
		draw_line(at,at+Vector2(i%37+3,0),Color("27354a"))
	draw_rect(Rect2(160,FLOOR,1376,2),Color("89acc3"))
	for x in range(160,1536,32):
		draw_rect(Rect2(x+1,277,29,2),Color("41516d"))
		draw_rect(Rect2(x+3,301,18,1),Color("344560"))
		if x % 96 == 0:
			draw_rect(Rect2(x,324,45,3),Color("697187"))
	for panel: Rect2i in SUPPORTS:
		_column(panel)
	for span: Vector3i in WALKS:
		var x := span.x
		var y := span.y
		draw_rect(Rect2(x,y,span.z,2),Color("93edff"))
		for tip in [x,x+span.z-6]:
			draw_rect(Rect2(tip,y+2,6,4),Color("38abd8"))


func _column(rect: Rect2i) -> void:
	var w := rect.size.x
	var h := rect.size.y
	draw_set_transform(rect.position)
	draw_rect(Rect2(0,0,w,h),Color("091329"))
	draw_rect(Rect2(2,5,w-4,h-6),Color("2c415f"))
	draw_rect(Rect2(4,7,w-8,h-10),Color("18233c"))
	for y in range(11,h-6,5):
		draw_rect(Rect2(8,y,w-16,2),Color("3c5168"))
	draw_rect(Rect2(0,0,w,2),Color("afdef2"))
	draw_rect(Rect2(1,3,w-2,2),Color("567490"))
	for x in [2,w-6]:
		draw_rect(Rect2(x,7,4,5),Color("f0a759"))
		draw_rect(Rect2(x,h-10,4,6),Color("66768a"))
	if h == 128:
		for x in [3,69]:
			draw_rect(Rect2(x,16,8,98),Color("0b172d"))
			draw_rect(Rect2(x+2,20,3,57),Color("597692"))
			draw_rect(Rect2(x+2,21,3,16),Color("72e5ff"))
		draw_rect(Rect2(8,28,w-16,48),Color("111e33"))
		draw_rect(Rect2(11,32,w-22,2),Color("c37a45"))
		draw_string(FONT,Vector2(0,64),"02",HORIZONTAL_ALIGNMENT_CENTER,w,34,Color("d0d9db"))
		for i in 7:
			var start := Vector2(15+i*8,102)
			draw_line(start,start+Vector2(4,-6),Color("ae7444"),3)
	else:
		for x in range(9,w-11,7):
			draw_line(Vector2(x,h-7),Vector2(x+3,h-11),Color("ae7444"),2.)
	draw_set_transform(Vector2.ZERO)
