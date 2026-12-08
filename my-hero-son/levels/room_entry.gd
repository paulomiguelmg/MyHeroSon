@tool
class_name RoomEntry
extends Marker2D

## Ponto de entrada de uma sala: onde o herói aparece ao chegar por uma
## porta ou borda (SceneDoor) ou ao voltar de um checkpoint.
## A posição é a dos **pés** do herói (como a origem dele).
## Cada entrada tem um id único na sala (ex.: `from_city`, `start`).

## Grupo de todas as entradas (a Room procura por ele).
const GROUP: StringName = &"room_entry"
## Desenho no editor: tamanho do herói e cor.
const EDITOR_SIZE: Vector2 = Vector2(16, 48)
const EDITOR_COLOR: Color = Color(0.3, 1.0, 0.5, 0.6)

## Id da entrada (a SceneDoor da outra sala aponta para ele).
@export var entry_id: StringName = &"start"
## Para que lado o herói fica virado ao chegar (1 = direita, -1 = esquerda).
@export_range(-1, 1, 2) var facing: int = 1:
	set(value):
		facing = value
		queue_redraw()
## Entrada de borda: mantém a velocidade vertical (quem saiu pulando ou
## caindo entra no ar). Em portas fica desligado (o herói chega parado).
@export var keep_air_motion: bool = false
## Chegar aqui vira o checkpoint (ex.: entrada de sala de chefe).
@export var is_checkpoint: bool = false


func _ready() -> void:
	add_to_group(GROUP)


func _draw() -> void:
	# Só no editor: um retângulo do tamanho do herói e uma seta para o lado.
	if not Engine.is_editor_hint():
		return
	draw_rect(Rect2(Vector2(-EDITOR_SIZE.x / 2.0, -EDITOR_SIZE.y), EDITOR_SIZE), EDITOR_COLOR, false)
	var arrow_y: float = -EDITOR_SIZE.y / 2.0
	draw_line(Vector2(0, arrow_y), Vector2(facing * EDITOR_SIZE.x, arrow_y), EDITOR_COLOR, 2.0)
