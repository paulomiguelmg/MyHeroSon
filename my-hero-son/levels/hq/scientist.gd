class_name HQScientist
extends Sprite2D

## Uma pose por desenho. Cada par indica o quadro e a duração em centésimos.
enum Station { WORKSHOP, COMMS }

const ADJUST_TOOL := [
	Vector2i(0, 64), Vector2i(1, 26), Vector2i(2, 13), Vector2i(3, 16),
	Vector2i(4, 32), Vector2i(5, 20), Vector2i(4, 28), Vector2i(5, 41),
	Vector2i(6, 24), Vector2i(7, 63), Vector2i(6, 16), Vector2i(5, 14),
	Vector2i(4, 18), Vector2i(3, 29), Vector2i(2, 15), Vector2i(1, 38),
]
const CHECK_MAP := [
	Vector2i(0, 78), Vector2i(1, 38), Vector2i(2, 19), Vector2i(3, 12),
	Vector2i(4, 25), Vector2i(2, 29), Vector2i(3, 14), Vector2i(4, 48),
	Vector2i(5, 16), Vector2i(6, 68), Vector2i(7, 55), Vector2i(6, 32),
	Vector2i(5, 16), Vector2i(4, 31), Vector2i(3, 16), Vector2i(2, 14),
	Vector2i(1, 22),
]
## Centro das solas medido em cada célula, relativo ao canto superior esquerdo.
const TOOL_FEET := [186, 179, 171, 163, 176, 172, 172, 175]
const MAP_FEET_Y := [608, 608, 608, 609, 608, 609, 608, 609]
const NOTICE_DISTANCE := 82.0
const RELEASE_DISTANCE := 110.0
const GREETING_SECONDS := 1.25
const RETURN_STEP := 0.075

@export var station: Station = Station.WORKSHOP
@export var hero: Player

var _cycle: Array
var _step := 0
var _hold := 0.0
var _near := false
var _greeting := false


func _ready() -> void:
	_cycle = ADJUST_TOOL if station == Station.WORKSHOP else CHECK_MAP
	_play_step(0 if station == Station.WORKSHOP else 4)


func _process(delta: float) -> void:
	var distance := absf(hero.global_position.x - global_position.x)
	if not _near and distance < NOTICE_DISTANCE:
		_near = true
		_greeting = true
		_hold = minf(_hold, RETURN_STEP)
	elif distance > RELEASE_DISTANCE:
		_near = false
	_hold -= delta
	if _hold > 0.0:
		return
	if _greeting:
		# Baixar a ferramenta ou o tablet antes de olhar para Miguel.
		if frame > 0:
			_pose(frame - 1)
			_hold += RETURN_STEP
		if frame == 0:
			_greeting = false
			_step = 0
			_hold = GREETING_SECONDS
		return
	_play_step((_step + 1) % _cycle.size())


func _play_step(index: int) -> void:
	_step = index
	var key: Vector2i = _cycle[index]
	_pose(key.x)
	_hold += key.y * 0.01


func _pose(index: int) -> void:
	frame = index
	if station == Station.WORKSHOP:
		offset = Vector2(-TOOL_FEET[index], -593)
	else:
		offset = Vector2(-175, -MAP_FEET_Y[index])
