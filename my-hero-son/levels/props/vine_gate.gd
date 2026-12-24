class_name VineGate
extends StaticBody2D

## Parede de cipós que fecha uma passagem durante uma luta (subchefe).
## Origem no chão; a parede sobe `height` px. Fechar = os cipós brotam do
## chão até o topo (com colisão na camada world); abrir = afundam e somem.

## Largura (px) da parede (colisão e desenho).
const WIDTH: float = 24.0

@export var height: float = 240.0
## Tempo (s) brotando ou afundando.
@export var grow_time: float = 0.4

var _shape: RectangleShape2D = RectangleShape2D.new()
var _amount: float = 0.0
var _tween: Tween

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_shape.size = Vector2(WIDTH, height)
	_collision.shape = _shape
	_collision.position = Vector2(0.0, -height * 0.5)
	set_open_instant()


## Fecha a passagem (brota do chão).
func close() -> void:
	_collision.set_deferred(&"disabled", false)
	visible = true
	_animate(1.0)


## Abre a passagem (afunda e some).
func open() -> void:
	_collision.set_deferred(&"disabled", true)
	_animate(0.0)


func set_open_instant() -> void:
	_collision.disabled = true
	_set_amount(0.0)
	visible = false


func is_closed() -> bool:
	return not _collision.disabled


func _animate(goal: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_amount, _amount, goal, grow_time)
	if goal <= 0.0:
		_tween.tween_callback(func() -> void: visible = false)


func _set_amount(value: float) -> void:
	_amount = value
	queue_redraw()


func _draw() -> void:
	var length := roundi(height * _amount)
	if length < 2:
		return
	draw_rect(Rect2(-5,-length,10,length),Color("092029"))
	for side: int in [-1,1]:
		var stem := PackedVector2Array()
		for y in range(0,length+1,2):
			var x := side*(3.0+sin(y*0.14)*5.8)
			stem.append(Vector2(x,-y))
		draw_polyline(stem,Color("081b23"),9,true)
		draw_polyline(stem,Color("146053"),6,true)
		draw_polyline(stem,Color("5fa672"),2,true)
		for y in range(10,length,45):
			var p := Vector2(side*8,y*-1)
			draw_colored_polygon([p+Vector2(0,4),p+Vector2(side*9,-9),p+Vector2(-side*2,-5)],Color("ffbd69"))
	for y in range(32,length,45):
		draw_circle(Vector2(0,-y),6,Color("824f27"))
		draw_circle(Vector2(0,-y),4.5,Color("f6ce77"))
		draw_circle(Vector2(0,-y),3,Color("b41e41"))
