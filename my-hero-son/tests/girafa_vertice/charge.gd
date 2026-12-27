extends Node2D

## A carga magnética viaja por cima das passarelas e se prende ao apoio.
## Durante todo o trajeto e o pavio, um ataque do herói a desarma.
signal disarmed
signal exploded

const FUSE := 2.20
const FX := preload("res://entities/effects/explosion.tscn")
const HOT := Color(1.0, 0.53, 0.08)
var destination: Vector2
var _origin: Vector2
var _flight: float
var _elapsed := 0.0
var _pulse := 0.0
var _trail := PackedVector2Array()


func _ready() -> void:
	_origin = global_position
	_flight = clampf(_origin.distance_to(destination) / 390.0, 0.68, 1.14)
	$Health.died.connect(_intercept)


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	_elapsed += delta
	if _elapsed < _flight:
		var t := _elapsed / _flight
		# A altura do arco independe da distância até o apoio.
		global_position = _origin.lerp(destination, t) - Vector2(0, 380.0 * t * (1.0 - t))
		$Shell.rotation += delta * 9
		_trail.append(global_position)
	elif _elapsed - delta < _flight:
		global_position = destination
		Audio.play(&"shield_block", destination)
	if _trail.size() > 10 or (_elapsed >= _flight and not _trail.is_empty()):
		_trail.remove_at(0)
	var armed_time := maxf(0.0, _elapsed - _flight)
	_pulse = 0.5 + 0.5 * sin(armed_time * (10.0 + 5.0 * armed_time))
	$Shell.material.set_shader_parameter(&"pulse", _pulse)
	queue_redraw()
	if armed_time >= FUSE:
		queue_free()
		exploded.emit()


func _intercept() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	disarmed.emit()
	var spark := FX.instantiate() as Explosion
	spark.position = position
	spark.max_radius = 12
	spark.duration = 0.21
	spark.sound = &""
	get_parent().add_child.call_deferred(spark)


func _draw() -> void:
	for i in range(1, _trail.size()):
		var t := i / 10.0
		draw_line(to_local(_trail[i - 1]), to_local(_trail[i]), Color(HOT, t * 0.9), 1 + 4 * t, true)
	draw_circle(Vector2.ZERO, 15.0 + 4.0 * _pulse, Color(1, 0.15, 0, 0.18))
	if _elapsed >= _flight:
		var remaining := clampf(1.0 - (_elapsed - _flight) / FUSE, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 15.0, -PI / 2, TAU * remaining - PI / 2, 42, HOT, 2.0, true)
