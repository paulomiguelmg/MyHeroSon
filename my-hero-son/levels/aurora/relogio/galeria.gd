extends Node2D
## Interior do relógio municipal. As rodas ficam atrás dos apoios, sem colisão.
const TYPE := preload("res://assets/fonts/silkscreen.ttf")
const ANTENNA := preload("res://assets/sprites/props/tower_antenna.png")
const DEBRIS := preload("res://assets/sprites/props/rubble.png")
const INK := Color("091329")
const STEEL := Color("243859")
const METAL := Color("536e8b")
const GOLD := Color("f0b56a")
const ICE := Color("91ecff")
const DIAL := Vector2(314,1194)
const DRIVE := [Vector3(406,1794,76),Vector3(295,1778,43),Vector3(211,1708,71),
		Vector3(508,844,87),Vector3(391,780,52),Vector3(280,847,84),Vector3(114,492,64)]
var _wheels: Array[Node2D] = []
@onready var _second := Node2D.new()
var _halo := GradientTexture2D.new()


func _ready() -> void:
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1.,.5)
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.,.23,.56,1.])
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.47),
			Color(1,1,1,.12), Color.TRANSPARENT])
	for spec: Vector3 in DRIVE:
		var cog := Node2D.new()
		cog.position = Vector2(spec.x,spec.y)
		cog.draw.connect(_gear.bind(cog,spec.z))
		add_child(cog)
		_wheels.append(cog)
	_second.position = DIAL
	_second.draw.connect(_needle)
	add_child(_second)


func _process(delta: float) -> void:
	_second.rotation += delta*TAU/60.
	for i in _wheels.size():
		_wheels[i].rotation += delta*(9. if i%2 == 0 else -9.)/DRIVE[i].z


func _light(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(_halo, Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,color)


func _gear(cog: Node2D, r: float) -> void:
	var teeth := roundi(r*.31)
	for i in teeth:
		var a := TAU*i/teeth
		cog.draw_set_transform(Vector2.ZERO,a)
		cog.draw_rect(Rect2(r-13,-5,13,10), INK)
		cog.draw_rect(Rect2(r-11,-4,10,8), Color("695044"))
		cog.draw_rect(Rect2(r-3,-4,2,8), Color("ac8860"))
	for i in 8:
		cog.draw_set_transform(Vector2.ZERO,TAU*i/8)
		cog.draw_rect(Rect2(0,-6,r-10,12),INK)
		cog.draw_rect(Rect2(0,-4,r-10,8),Color("534348"))
		cog.draw_rect(Rect2(0,-4,r-10,1),Color("a17d55"))
	cog.draw_set_transform(Vector2.ZERO)
	for edge in [[12,INK,15],[11,Color("896348"),9],[13,Color("493744"),4],[7,Color("bc8754"),1]]:
		cog.draw_arc(Vector2.ZERO,r-edge[0],0,TAU,84,edge[1],edge[2])
	cog.draw_circle(Vector2.ZERO,r*.29,INK)
	cog.draw_circle(Vector2.ZERO,r*.23,Color("85604a"))
	cog.draw_circle(Vector2.ZERO,r*.15,INK)
	cog.draw_circle(Vector2.ZERO,r*.09,METAL)


func _needle() -> void:
	_second.draw_line(Vector2(0,22),Vector2(0,-97),Color("e77650"),1.5)
	_second.draw_circle(Vector2.ZERO,6.,INK)
	_second.draw_circle(Vector2.ZERO,3.,GOLD)


func _clock() -> void:
	_light(DIAL,224,Color("e39b4455"))
	draw_circle(DIAL,137,INK)
	draw_circle(DIAL,115,Color("162840"))
	_light(DIAL,106,Color("417795"))
	for ring in [[134,3,METAL],[128,5,Color("946448")],[122,1,GOLD],[116,2,METAL],
			[110,2,GOLD],[99,1,Color("be915b")],[76,2,INK],[72,1,METAL],[54,1,METAL]]:
		draw_arc(DIAL,ring[0],0,TAU,128,ring[2],ring[1],true)
	for i in 60:
		var axis := Vector2.from_angle(TAU*i/60)
		draw_line(DIAL+axis*109,DIAL+axis*(98 if i%5==0 else 104),GOLD,2. if i%5==0 else 1.)
		if i%5 == 0:
			draw_line(DIAL+axis*11,DIAL+axis*76,INK,2.)
			draw_circle(DIAL+axis*128,3,INK)
			draw_circle(DIAL+axis*128,1.4,GOLD)
			var p := DIAL+axis*87+Vector2(-18,5)
			draw_string(TYPE,p,str((i/5+2)%12+1),HORIZONTAL_ALIGNMENT_CENTER,36,14,Color("ffe1a3"))
	for angle in [-2.68,-.98]:
		draw_set_transform(DIAL,angle)
		var end := 62 if angle < -2 else 89
		draw_line(Vector2(-12,0),Vector2(end,0), INK,9.)
		draw_line(Vector2.ZERO,Vector2(end,0),GOLD,3.)
		draw_colored_polygon(PackedVector2Array([Vector2(end-12,-6),Vector2(end+3,0),Vector2(end-12,6)]),GOLD)
	draw_set_transform(Vector2.ZERO)


func _arch(x: int, y: int, radius: int, height: int) -> void:
	var center := Vector2(x,y)
	# Vidraça em arco com nervuras de ferro e travessas danificadas.
	for i in range(-2,3):
		var dx := i*radius*.36
		var top := -sqrt(radius*radius-dx*dx)
		var a := center + Vector2(dx,top)
		var b := center + Vector2(dx, height)
		if i != 1:
			draw_line(a,b,INK,5.)
			draw_line(a,b,STEEL,2.)
		draw_line(a,center+Vector2(0,26),STEEL,2.)
	for k in [0,72,height]:
		draw_rect(Rect2(x-radius,y+k,2*radius,6),INK)
		draw_rect(Rect2(x-radius,y+k,2*radius,1),METAL)
	for rim in [[10,22,INK],[7,10,STEEL],[2,2,METAL],[-4,3,INK]]:
		draw_arc(center,radius+rim[0],PI,TAU,56,rim[2],rim[1],true)
	for i in 13:
		var axis := Vector2.from_angle(PI+PI*i/12)
		draw_line(center+axis*(radius+5),center+axis*(radius+16),INK,3)
	for side: int in [-1,1]:
		var offset := x+side*(radius+9)
		draw_rect(Rect2(offset-12,y,24,height+14),INK)
		draw_rect(Rect2(offset-7,y,14,height+13),STEEL)
		draw_rect(Rect2(offset-6,y,2,height+13),METAL)
		for h in range(y,y+height,84):
			draw_rect(Rect2(offset-16,h,32,10),INK)
			draw_rect(Rect2(offset-15,h,30,2),METAL)
	_light(center+Vector2(-radius*.56,12),radius,Color("4998ee33"))


func _sign(p: Vector2, label: String, width: int, glow: Color) -> void:
	draw_rect(Rect2(p,Vector2(width,25)), INK)
	draw_rect(Rect2(p+Vector2(2,2),Vector2(width-4,21)),METAL,false,1.)
	draw_string(TYPE,p+Vector2(0,17),label,HORIZONTAL_ALIGNMENT_CENTER,width,13,glow)
	draw_rect(Rect2(p+Vector2(6,23),Vector2(width-12,1)),glow)
	_light(p+Vector2(width*.5,24),54,Color(glow,.22))


func _draw() -> void:
	draw_rect(Rect2(0,0,640,2240),Color("09152b37"))
	draw_rect(Rect2(0,350,640,1890),Color("0b15304b"))
	draw_texture_rect(ANTENNA,Rect2(70,40,68,206),false,Color("7595b6"))
	for y in [2042,1550,1170,618]:
		_arch(320,y,194,186)
	for y in [1738,812]:
		draw_rect(Rect2(0,y-109,640,221),Color("0a1427e8"))
		for i in range(48,620,26):
			draw_rect(Rect2(i,y-108,3,220),STEEL)
		for edge in [-110,107]:
			draw_rect(Rect2(12,y+edge,616,10),INK)
			draw_rect(Rect2(12,y+edge,616,2),METAL)
		for i in [0,1]:
			var a := Vector2(32,y+90-i*180)
			var b := Vector2(608,y-90+i*180)
			draw_line(a,b,INK,16)
			draw_line(a,b,STEEL,8)
		_light(Vector2(325,y),210,Color("cb682738"))
	for x in [54,568]:
		draw_rect(Rect2(x,240,18,1920),INK)
		draw_rect(Rect2(x+3,240,7,1920),STEEL)
		draw_rect(Rect2(x+4,240,2,1920),METAL)
		for y in range(248,2160,112):
			draw_rect(Rect2(x-4,y,26,14),INK)
			draw_rect(Rect2(x-4,y,26,2),METAL)
			draw_rect(Rect2(x+3,y+6,12,3),GOLD)
			_light(Vector2(x+9,y+7),35,Color("ff983170"))
	for y in [187,398,982,1418,1864]:
		var cable := PackedVector2Array()
		for i in 51:
			var t := i/50.
			cable.append(Vector2(16+608*t,y+t*(1.-t)*244.-t*48.))
		draw_polyline(cable,INK,3.)
	_clock()
	# Galeria térrea e acesso lateral à chaminé.
	draw_rect(Rect2(0,2088,480,72),Color("0d192e"))
	for x in range(0,480,48):
		draw_rect(Rect2(x+2,2090,43,70),STEEL)
		draw_rect(Rect2(x+4,2092,39,65),INK)
		for y in range(2101,2144,6):
			draw_rect(Rect2(x+9,y,29,2),STEEL)
	for x in [42,217,394]:
		draw_texture(DEBRIS,Vector2(x,2146))
	_sign(Vector2(127,2055),"TORRE 03",93,ICE)
	_sign(Vector2(332,1503),"GALERIA",86,GOLD)
	_sign(Vector2(363,910),"MÁQUINAS",98,GOLD)
	for x in [516,608]:
		draw_rect(Rect2(x,32,3,36),INK)
	for x in [373,449]:
		draw_rect(Rect2(x,910,2,39),INK)
	_sign(Vector2(505,66),"TELHADOS >",116,ICE)
