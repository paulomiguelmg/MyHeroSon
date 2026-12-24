class_name HQNinjaDog
extends Sprite2D

## Companheiro do QG. Não participa das camadas de combate nem bloqueia o jogador.
enum DogState { WATCH, STAND, RUN, GREET }

const LEFT_LIMIT := 114.0
const RIGHT_LIMIT := 475.0
const FOLLOW_GAP := 49.0
const CALL_DISTANCE := 103.0
const TURN_DISTANCE := 16.0
const RUN_SPEED := 173.0
const ACCELERATION := 760.0
const STRIDE := 87.0
const FIRST_RUN_FRAME := 4
const RUN_FRAMES := 8
const STAND_TIME := 0.21
const GREETING_TIME := 1.35
const REST_TIME := 4.65
## Altura das solas na célula de 362 px. Na suspensão as patas sobem do chão.
const ROOT_Y := [329, 329, 329, 329, 329, 295, 296, 296, 301, 299, 298, 298]

@export var hero: Player
var state: DogState = DogState.WATCH
var _time := 0.0
var _speed := 0.0
var _travel := 0.0
var _goal := 0.0


func _ready() -> void:
	_goal = position.x
	_pose(0)


func _physics_process(delta: float) -> void:
	_time += delta
	var gap := hero.position.x - position.x
	match state:
		DogState.WATCH, DogState.GREET:
			if absf(gap) > TURN_DISTANCE:
				flip_h = gap > 0.0
			var spot := _beside_hero(-signf(gap))
			if absf(gap) > CALL_DISTANCE and absf(spot - position.x) > TURN_DISTANCE:
				_stand(-signf(gap))
			elif absf(gap) < TURN_DISTANCE and is_zero_approx(hero.velocity.x):
				# Se Miguel parou em cima dele, procura espaço do lado livre.
				_stand(1.0 if hero.position.x < RIGHT_LIMIT - FOLLOW_GAP else -1.0)
			elif state == DogState.GREET:
				_pose(2 if _time > 0.24 and _time < 0.88 else 1)
				if _time >= GREETING_TIME:
					_change(DogState.WATCH, 0)
			elif _time >= REST_TIME and is_zero_approx(hero.velocity.x):
				# Troca de lado quando Miguel para. Nos extremos, aguarda junto a ele.
				var other := signf(gap)
				if absf(_beside_hero(other) - hero.position.x) > TURN_DISTANCE:
					_stand(other)
				else:
					_change(DogState.GREET, 1)
			else:
				_pose(1 if (_time > 1.1 and _time < 1.8) or _time > 4.0 else 0)
		DogState.STAND:
			if _time >= STAND_TIME:
				_speed = 0.0
				_travel = 0.0
				_change(DogState.RUN, FIRST_RUN_FRAME)
		DogState.RUN:
			_run(delta)


func _beside_hero(side: float) -> float:
	return clampf(hero.position.x + side * FOLLOW_GAP, LEFT_LIMIT, RIGHT_LIMIT)


func _stand(side: float) -> void:
	_goal = _beside_hero(side)
	flip_h = _goal > position.x
	_change(DogState.STAND, 3)


func _run(delta: float) -> void:
	# Prolonga a passada se Miguel se afasta, sem inverter a corrida no meio de um dash.
	var direction := 1.0 if flip_h else -1.0
	var follow := _beside_hero(-direction)
	if (follow - _goal) * direction > 0.0:
		_goal = follow
	var distance := absf(_goal - position.x)
	var braking := sqrt(2.0 * ACCELERATION * distance)
	_speed = move_toward(_speed, minf(RUN_SPEED, braking), ACCELERATION * delta)
	var last_x := position.x
	position.x = move_toward(position.x, _goal, _speed * delta)
	_travel += absf(position.x - last_x)
	_pose(FIRST_RUN_FRAME + floori(_travel / STRIDE * RUN_FRAMES) % RUN_FRAMES)
	if is_equal_approx(position.x, _goal):
		flip_h = hero.position.x > position.x
		_change(DogState.GREET, 1)


func _change(next: DogState, pose: int) -> void:
	state = next
	_time = 0.0
	_pose(pose)


func _pose(index: int) -> void:
	frame = index
	offset.y = 181.0 - ROOT_Y[index]
