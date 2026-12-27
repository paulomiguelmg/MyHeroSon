class_name TowerGallery
extends Node2D

## Fachada panorâmica. O vidro deixa a cidade em parallax visível.
## Tudo aqui fica atrás dos pisos e é desenhado só uma vez.
const INK := Color("08172a")
const EDGE := Color("bc895b")
const LAMP := Color("ffdfa1")
const THEMES := [Color("23516a"), Color("463652"), Color("273849"), Color("214461"), Color("225058")]
const TITLES := ["SAGUÃO", "SUÍTES", "CASA DE MÁQUINAS", "FACHADA", "CÚPULA"]

@export_range(1, 5) var section := 1
@export var height := 960


func _draw() -> void:
	var tint: Color = THEMES[section-1]
	draw_rect(Rect2(0, 0, 640, height), Color(tint, 0.32))
	# A luz da cidade vai ficando para baixo, o céu aparece no alto.
	for band in 64:
		var u := band / 63.0
		var color := Color("9674c4").lerp(Color("1ba7be"), u)
		color.a = lerpf(0.20, 0.025, u)
		draw_rect(Rect2(32, band*height/64.0, 576, height/64.0), color)
	if section == 4:
		_exterior()
		return
	for x in range(32,640,72):
		draw_rect(Rect2(x,0,5,height), INK)
		draw_rect(Rect2(x+1,0,1,height), Color("54899c"))
		for y in range(0,height,192):
			draw_line(Vector2(x+3,y),Vector2(x+72,y),INK,3)
			var v := Vector2(x+5,y+3)
			draw_colored_polygon(PackedVector2Array([v,v+Vector2(63,0),v+Vector2(0,137)]),Color("84f1ff",0.055))
	for x in [151, 473]:
		draw_rect(Rect2(x-14,0,38,height),INK)
		draw_rect(Rect2(x-10,0,30,height),tint)
		draw_rect(Rect2(x-6,0,6,height),tint.lightened(0.09))
		for s: int in [-1,1]:
			draw_rect(Rect2(x+4+s*14,0,1,height),EDGE)
	draw_rect(Rect2(262,0,116,height), INK)
	draw_rect(Rect2(268,0,104,height),tint.darkened(0.42))
	for x in [272, 279, 360, 367]:
		draw_rect(Rect2(x,0,1,height),EDGE)
	var spacing := 256 if section == 2 else 192
	for y in range(height-140,0,-spacing):
		for x in [156,478]:
			_sconce(x,y)
			if section == 2:
				_drapes(x,y)
			elif section == 5:
				_guard_panel(x,y)
		if section != 3:
			_crest(320,y-5,1.0 if y == height-140 else 0.7)
	if section == 3:
		for x in [44, 98, 204, 210, 390, 398, 562]:
			draw_rect(Rect2(x,32,4,height-32),INK)
			draw_rect(Rect2(x+1,32,1,height-32),Color("5e8093"))
		for y in range(height-208,130,-176):
			draw_rect(Rect2(160,y,448,22), Color("102232"))
			for x in range(178,600,48):
				draw_line(Vector2(x,y),Vector2(x+16,y+21),tint,5)
				draw_rect(Rect2(x,y+16,7,2),EDGE)
	var center := 350 if section == 3 else 320
	draw_rect(Rect2(center-75,height-119,150,21), INK)
	draw_string(ThemeDB.fallback_font,Vector2(center-75,height-104),TITLES[section-1],
		HORIZONTAL_ALIGNMENT_CENTER,150,13,LAMP)


func _drapes(x: int, y: int) -> void:
	for side: int in [-1,1]:
		for fold in 5:
			var shade := Color("522342").lightened(fold*0.035)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x+side*(20+fold*7),y-84), Vector2(x+side*(28+fold*7),y-84),
				Vector2(x+side*(22+fold*3),y+64), Vector2(x+side*(29+fold*4),y+139),
				Vector2(x+side*(24+fold*4),y+139), Vector2(x+side*(18+fold*3),y+64)]), shade)
		draw_line(Vector2(x+side*17,y+62),Vector2(x+side*36,y+66), EDGE,4)


func _guard_panel(x: int, y: int) -> void:
	for s: int in [-1,1]:
		for i in 3:
			var base := Vector2(x+s*21,y+20*i-15)
			draw_line(base,base+Vector2(20*s,20),INK,6)
			draw_line(base,base+Vector2(20*s,20),EDGE,1)
		draw_line(Vector2(x+s*30,y-42),Vector2(x+s*30,y-102),Color("5eaaa9"),1)


func _sconce(x: int, y: int) -> void:
	var c := Vector2(x,y)
	for radius in range(60,0,-3):
		draw_circle(c, radius, Color(1,0.61,0.25,0.021))
	draw_line(c-Vector2(0,28),c+Vector2(0,29),EDGE,6)
	draw_line(c-Vector2(0,19),c+Vector2(0,19),LAMP,4)
	for s: int in [-1,1]:
		draw_line(c+Vector2(6*s,-11),c+Vector2(6*s,12),LAMP,2)


func _crest(x: int, y: int, size: float) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*size)
	for side: int in [-1,1]:
		for i in 3:
			draw_polyline(PackedVector2Array([Vector2(side*(29-i*7), -23),
				Vector2(side*(29-i*7),-12+i*4),Vector2(0,17+i*4)]),EDGE,1.6,true)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-28),Vector2(8,-10),
		Vector2(0,5),Vector2(-8,-10)]),LAMP)
	draw_set_transform(Vector2.ZERO)


func _exterior() -> void:
	# Linhas de voo ao fundo, com pontos de navegação ao longo da fachada.
	for i in 5:
		var top := Vector2(355+i*46, 418+i*151)
		var glow := Color("73c5dc",0.40)
		draw_rect(Rect2(top.x,top.y,40,height-top.y),Color("112136",0.54))
		draw_line(top+Vector2(18,-58),top+Vector2(18,0),INK,2)
		draw_circle(top+Vector2(18,-58),2,Color("ff9463"))
		for y in range(int(top.y)+5,height,14):
			for x in 3:
				if (x+y+i)%5 < 2:
					draw_rect(Rect2(top.x+5+11*x,y,7,3),glow)
	for x in [40, 572]:
		draw_rect(Rect2(x,0,28,height),INK)
		draw_rect(Rect2(x+6,0,16,height),Color("143345"))
		for y in range(0,height,48):
			draw_line(Vector2(x+4,y),Vector2(x+24,y+24),Color("335369"),3)
			draw_line(Vector2(x+24,y+24),Vector2(x+4,y+48),Color("335369"),3)
			draw_rect(Rect2(x+4,y+4,4,3),EDGE)
	for x in [194, 335, 494]:
		draw_rect(Rect2(x,0,3,height), Color("0e2032"))
		draw_rect(Rect2(x+3,0,1,height), Color("6c849d"))
