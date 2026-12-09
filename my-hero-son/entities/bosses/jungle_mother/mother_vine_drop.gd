class_name MotherVineDrop
extends Node2D

## Cipó do alto da Planta-mãe. A origem é o ponto do chão onde ele cai.
## Primeiro uma marca pulsa no chão (aviso, `warn_time`); depois o cipó
## desce do teto (`height` px acima) até o chão, fica um instante e sobe.
## Machuca em todo o comprimento enquanto desce e enquanto está embaixo.

enum Phase { WARN, DROP, HOLD, RETRACT, DONE }

## Largura (px) da área de dano do cipó.
const HIT_WIDTH: float = 12.0
## Altura (px) do desenho do corpo do cipó (vira largura, porque ele é girado).
const BODY_THICKNESS: float = 12.0
## Pulsar da marca de aviso (rad/s) e alfa mínimo.
const WARN_PULSE_SPEED: float = 18.0
const WARN_MIN_ALPHA: float = 0.35

@export var height: float = 240.0
@export var warn_time: float = 0.9
@export var drop_speed: float = 900.0
@export var hold_time: float = 0.3
@export var retract_speed: float = 500.0

var _phase: Phase = Phase.WARN
var _timer: float = 0.0
var _extent: float = 0.0
var _shape: RectangleShape2D = RectangleShape2D.new()

@onready var hitbox: HitboxComponent = $Hitbox
@onready var _hit_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var _marker: Sprite2D = $Marker
@onready var _vine: Node2D = $Vine
@onready var _body: Sprite2D = $Vine/Body
@onready var _tip: Sprite2D = $Vine/Tip


func _ready() -> void:
	_hit_shape.shape = _shape
	_vine.position.y = -height
	_timer = warn_time
	hitbox.active = false
	_update()


func _physics_process(delta: float) -> void:
	match _phase:
		Phase.WARN:
			_timer -= delta
			_marker.modulate.a = lerpf(WARN_MIN_ALPHA, 1.0, (sin(_timer * WARN_PULSE_SPEED) + 1.0) * 0.5)
			if _timer <= 0.0:
				_phase = Phase.DROP
				hitbox.active = true
		Phase.DROP:
			_extent = minf(_extent + drop_speed * delta, height)
			if _extent >= height:
				_phase = Phase.HOLD
				_timer = hold_time
				_marker.visible = false
		Phase.HOLD:
			_timer -= delta
			if _timer <= 0.0:
				_phase = Phase.RETRACT
				hitbox.active = false
		Phase.RETRACT:
			_extent = maxf(_extent - retract_speed * delta, 0.0)
			if _extent <= 0.0:
				_phase = Phase.DONE
				queue_free()
	_update()


## Ainda avisando (o cipó não caiu).
func is_warning() -> bool:
	return _phase == Phase.WARN


## Subiu de volta (ou está subindo): não machuca mais.
func is_finished() -> bool:
	return _phase == Phase.RETRACT or _phase == Phase.DONE


func _update() -> void:
	var visible_extent: float = maxf(_extent, 1.0)
	_vine.visible = _extent > 0.0
	_body.region_rect = Rect2(0.0, 0.0, visible_extent, BODY_THICKNESS)
	_tip.position.x = _extent
	_shape.size = Vector2(HIT_WIDTH, visible_extent)
	_hit_shape.position = Vector2(0.0, -height + visible_extent * 0.5)
