@tool
class_name GreyboxLayout
extends StaticBody2D

## Monta uma sala de teste a partir de retângulos simples ("greybox").
## Edite a lista `blocks` no Inspetor: cada Rect2 (x, y, largura, altura)
## vira um bloco sólido. O desenho aparece também no editor.

@export var blocks: Array[Rect2] = []:
	set(value):
		blocks = value
		queue_redraw()

@export var block_color: Color = Color(0.42, 0.44, 0.52):
	set(value):
		block_color = value
		queue_redraw()

## Plataformas finas: dá para subir por baixo e só pisar por cima.
@export var one_way: bool = false

@export var outline_color: Color = Color(0.68, 0.7, 0.78):
	set(value):
		outline_color = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_build_collisions()


func _draw() -> void:
	for block: Rect2 in blocks:
		draw_rect(block, block_color)
		draw_rect(block, outline_color, false, 1.0)


func _build_collisions() -> void:
	for block: Rect2 in blocks:
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = block.size
		var collision: CollisionShape2D = CollisionShape2D.new()
		collision.shape = shape
		collision.position = block.get_center()
		collision.one_way_collision = one_way
		add_child(collision)
