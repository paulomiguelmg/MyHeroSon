extends Hostage

const KIT := preload("res://assets/sprites/central/street.png")
const CONSTABLE := preload("res://assets/sprites/central/officer.png")
## Recortes do topo do quepe à sola. A referência é a arte do Aurora em pé
## (64 px), não os 48 px de sua colisão. A corrida mantém a mesma escala.
const POSES := [Rect2(161, 2, 404, 721), Rect2(740, 7, 567, 700), Rect2(1470, 8, 610, 714)]
const OFFICER_HEIGHT := 64.0 * 1.2
const UNIFORM_SCALE := OFFICER_HEIGHT / 721.0
@export var hop_barrier := true
var _time := 0.0
var _uniform: Sprite2D


func _ready() -> void:
	super()
	texture_filter = TEXTURE_FILTER_LINEAR
	$CellBack.hide()
	$Frame.hide()
	$Door.hide()
	if is_rescued():
		set_process(false)
		return
	# Mantém a tranca, os 3 PV, o resgate, o sinal e o movimento da cena-base.
	$Lock/Plate.hide()
	$Lock/Keyhole.hide()
	_officer.self_modulate.a = 0
	_uniform = Sprite2D.new()
	_uniform.texture = CONSTABLE
	_uniform.region_enabled = true
	_uniform.region_rect = POSES[0]
	_uniform.scale = Vector2.ONE * UNIFORM_SCALE
	_uniform.position.y = -OFFICER_HEIGHT * .5
	_officer.add_child(_uniform)
	# Barras e trava ficam na frente do policial até o resgate.
	$Door.show()
	var bars := $Door.get_children()
	for i in bars.size():
		var bar := bars[i] as ColorRect
		bar.color = Color("8db2c7")
		bar.size = Vector2(1.5, 76)
		bar.position = Vector2([-23, -13, 12, 22][i], -77)
	for x in [-9, 6]:
		var frame := ColorRect.new()
		frame.color = Color("283452")
		frame.position = Vector2(x, -9)
		frame.size = Vector2(3, 18)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lock.add_child(frame)
	var latch := Sprite2D.new()
	latch.texture = KIT
	latch.region_enabled = true
	latch.region_rect = Rect2(544, 497, 67, 75)
	latch.scale = Vector2(.22, .24)
	_lock.add_child(latch)
	rescued.connect(queue_redraw)


func _process(delta: float) -> void:
	if not is_instance_valid(_uniform):
		set_process(false)
		return
	_time += delta
	if not is_rescued():
		# Respira com as botas apoiadas, inclusive no arquivo de 80 px.
		var height := OFFICER_HEIGHT - .35 * (1.0 - cos(_time * 4))
		_uniform.scale.y = height / _uniform.region_rect.size.y
		_uniform.position.y = -height * .5
		return
	var travel := absf(_officer.position.x)
	if travel > 0:
		_uniform.flip_h = run_speed < 0
		_uniform.region_rect = POSES[1 + floori(travel / 14) % 2]
		_uniform.scale.y = UNIFORM_SCALE
		# Passa por cima da barreira baixa entre a cela e o saguão.
		var u := clampf((travel - 55.0) / 112.0, 0.0, 1.0)
		var hop := 26 * sin(PI * u) if hop_barrier else 0.0
		var half_height := _uniform.region_rect.size.y * UNIFORM_SCALE * .5
		_uniform.position.y = -half_height - hop - 2 * absf(sin(travel * .224))


func _draw() -> void:
	# Batente fino para preservar a altura livre do arquivo e a posição da tranca.
	draw_texture_rect_region(KIT, Rect2(-42, -80, 84, 4), Rect2(482, 348, 394, 53))
	draw_texture_rect_region(KIT, Rect2(-42, -76, 84, 76), Rect2(482, 401, 394, 300))
	draw_line(Vector2(-5, -78), Vector2(5, -78), Color("70ffbc") if is_rescued() else Color("ff9831"), 2)
