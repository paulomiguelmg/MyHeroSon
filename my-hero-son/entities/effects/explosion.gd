class_name Explosion
extends Node2D

## Explosão simples desenhada em código: círculos que crescem e somem.
## Instancie, posicione e adicione à cena; ela se apaga sozinha.

const CORE_COLOR: Color = Color(1.0, 0.95, 0.6)
const RING_COLOR: Color = Color(1.0, 0.55, 0.15)
const SMOKE_COLOR: Color = Color(0.35, 0.35, 0.4)
## Quantos "estouros" saem em volta do centro.
const PUFF_COUNT: int = 5

@export var duration: float = 0.4
@export var max_radius: float = 16.0
## Som ao nascer (vazio = mudo). O chefe usa `boss_explode` na explosão final.
@export var sound: StringName = &"enemy_explode"

var _time: float = 0.0
var _puff_offsets: Array[Vector2] = []


func _ready() -> void:
	if sound != &"":
		Audio.play(sound, global_position)
	for i: int in PUFF_COUNT:
		var angle: float = TAU * i / PUFF_COUNT + randf_range(-0.3, 0.3)
		_puff_offsets.append(Vector2.from_angle(angle) * randf_range(0.4, 0.8) * max_radius)


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _time / duration
	var radius: float = max_radius * (0.3 + 0.7 * t)
	# Arredonda para o pixel art não ficar borrado.
	for offset: Vector2 in _puff_offsets:
		draw_circle((offset * t).round(), roundf(radius * 0.45), SMOKE_COLOR if t > 0.5 else RING_COLOR)
	draw_circle(Vector2.ZERO, roundf(radius * (1.0 - t)), CORE_COLOR)
