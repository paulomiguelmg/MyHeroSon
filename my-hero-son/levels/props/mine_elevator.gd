class_name MineElevator
extends AnimatableBody2D

## Elevador de carga da Mina: uma plataforma (mão única: dá para subir nela
## por baixo) que vai e volta sozinha entre a parada de baixo (onde a cena
## põe o nó) e a de cima (`travel` px acima), esperando `wait_time` em cada
## parada. O herói em cima é levado junto (sync_to_physics). O cabo é
## desenhado do alto do poço (`cable_top`, px acima da parada de cima) até a
## gaiola. Origem = topo da plataforma, no meio.

## Altura (px) da gaiola acima do piso (o cabo prende no teto dela).
const CAGE_HEIGHT: float = 48.0
const CABLE_WIDTH: float = 4.0

@export var travel: float = 256.0
@export var speed: float = 80.0
## Espera (s) parado em cada ponta.
@export var wait_time: float = 1.2
## Começa lá em cima (senão, embaixo).
@export var start_at_top: bool = false
## Distância (px) do alto do cabo acima da parada de cima.
@export var cable_top: float = 32.0

var _bottom_y: float = 0.0
## 1 = descendo, -1 = subindo.
var _moving_dir: int = -1
var _wait: float = 0.0

@onready var _cable: Sprite2D = $Cable


func _ready() -> void:
	_bottom_y = position.y
	if start_at_top:
		position.y = _bottom_y - travel
		_moving_dir = 1
	_wait = wait_time
	_update_cable()


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	var target_y: float = _bottom_y if _moving_dir > 0 else _bottom_y - travel
	position.y = move_toward(position.y, target_y, speed * delta)
	if is_equal_approx(position.y, target_y):
		_moving_dir = -_moving_dir
		_wait = wait_time
	_update_cable()


## Parado na parada de baixo.
func is_waiting_at_bottom() -> bool:
	return _wait > 0.0 and is_equal_approx(position.y, _bottom_y)


## Parado na parada de cima.
func is_waiting_at_top() -> bool:
	return _wait > 0.0 and is_equal_approx(position.y, _bottom_y - travel)


func _update_cable() -> void:
	var top: float = _bottom_y - travel - cable_top
	var length: float = maxf(position.y - top - CAGE_HEIGHT, 0.0)
	_cable.position = Vector2(-CABLE_WIDTH / 2.0, -CAGE_HEIGHT - length)
	_cable.region_rect = Rect2(0.0, 0.0, CABLE_WIDTH, length)
