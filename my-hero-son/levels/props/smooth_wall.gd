class_name SmoothWall
extends StaticBody2D

## Parede lisa (chapa de metal polido): ninguém desliza nem dá wall-jump
## nela, porque as mãos escorregam. Só quem crava as garras (Forma com
## escalada, tag `&"wall_climb"`) consegue subir. Serve de "portão" de
## exploração: um caminho que só a escalada abre.
## A origem é o canto superior esquerdo. Como é sólida (camada world),
## dá para pisar em cima dela normalmente.

## Grupo usado pelo Player para saber se a parede encostada é lisa.
const GROUP: StringName = &"smooth_wall"
## Distância (px) entre os rebites das bordas.
const RIVET_STEP: int = 16
## Juntas das chapas a cada quantos rebites.
const PLATE_RIVETS: int = 3
## Brilhos verticais: posição (fração da largura) e largura (px).
const SHINES: Array[Vector2] = [Vector2(0.25, 2.0), Vector2(0.42, 1.0), Vector2(0.72, 2.0)]

@export var wall_size: Vector2 = Vector2(32.0, 144.0)
@export_group("Cores")
@export var plate_color: Color = Color(0.25, 0.3, 0.42)
@export var shine_color: Color = Color(0.55, 0.64, 0.8)
@export var edge_color: Color = Color(0.11, 0.12, 0.2)
@export var rivet_color: Color = Color(0.42, 0.48, 0.62)

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group(GROUP)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = wall_size
	_shape.shape = shape
	_shape.position = wall_size / 2.0
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, wall_size)
	draw_rect(rect, plate_color)
	# Brilhos verticais do metal polido (deixam claro que é liso).
	for shine: Vector2 in SHINES:
		draw_rect(Rect2(roundf(wall_size.x * shine.x), 2.0, shine.y, wall_size.y - 4.0), shine_color)
	# Juntas das chapas e rebites nas bordas.
	var joint_step: int = RIVET_STEP * PLATE_RIVETS
	for y: int in range(joint_step, int(wall_size.y), joint_step):
		draw_line(Vector2(0.0, y), Vector2(wall_size.x, y), edge_color, 1.0)
	for y: int in range(RIVET_STEP / 2, int(wall_size.y), RIVET_STEP):
		draw_rect(Rect2(2.0, y, 1.0, 1.0), rivet_color)
		draw_rect(Rect2(wall_size.x - 3.0, y, 1.0, 1.0), rivet_color)
	draw_rect(rect, edge_color, false, 1.0)
