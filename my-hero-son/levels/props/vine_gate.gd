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
@onready var _sprite: Sprite2D = $Sprite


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
	var shown: float = maxf(roundf(height * value), 1.0)
	# o desenho cresce de baixo para cima (a ponta de cima aparece primeiro)
	_sprite.region_rect = Rect2(0.0, height - shown, WIDTH + 8.0, shown)
	_sprite.position.y = -shown
