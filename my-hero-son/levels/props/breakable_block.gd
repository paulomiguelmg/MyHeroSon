class_name BreakableBlock
extends StaticBody2D

## Bloco rachado que só quebra com uma habilidade (tag) da Forma atual,
## usada durante o dash ou a investida (`Player.is_dash_impact`), ou por um
## tiro que quebra blocos (ex.: a broca da Forma Rinoceronte chama `shatter`).
## A origem do bloco é o canto superior esquerdo.

## Som do bloco quebrando.
const BREAK_SOUND: StringName = &"block_break"

## Tag de habilidade exigida (ver FormData.abilities).
@export var required_ability: StringName = &"break_blocks"
@export var block_size: Vector2 = Vector2(16.0, 96.0)
@export var block_color: Color = Color(0.55, 0.42, 0.3)
@export var crack_color: Color = Color(0.2, 0.14, 0.1)
## Marca no GameState para o bloco continuar quebrado depois (ao voltar à
## sala ou morrer). Vazio = o bloco volta sempre que a sala recomeça.
@export var persist_id: StringName = &""
## Folga (px) do detector para fora do bloco, para pegar o herói encostado.
@export var detector_margin: float = 6.0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _detector_shape: CollisionShape2D = $Detector/CollisionShape2D


func _ready() -> void:
	if not persist_id.is_empty() and GameState.has_flag(persist_id):
		queue_free()
		return
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = block_size
	_shape.shape = shape
	_shape.position = block_size / 2.0
	var detector: RectangleShape2D = RectangleShape2D.new()
	detector.size = block_size + Vector2(detector_margin * 2.0, 0.0)
	_detector_shape.shape = detector
	_detector_shape.position = block_size / 2.0
	queue_redraw()


func _physics_process(_delta: float) -> void:
	for body: Node2D in ($Detector as Area2D).get_overlapping_bodies():
		var player: Player = body as Player
		if player and player.is_dash_impact() and player.has_ability(required_ability):
			shatter()
			return


## A tag `ability` quebra este bloco?
func can_break_with(ability: StringName) -> bool:
	return ability == required_ability


## Quebra o bloco (e grava, se tiver `persist_id`).
func shatter() -> void:
	if is_queued_for_deletion():
		return
	Audio.play(BREAK_SOUND, global_position + block_size / 2.0)
	GameState.set_flag(persist_id)
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, block_size), block_color)
	draw_rect(Rect2(Vector2.ZERO, block_size), crack_color, false, 1.0)
	# Rachaduras em zigue-zague.
	var step: float = block_size.y / 6.0
	var x_left: float = block_size.x * 0.3
	var x_right: float = block_size.x * 0.7
	for i: int in 6:
		var from: Vector2 = Vector2(x_left if i % 2 == 0 else x_right, i * step)
		var to: Vector2 = Vector2(x_right if i % 2 == 0 else x_left, (i + 1) * step)
		draw_line(from, to, crack_color, 1.0)
