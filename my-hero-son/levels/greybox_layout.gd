@tool
class_name GreyboxLayout
extends StaticBody2D

## Monta uma sala de teste a partir de retângulos simples ("greybox").
## Edite a lista `blocks` no Inspetor: cada Rect2 (x, y, largura, altura)
## vira um bloco sólido. O desenho aparece também no editor.
##
## Com `tile_texture` (ex.: assets/tilesets/city_tiles.png), cada bloco é
## pintado com células de 16x16 em vez da cor lisa: a primeira linha usa o
## piso com borda (se não houver outro bloco logo acima) e o resto, o
## recheio. Blocos finos (até 12 px) viram plataforma de metal.
## Salas novas devem usar um TileMapLayer com o TileSet
## assets/tilesets/city_tileset.tres (como a room_city_01); o greybox
## continua nas salas de teste e de chefe.

const TILE: int = 16
## Células do atlas (coluna, linha) de 16x16.
const TILE_TOP: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
const TILE_FILL: Array[Vector2i] = [Vector2i(2, 0), Vector2i(3, 0)]
const TILE_PLATFORM: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1)]
const PLATFORM_MAX_HEIGHT: float = 12.0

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

## Atlas de tiles (vazio = cor lisa do greybox).
@export var tile_texture: Texture2D:
	set(value):
		tile_texture = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_build_collisions()


func _draw() -> void:
	for block: Rect2 in blocks:
		if tile_texture:
			_draw_tiled(block)
		else:
			draw_rect(block, block_color)
		draw_rect(block, outline_color, false, 1.0)


func _draw_tiled(block: Rect2) -> void:
	var thin: bool = block.size.y <= PLATFORM_MAX_HEIGHT
	var covered_above: bool = _is_covered(block.position + Vector2(block.size.x * 0.5, -1.0))
	var y: float = 0.0
	var row: int = 0
	while y < block.size.y:
		var x: float = 0.0
		while x < block.size.x:
			var size: Vector2 = Vector2(minf(TILE, block.size.x - x), minf(TILE, block.size.y - y))
			var cells: Array[Vector2i] = TILE_FILL
			if thin:
				cells = TILE_PLATFORM
			elif row == 0 and not covered_above:
				cells = TILE_TOP
			# variação "aleatória" fixa (não muda a cada redesenho)
			var pick: int = absi(int(block.position.x + x) * 7 + int(block.position.y + y) * 13) / TILE
			var cell: Vector2i = cells[pick % cells.size()]
			draw_texture_rect_region(tile_texture, Rect2(block.position + Vector2(x, y), size),
				Rect2(Vector2(cell * TILE), size))
			x += TILE
		y += TILE
		row += 1


## Algum bloco cobre este ponto?
func _is_covered(point: Vector2) -> bool:
	for block: Rect2 in blocks:
		if block.has_point(point):
			return true
	return false


func _build_collisions() -> void:
	for block: Rect2 in blocks:
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = block.size
		var collision: CollisionShape2D = CollisionShape2D.new()
		collision.shape = shape
		collision.position = block.get_center()
		collision.one_way_collision = one_way
		add_child(collision)
