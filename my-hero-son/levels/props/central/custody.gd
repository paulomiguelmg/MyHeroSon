extends Hostage

const KIT := preload("res://assets/sprites/central/street.png")
const CONSTABLE := preload("res://assets/sprites/central/officer.png")
const POSES := [Rect2(161, 0, 404, 724), Rect2(740, 0, 567, 718), Rect2(1470, 0, 610, 720)]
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
	_uniform.scale = Vector2.ONE * .064
	_uniform.position.y = -26
	_officer.add_child(_uniform)
	# Barras e trava ficam na frente do policial até o resgate.
	$Door.show()
	for bar in $Door.get_children():
		bar.color = Color("8db2c7")
		bar.size = Vector2(1.5, 49)
		bar.position.y = -54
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
		_uniform.position.y = -26 + sin(_time * 4) * .65
		return
	var travel := _officer.position.x
	if travel > 0:
		_uniform.region_rect = POSES[1 + floori(travel / 14) % 2]
		# Passa por cima da barreira baixa entre a cela e o saguão.
		var u := clampf((travel - 55.0) / 112.0, 0.0, 1.0)
		var hop := 26 * sin(PI * u) if hop_barrier else 0.0
		_uniform.position.y = -23 - hop - 2 * absf(sin(travel * .224))


func _draw() -> void:
	draw_texture_rect_region(KIT, Rect2(-34, -67, 68, 68), Rect2(482, 348, 394, 353))
	draw_line(Vector2(-5, -61), Vector2(5, -61), Color("70ffbc") if is_rescued() else Color("ff9831"), 2)
