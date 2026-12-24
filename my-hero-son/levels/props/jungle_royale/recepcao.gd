extends Node2D

## A arte usa a mesma origem dos tiles de colisão. Apenas a cidade se move com a câmera.
const SPRITES = {
	"fachada": preload("res://assets/sprites/jungle_royale/fachada.png"),
	"balcao": preload("res://assets/sprites/jungle_royale/balcao.png"),
	"jackpot": preload("res://assets/sprites/jungle_royale/jackpot.png"),
	"fern": preload("res://assets/sprites/props/jungle_fern.png"),
	"vine": preload("res://assets/sprites/props/jungle_vine.png"),
	"canopy": preload("res://assets/sprites/props/jungle_canopy.png"),
	"city": preload("res://assets/backgrounds/jungle_ruins_far.png")
}
var serif := SystemFont.new()
var sans := SystemFont.new()
const gold := Color("e9bb72")
const mint := Color("7fe2ce")
var t := 0.0


func _ready() -> void:
	serif.font_names = PackedStringArray(["Georgia","DejaVu Serif"])
	serif.font_weight = 700
	sans.font_names = PackedStringArray(["Segoe UI","DejaVu Sans"])
	sans.font_weight = 600
	texture_filter = TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	city()
	architecture()
	reception()
	floor_lights()
	platform(608,208,64,64)
	platform(688,160,112,12)
	platform(912,176,48,12)
	platform(1056,240,64,32)


func art(n,x,y,w,h,mod=Color.WHITE,flipped=false):
	var im=SPRITES[n]
	if im:
		draw_set_transform(Vector2(x+w*0.5,y+h*0.5),0,Vector2(-1 if flipped else 1,1))
		draw_texture_rect(im,Rect2(-w*0.5,-h*0.5,w,h),false,mod)
		draw_set_transform(Vector2.ZERO)


func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)


func label(s,x,y,size,c,classic=false):
	var font=serif if classic else sans
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(round(x-w*.5),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)


func diamond(x,y,r,c):
	draw_colored_polygon([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)],c)


func ellipse(x,y,w,h,c):
	draw_set_transform(Vector2(x,y),0,Vector2(1,h/w))
	draw_circle(Vector2.ZERO,w,c)
	draw_set_transform(Vector2.ZERO)


func aura(x,y,w,h,c,strength):
	for j in 24:
		var f=1.-j/25.
		ellipse(x,y,w*f,h*f,Color(c,strength*(1.5-f)/24.))


func line(x,y,a,b,c,w=1.):
	draw_line(Vector2(x,y),Vector2(a,b),c,w,true)


func fade(y,h,c1,c2):
	draw_polygon([Vector2(0,y),Vector2(1440,y),Vector2(1440,y+h),Vector2(0,y+h)],[c1,c1,c2,c2])


func city():
	fade(-160,428,Color("175479"),Color("5ae8d7"))
	var scroll := get_viewport().get_camera_2d().get_screen_center_position().x - 320.0 if get_viewport().get_camera_2d() else 0.0
	for i in 3:
		art("city",640*i+scroll*0.68,-17,640,290,Color(.8,.97,1.,.62),i%2==1)
	# O formato 4:3 revela o teto do átrio acima da câmera de desktop.
	fade(-160,152,Color("07162a"),Color("215c6c"))
	for x in range(0,1440,96):
		line(x,-128,x+65,-12,Color("0a293b"),5)
		line(x,-128,x+65,-12,Color("49867e"),1)
		line(x+96,-128,x+65,-12,Color("153744"),4)
		diamond(x+65,-43,4,gold)
	box(0,-21,1440,14,Color("103441"))
	box(0,-20,1440,2,gold)
	box(0,-9,1440,2,Color("c2a96a"))
	aura(464,34,104,100,Color("b3fcff"),.83)
	draw_circle(Vector2(464,34),24,Color("cafffb",.72))
	for j in 60:
		var x=(j*73+4)%1440
		var y=156+(j*31)%65
		box(x-4,y,17,264-y,Color("154560",.6))
		for k in 5:
			box(x,y+k*7,2,3,Color("96fff8",.4))
			if k%2:box(x+6,y+k*7,2,3,Color("ffdb95",.52))
	fade(138,135,Color("115070",0.),Color("052735"))
	for j in 18:
		var x=25+j*86
		box(x,-9,4,268,Color("163845",.84))
		box(x+4,-9,1,268,Color("8cede7",.66))
		line(x,0,x+85,72,Color("36677a"),2)
		line(x,1,x+85,73,Color("bcfff7",.56))
	for y in [69,73,173,176]:box(0,y,1440,2,Color("193849",.86))
	for x in [25,417,605,813,1024,1325,1422]:
		box(x,-9,29,279,Color("142c3b"))
		for j in 4:
			box(x+1+j*8,0,2,270,Color("997b48"))
			box(x+1+j*8,0,1,270,Color("f9db97"))
		for y in [42,47,216,222]:box(x-4,y,37,3,Color("deae61"))
	for x in [120,307,791,856,1041,1312]:
		for j in 26:
			var dx=(j*37)%23
			var y=101+fmod(t*84+30*j,144)
			box(x+dx,y,1,min(245-y,12+dx),Color("87fff4",.16))
		aura(x+11,235,36,92,Color("30d3df"),.48)
	aura(224,183,124,140,Color("0d3449"),.7)
	for j in 94:
		var x=130+(j*47)%1220
		var y=115+fmod(57*j+t*8,123)
		box(x+sin(j+t)*4,y,1,1,Color("fff394",.35+.35*sin(j+t*3)))


func architecture():
	art("fachada",10,-21,428,333,Color("02142c",.42))
	art("fachada",6,-26,428,333,Color(1.,.97,.92))
	for x in [86,354]:
		aura(x,156,40,112,Color("ffaa32"),.34)
		for y in [173,213]:
			box(x-4,y-6,8,13,Color("663f25"))
			box(x-2,y-6,4,13,Color("ffdf8b"))
			diamond(x,y,5,Color("fff8d1"))
			aura(x,y,25,31,Color("ffba48"),.91)
	for j in 11:
		var x=138+j*16
		draw_circle(Vector2(x,109),1.45,Color("fff1a8"))
		aura(x,109,9,9,Color("ffc951"),.74)
	box(144,75,152,27,Color("d5a757"))
	box(145,76,150,25,Color("173430"))
	aura(220,87,103,23,Color("ffae4b"),.24)
	label("JUNGLE ROYALE",220,90,15,Color("ffefae"),true)
	label("C  A  S  I  N  O",220,99,7,Color("92fff2"))
	for x in [157,283]:diamond(x,96,2,gold)
	for x in [478, 529, 581, 720, 762, 902, 950, 998, 1152, 1288, 1370]:
		var y := 78 + int(x) % 36
		box(x,-9,1,y+9,gold)
		draw_colored_polygon([Vector2(x-6,y),Vector2(x+6,y),Vector2(x+48,198),Vector2(x-48,198)],Color("ffdf87",.07))
		aura(x,y,36,48,Color("ffb239"),1.0)
		diamond(x,y,9,Color("d88e37"))
		diamond(x,y+1,6,Color("fff8cd"))
	for x in [0, 388, 601, 793, 998, 1301, 1400]:
		art("canopy",x-38,-26,142,81,Color.WHITE,x%2==1)
		art("vine",x+8,14,13,65+x%78)
	# Entrada vista da rua e corredor de transição para o salão.
	for x in [24,1428]:
		box(x-19,176,38,96,Color("062334"))
		for s in [-1,1]:
			box(x+s*17,173,3,99,gold)
			box(x+s*14,176,1,96,mint)
		box(x-21,165,42,13,Color("153236"))
		label("RUA" if x==24 else "SALÃO", x,175,9,Color("fff3c1"))
		var direction := -1 if x==24 else 1
		for i in 2:
			var cx: int = x+(i*7-5)*direction
			draw_polyline([Vector2(cx-4*direction,231),Vector2(cx+direction,236),Vector2(cx-4*direction,241)],mint,2,true)


func reception():
	# Uma vitrine inofensiva antecipa a mecânica do salão seguinte.
	for j in 3:
		art("jackpot",428+j*54,148,64,64,Color(.7,.73,.78))
	box(437,249,171,16,Color("133438"))
	box(437,254,171,2,Color("c49e5d"))
	art("balcao",412,113,215,201,Color(.75,.84,.82))
	box(675,50,342,216,Color("0a222b",.45))
	for x in [684, 853, 1012]:
		box(x,51,4,211,Color("5d6746"))
		box(x,51,1,205,Color("ffdf8c"))
	for x in [683,991]:
		for j in 5:
			box(x+j*5,42,6,82-j*6,Color("8d2f49") if j%2 else Color("5d223a"))
	box(680,44,339,8,Color("997439"))
	box(680,48,339,2,Color("ffe79e"))
	label("RECEPÇÃO",844,79,18,Color("ffe296"),true)
	for x in [771,917]:diamond(x,73,4,gold)
	box(700,254,312,13,Color("0d2a30"))
	art("balcao",680,99,350,224,Color(.71,.78,.77))
	for x in [747,958]:
		aura(x,155,85,50,Color("7cf1cf"),.22)
	# Porta verde e vitrine com os três rolos de demonstração.
	box(1109,59,202,200,Color("0b2835",.75))
	box(1110,60,200,3,gold)
	label("SALÃO DE APOSTAS",1210,86,13,Color("a1ffcb"),true)
	for x in [1112,1307]:
		box(x,60,3,197,mint)
		aura(x,161,34,104,Color("5fe7b1"),.62)
	art("jackpot",1164,95,98,98,Color(.84,.9,.92))
	for reel in 3:
		var value := (int(t*(6+reel)) + reel*3) % 6 + 1
		label(str(value),1195+13*reel,145,12,Color("8d1642"),true)
	box(1148,188,130,4,gold)
	box(1148,189,130,1,Color("7e7955"))
	for i in 2:
		line(1149+i*9,186,1223+i*9,98,Color("edfcff",.17),5)
	for j in 42:
		var x := j*34
		art("fern",x,242+(j%4)*3,60,26,Color(.55,.92,.8),j%2==0)


# As peças jogáveis compartilham o tampo de vinho e o friso de jade.
# O brilho claro na quina acompanha exatamente a superfície de colisão.
func platform(x: int, y: int, w: int, h: int) -> void:
	var counter: Texture2D = SPRITES["balcao"]
	var gate: Texture2D = SPRITES["fachada"]
	var shade := Color(0.76, 0.86, 0.81)
	if h > 16:
		# Bloco de pedra, painel entalhado e colunas laterais do portal.
		box(x + 1, y + 5, w - 2, h - 5, Color("081b1f"))
		var panel := Rect2(403, 439, 296, 248) if h > 32 else Rect2(697, 545, 232, 136)
		draw_texture_rect_region(counter, Rect2(x+5, y+8, w-10, h-14), panel, shade)
		for edge in [x+1, x+w-9]:
			draw_texture_rect_region(gate, Rect2(edge, y+7, 8, h-13), Rect2(169, 511, 69, 302), shade)
		draw_texture_rect_region(counter, Rect2(x, y+h-9, w, 9), Rect2(374, 670, 422, 56))
		box(x, y+h-1, w, 1, Color("08131e"))
	else:
		# Mãos francesas fixam o apoio à marcenaria do balcão.
		for edge in [x+4, x+w-16]:
			draw_texture_rect_region(gate, Rect2(edge, y+8, 12, 10), Rect2(142, 477, 116, 105), shade)
	box(x, y+1, w, 10, Color("160f19"))
	var band := Rect2(279, 397, 540, 49) if w > 80 else Rect2(397, 397, 301, 49)
	draw_texture_rect_region(counter, Rect2(x+1, y+5, w-2, 7), band)
	var top_width := minf(730.0, w * 7.0)
	draw_texture_rect_region(counter, Rect2(x, y, w, 5), Rect2(228, 363, top_width, 35))
	box(x, y, w, 1, Color("ffe3a0"))
	for edge in [x, x+w-3]:
		draw_texture_rect_region(gate, Rect2(edge, y, 3, 7), Rect2(165, 810, 49, 67))


func floor_lights():
	fade(264,248,Color("386779"),Color("081522"))
	for x in [87,354,476,536,598,716,871,992,1245,1392]:
		aura(x,274,31,48,Color("ffc366"),.56)
	for x in [224,854,1208,1364]:
		aura(x,274,109,34,mint,.5)
	for j in 32:
		var x=j*49-16
		line(x,264,x+(x-720)*.18,431,Color("07172b",.56))
	for y in [265,287,299,323,362,415]:box(0,y,1440,1,Color("9df9ef",.29))
	box(0,272,1440,2,Color("a3eee2"))
	box(0,274,1440,8,Color("952c46"))
	box(0,275,1440,2,Color("d04b58"))
	box(0,282,1440,1,Color("ffd08c"))
	for x in [25,417,605,813,1024,1325,1422]:
		for j in 4:
			box(x+1+j*8,283,2,55,Color("f8be73",.15))
	for x in [105,350,470,530,720,902,988,1152,1288,1370]:
		aura(x,294,19,28,Color("ffce74"),.25)
	for j in 46:diamond(j*32,278,2,Color("ffd797"))
	fade(310,160,Color("082635",0),Color("071924"))
