class_name MotherVineSweep
extends Node2D

## Cipó rasteiro da Planta-mãe: sai dos pés dela e corre pelo chão para a
## frente (`direction`). Só a ponta espinhosa machuca (é baixa: pule por
## cima); o corpo do cipó que fica para trás é só visual. Ao chegar ao fim
## (`length`), o cipó para de machucar e some aos poucos.
## Origem no chão, no ponto de onde o cipó sai.

## Altura (px) do desenho do corpo do cipó.
const BODY_HEIGHT: float = 12.0

## 1 = direita, -1 = esquerda.
@export var direction: int = -1
@export var speed: float = 420.0
@export var length: float = 430.0
## Tempo (s) sumindo no fim.
@export var fade_time: float = 0.3

var _extent: float = 0.0
var _fading: bool = false
var _fade_timer: float = 0.0

@onready var hitbox: HitboxComponent = $Hitbox
@onready var _body: Sprite2D = $Body
@onready var _tip: Sprite2D = $Tip


func _ready() -> void:
	_tip.flip_h = direction < 0
	_update()


func _physics_process(delta: float) -> void:
	if _fading:
		_fade_timer -= delta
		modulate.a = clampf(_fade_timer / fade_time, 0.0, 1.0)
		if _fade_timer <= 0.0:
			queue_free()
		return
	_extent = minf(_extent + speed * delta, length)
	_update()
	if _extent >= length:
		_fading = true
		_fade_timer = fade_time
		hitbox.active = false


## Chegou ao fim (não machuca mais).
func is_finished() -> bool:
	return _fading


## Ponta do cipó, no mundo.
func get_tip_position() -> Vector2:
	return global_position + Vector2(_extent * direction, 0.0)


func _update() -> void:
	_body.region_rect = Rect2(0.0, 0.0, maxf(_extent, 1.0), BODY_HEIGHT)
	_body.position.x = -_extent if direction < 0 else 0.0
	_tip.position.x = _extent * direction
	hitbox.position.x = _extent * direction
