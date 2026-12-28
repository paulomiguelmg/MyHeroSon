extends Node2D
## Fachada da Central. Os blocos do gerador continuam responsáveis pela colisão.
const SKY := preload("res://assets/sprites/central/skyline.png")
const KIT := preload("res://assets/sprites/central/street.png")
const CAR := Rect2(6, 0, 1018, 314)
const CRUISER := Rect2(336, 208, 192, 64)
const BARRIER := Rect2(1056, 68, 718, 245)
const LIGHT := Rect2(80, 326, 314, 374)
const GATE := Rect2(482, 348, 394, 353)
const BEAM := Rect2(936, 464, 810, 165)
const PAVEMENT := Rect2(9, 744, 1754, 137)
const ICE := Color("99f6ff")
const NIGHT := Color("071428")
var _time := 0.0
var _font := SystemFont.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_font.font_names = PackedStringArray(["Segoe UI", "DejaVu Sans"])
	_font.font_weight = 800


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _art(region: Rect2, dest: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(KIT, dest, region, tint)


func _label(text: String, center: Vector2, width: int, size: int, tint: Color) -> void:
	draw_string(_font, center - Vector2(width * .5, 0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, tint)


func _glow(at: Vector2, tint: Color, radius: float, power: float) -> void:
	for i in range(1, 6):
		draw_circle(at, radius * i / 5.0, Color(tint, power * .06 * (6 - i)))
	draw_circle(at, 1.5, Color.WHITE)


func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	var offset_x := clampf(camera.get_screen_center_position().x - 320.0, 0, 512) if camera else 0.0
	# No tablet a câmera pode enxergar até 144 px acima da sala.
	# Ampliar a pintura em torno da soleira, sem mover os apoios físicos.
	var extra := maxf(0, get_viewport_rect().size.y - 360.0)
	var width := 990.0 + extra * 1.75
	var sky_x := (1066.0 - width * .889) * offset_x / 512.0
	var sky_y := 6.0 - extra
	var height := 282.0 + extra * 1.15
	draw_rect(Rect2(-320, -360, 1800, 1080), NIGHT)
	draw_texture_rect(SKY, Rect2(sky_x, sky_y, width, height), false, Color("ccddf7"))
	_viaduct(offset_x)
	_lamp(114)
	_lamp(795)
	_rain(extra)
	_street()
	# Batente do acesso à cidade e túnel da recepção.
	_art(GATE, Rect2(-10, 185, 70, 88), Color("aebfdd"))
	draw_rect(Rect2(3, 171, 48, 15), NIGHT)
	_label("CIDADE", Vector2(27, 182), 48, 9, ICE)
	# Identificação fixa no pórtico, sem cobrir o brasão.
	var entrance := Vector2(sky_x + width * .889, -extra * .67)
	_art(BEAM, Rect2(entrance.x - 84, entrance.y + 51, 168, 38))
	draw_rect(Rect2(entrance.x - 66, entrance.y + 56, 132, 21), NIGHT)
	draw_line(entrance + Vector2(-66, 78), entrance + Vector2(66, 78), ICE, 1.5)
	_label("CENTRAL DE POLÍCIA", entrance + Vector2(0, 71), 132, 11, Color.WHITE)
	for side in [-1, 1]:
		_glow(Vector2(entrance.x + width * .04 * side, sky_y + height * .624), ICE, 15, .45)


func _viaduct(offset_x: float) -> void:
	# Guarda-corpo recuado. Os vãos deixam a cidade visível entre as colunas.
	var x := fposmod(offset_x * .15, 76.0) - 76.0
	while x < 900:
		draw_rect(Rect2(x, 226, 76, 46), Color("07142a8a"))
		draw_rect(Rect2(x, 226, 76, 3), Color("203850"))
		draw_rect(Rect2(x, 226, 76, 1), Color("7bb5cd"))
		draw_rect(Rect2(x, 226, 4, 46), Color("152a43"))
		draw_rect(Rect2(x + 4, 228, 1, 44), Color("496780"))
		draw_rect(Rect2(x + 11, 231, 16, 2), Color("42869c"))
		x += 76.0


func _lamp(x: float) -> void:
	_art(LIGHT, Rect2(x - 30, 103, 142, 169), Color("94afca"))
	var emitter := Vector2(x + 73, 125)
	var cone := PackedVector2Array([emitter + Vector2(-18, 0), emitter + Vector2(18, 0),
		emitter + Vector2(66, 147), emitter + Vector2(-66, 147)])
	draw_colored_polygon(cone, Color("bdeaff16"))
	_glow(emitter, ICE, 29, .33)


func _rain(extra: float) -> void:
	for i in 100:
		var y := fposmod(i * 93.3 + _time * (126.0 + i % 5 * 26), 276.0 + extra) - extra
		var p := Vector2(fposmod(i * 163.57, 1180.0) - y * .12, y)
		draw_line(p, p + Vector2(-1, 7), Color("c5e9ff47"), .6, true)


func _street() -> void:
	# A borda clara é o piso. O duto de manutenção fica abaixo da colisão.
	for x in range(0, 1152, 224):
		_art(BEAM, Rect2(x, 316, 224, 48), Color("455674"))
	for x in range(0, 896, 448):
		_art(PAVEMENT, Rect2(x, 272, 448, 49))
	_art(PAVEMENT, Rect2(896, 240, 256, 47))
	_art(BEAM, Rect2(896, 281, 256, 54), Color("8d9cba"))
	_art(BARRIER, Rect2(208, 239, 64, 34))
	_art(CAR, CRUISER)
	_art(BARRIER, Rect2(766, 255, 36, 18))
	var flash := .5 + .5 * sin(_time * 9)
	_glow(Vector2(413, 213), Color("26aaff"), 23, flash)
	_glow(Vector2(434, 213), Color("ff392c"), 22, 1.0 - flash)
	# A viga está presa por dois cabos. O macaco agarra a cinta inferior.
	for x in [519, 569]:
		draw_line(Vector2(x, -160), Vector2(x, 148), NIGHT, 2)
		draw_line(Vector2(x + 1, -160), Vector2(x + 1, 148), Color("7793ab"), .8)
	_art(BEAM, Rect2(509, 142, 70, 25))
	draw_line(Vector2(552, 157), Vector2(552, 166), Color("8196aa"), 4)
