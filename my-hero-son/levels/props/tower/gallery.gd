class_name TowerGallery
extends Node2D

## Fachada panorâmica. O vidro deixa a cidade em parallax visível.
## Tudo aqui fica atrás dos pisos e é desenhado só uma vez.
const INK := Color("08172a")
const EDGE := Color("bc895b")
const LAMP := Color("ffdfa1")
const THEMES := [Color("23516a"), Color("463652"), Color("273849"), Color("214461"), Color("225058")]
const TITLES := ["SAGUÃO", "SUÍTES", "CASA DE MÁQUINAS", "FACHADA", "CÚPULA"]

const PORTAL := preload("res://assets/sprites/vertice/portal.png")
const CONCIERGE := preload("res://assets/sprites/vertice/concierge.png")

@export_range(1, 5) var section := 1
@export var height := 960


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var tint: Color = THEMES[section-1]
	draw_rect(Rect2(0,0,640,height),Color(tint.darkened(0.6),0.22 if section == 4 else 0.34))
	if section == 4:
		_exterior()
		return
	var spacing := 256 if section == 2 else 192
	for x in range(32,640,96):
		draw_rect(Rect2(x,0,4,height),INK)
		draw_rect(Rect2(x+1,0,1,height),Color("a58460"))
		for y in range(height,0,-spacing):
			draw_rect(Rect2(x,y-3,96,3),INK)
			var v := Vector2(x+4,y-spacing)
			draw_colored_polygon(PackedVector2Array([v,v+Vector2(46,0),v+Vector2(0,108)]),Color("b6fbff",0.06))
	for x in [128,512]:
		for y in range(height,0,-spacing):
			if section == 2:
				_drapes(x,y-117)
			elif section == 5:
				_guard_panel(x,y-117)
			draw_rect(Rect2(x-18,y-spacing,36,spacing),INK)
			draw_texture_rect_region(PORTAL,Rect2(x-17,y-spacing,34,spacing),Rect2(83,68,97,550),Color("9fadb3"))
			_sconce(x,y-90)
	if section == 3:
		for x in [44, 98, 204, 210, 390, 398, 562]:
			draw_rect(Rect2(x,32,4,height-32),INK)
			draw_rect(Rect2(x+1,32,1,height-32),Color("5e8093"))
		for y in range(height-208,130,-176):
			draw_rect(Rect2(160,y,448,22),Color("102232"))
			for x in range(178,600,48):
				draw_line(Vector2(x,y),Vector2(x+16,y+21),tint,5)
				draw_rect(Rect2(x,y+16,7,2),EDGE)
	if section == 1:
		_reception()
	var center := 350 if section == 3 else 320
	for x in [center-52,center+52]:
		draw_line(Vector2(x,height-162),Vector2(x,height-124),EDGE,1)
	draw_texture_rect_region(PORTAL,Rect2(center-83,height-126,166,28),Rect2(70,12,500,55))
	draw_rect(Rect2(center-79,height-124,158,24),Color("13212a"))
	draw_rect(Rect2(center-78,height-123,156,21),EDGE,false,1)
	draw_string(ThemeDB.fallback_font,Vector2(center-75,height-108),TITLES[section-1],
		HORIZONTAL_ALIGNMENT_CENTER,150,13,LAMP)


func _reception() -> void:
	var lamp := Vector2(167,height-56)
	for radius in range(42,0,-3):
		draw_circle(lamp,radius,Color(1.0,0.61,0.20,0.036))
	draw_rect(Rect2(152,height-5,113,5),Color("061320",0.68))
	draw_texture_rect_region(CONCIERGE,Rect2(154,height-62,108,62),Rect2(10,143,620,354))
	draw_circle(lamp,5,Color("ffeda5",0.26))


func _drapes(x: int, y: int) -> void:
	for side: int in [-1,1]:
		for fold in 5:
			var shade := Color("522342").lightened(fold*0.035)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x+side*(20+fold*7),y-139), Vector2(x+side*(28+fold*7),y-139),
				Vector2(x+side*(22+fold*3),y+64), Vector2(x+side*(29+fold*4),y+117),
				Vector2(x+side*(24+fold*4),y+117), Vector2(x+side*(18+fold*3),y+64)]), shade)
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


func _exterior() -> void:
	for x in [40,572]:
		for y in range(0,height,192):
			draw_texture_rect_region(PORTAL,Rect2(x,y,28,192),Rect2(138,84,82,524),Color("878b9e"))
	for x in [194,335,494]:
		draw_rect(Rect2(x,0,3,height),Color("0e2032"))
		draw_rect(Rect2(x+3,0,1,height),Color("6c849d"))
