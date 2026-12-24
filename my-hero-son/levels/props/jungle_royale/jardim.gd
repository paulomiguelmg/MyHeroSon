extends "res://levels/props/jungle_royale/salao.gd"

const WIDTH_PX := 1152
const FLOOR_Y := 272
const FLAG := &"subboss_jungle_mother"
const BRONZE := Color("91613b")
const INK := Color("081b29")
const FLOW := Color("7dfbe2")
var _running := true
var _drain := 0.0

func _enter_tree() -> void:
	# A câmera de combate já usa toda a altura da estufa.
	pass

func _ready() -> void:
	super._ready()
	_running = not GameState.has_flag(FLAG)
	if _running:
		var queen := get_node("../JungleMother") as BossJungleMother
		queen.defeated.connect(_shut_off)
	else:
		_drain = 1.0

func _shut_off() -> void:
	_running = false
	create_tween().tween_property(self, "_drain", 1.0, 1.1)

func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera or DisplayServer.get_name() == "headless":
		return
	_center = camera.get_screen_center_position()
	_span = get_viewport_rect().size.x * 0.5 + 40
	_panorama()
	box(-64,-200,1300,750,Color("041837a0"))
	var moon := 718.0 + (_center.x - 720) * 0.73
	aura(moon,125,176,150,Color("4ce5db"),0.85)
	draw_circle(Vector2(moon,125),51,Color("ade5cf"))
	draw_circle(Vector2(moon-14,114),46,Color("297687"))
	for x in [230,720]:
		_glasshouse(x)
	for x in [100,270,460,626,805,970,1080]:
		art("canopy",x-110,192+sin(x)*18,220,119,Color("36716c"))
	for x in [56,402,1038,1102]:
		draw_texture_rect_region(SPRITES["fachada"],Rect2(x-22,24,44,248),Rect2(144,482,110,422),Color("a99382"))
		for y in [42,48,243,249]:
			box(x-23,y,46,4,BRONZE)
			box(x-23,y,46,1,gold)
		_leaf(x-38,203,76,69)
	for x in [255,493,934]:
		_spillway(x)
	for i in 8:
		var x := 36 + i * 145
		art("vine",x+14,27,30,56+i%3*18,Color("5aa889"),i%2==0)
		art("canopy",x-93,-30,202,94,Color("81c098"),i%2==0)
	for x in [154,361,543,872]:
		_chandelier(x,96 if x<400 else 91)
	_plaque(264,69,"JARDIM IMPERIAL")
	# Os trechos jogáveis correspondem aos tiles e à parede lisa em x=128.
	platform(0,0,48,176)
	platform(1104,0,48,176)
	platform(48,112,80,16)
	for p in ledges:
		platform(int(p.x),int(p.y),int(p.z),12)
	if _center.y < get_viewport_rect().size.y * 0.5:
		_attic()
	for i in 12:
		platform(i*96,0,96,32)
	_floor_strip(0,FLOOR_Y,WIDTH_PX)
	_manifold()
	if not _running:
		_leaf(902,198,84,74)
		box(1048,134,53,23,INK)
		label("COFRE",1074,145,11,gold,true)

func _attic() -> void:
	# No tablet, a região acima da viga também fica à vista.
	box(-160,-420,WIDTH_PX+320,420,INK)
	for i in 10:
		var x := i*144
		box(x-69,-320,138,318,Color("10353e"))
		box(x-64,-320,128,315,Color("0b2836"))
		for r in [52,60]:
			draw_arc(Vector2(x,0),r,PI,TAU,36,BRONZE,1.6,true)
		for j in range(-2,3):
			var v := Vector2.from_angle(-PI/2+j*0.48)
			draw_line(Vector2(x,0),Vector2(x,0)+v*52,BRONZE,1,true)
		art("canopy",x-84,-35,170,66,Color("538174"))
	for y in [-80,-69]:
		box(0,y,WIDTH_PX,6,BRONZE)
		box(0,y,WIDTH_PX,1,gold)

func _glasshouse(x: int) -> void:
	var center := Vector2(x,254)
	for i in range(-6,7):
		var v := Vector2.from_angle(-PI*0.5+i*0.23)
		draw_line(center,center+v*217,Color("092540ba"),4,true)
		draw_line(center,center+v*217,Color("d9bb7480"),1,true)
		diamond(center.x+v.x*197,center.y+v.y*197,4,gold)
	for r in [180,210,218,232]:
		draw_arc(center,r,PI,TAU,84,INK,6,true)
		draw_arc(center,r,PI,TAU,84,BRONZE,2,true)
		draw_arc(center,r-2,PI,TAU,84,gold,0.8,true)
	for side: int in [-1,1]:
		for j in range(4):
			var xx := x+side*(254-j*14)
			box(xx,32,3,236,BRONZE)
			box(xx,32,1,236,gold)
		_leaf(x+side*186-55,162,110,110)

func _spillway(x: int) -> void:
	box(x-23,26,46,246,Color("051d29c4"))
	for side: int in [-1,1]:
		box(x+side*22,32,3,240,BRONZE)
		box(x+side*22,32,1,240,gold)
	draw_texture_rect_region(SPRITES["balcao"],Rect2(x-27,42,54,24),Rect2(404,448,264,152))
	if _drain >= 1.0:
		return
	var level := 1.0-_drain
	box(x-17,66,34,206,Color("268e94",level*0.4))
	for j in 13:
		var y := 66 + fposmod(t*(95+j*5)+j*73,205)
		var dx := x-15 + j*2.5
		line(dx,y,dx,minf(271,y+28),Color(FLOW,level*0.46),1)
	for j in 10:
		var f := fposmod(t*1.9+j*0.57,1)
		ellipse(x+(j-5)*f*7,271-42*f*(1-f),2,1,Color(FLOW,level*(1.0-f)))

func _manifold() -> void:
	# A água percorre o tubo sob o mármore e sobe para os três bicos.
	for y in [312,340]:
		box(0,y-7,WIDTH_PX,14,INK)
		box(0,y-5,WIDTH_PX,10,BRONZE)
		box(0,y-4,WIDTH_PX,1,gold)
		box(0,y-2,WIDTH_PX,5,Color("133746"))
	for x in [255,493,934]:
		box(x-7,285,14,55,BRONZE)
		box(x-4,285,8,55,INK)
		for r in [17,13,7]:
			draw_circle(Vector2(x,312),r,INK)
			draw_arc(Vector2(x,312),r,0,TAU,40,gold,1.5,true)
		for i in 5:
			var a := TAU*i/5 + (t if _running else 0.0)
			draw_line(Vector2(x,312),Vector2(x,312)+Vector2.from_angle(a)*12,BRONZE,2)
		diamond(x,312,4,FLOW if _running else gold)
	if _running:
		for j in 26:
			var x := fposmod(j*50.0-t*80,WIDTH_PX)
			box(x,339,17,2,Color("58d2bf"))
	else:
		var end := lerpf(934,1152,_drain)
		box(934,310,end-934,4,gold)
		aura(end,312,33,28,gold,0.85)
