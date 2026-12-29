class_name Kunai
extends Projectile

## Kunai do Macaco ninja: voa reta (na direção de `aim_direction`), acerta o
## herói uma vez e some; ao bater no cenário fica fincada um instante (sem
## dano) e desaparece em `stuck_time`. Atravessa os degraus finos (só bate
## na camada world). Desenhada por código (placeholder até a arte).

const BLADE_COLOR: Color = Color(0.72, 0.76, 0.86)
const EDGE_COLOR: Color = Color(1.0, 1.0, 1.0)
const HANDLE_COLOR: Color = Color(0.22, 0.22, 0.3)
const RING_COLOR: Color = Color(0.9, 0.35, 0.3)
## Camada dos degraus finos (hero_platform, camada 9).
const PLATFORM_LAYER: int = 256
## Distância (px) entre as kunais desenhadas num grupo largo (`hit_width`).
const CLUSTER_GAP: float = 10.0

## Tempo (s) fincada antes de sumir.
@export var stuck_time: float = 0.6
## Ritmo (s) do brilho da ponta (fica fácil de ver no fundo escuro).
@export var blink_time: float = 0.08

## Dano (0 = o da cena).
var damage: int = 0
## Largura (px) da área de dano, de lado em relação ao voo (0 = a da cena).
## A chuva usa um grupo de kunais lado a lado que cobre um pedaço do degrau.
var hit_width: float = 0.0
## Finca também nos degraus finos (a chuva: não passa para quem está embaixo).
var sticks_on_platforms: bool = false
var step_y: float = INF

var _stuck: bool = false
var _timer: float = 0.0


func _ready() -> void:
	super()
	if damage > 0:
		hitbox.damage = damage
	if hit_width > 0.0:
		var shape_node: CollisionShape2D = hitbox.get_node("CollisionShape2D") as CollisionShape2D
		var shape: RectangleShape2D = (shape_node.shape as RectangleShape2D).duplicate() as RectangleShape2D
		shape.size.y = hit_width
		shape_node.shape = shape
	if sticks_on_platforms:
		collision_mask |= PLATFORM_LAYER


func _physics_process(delta: float) -> void:
	_timer += delta
	queue_redraw()
	if not _stuck:
		# A ponta pode passar a plataforma inteira entre dois ticks de física.
		if sticks_on_platforms and global_position.y + speed * delta + 5.0 >= step_y:
			global_position.y = step_y - 5.0
			_on_body_entered(null)
			return
		super(delta)
		return
	modulate.a = clampf(1.0 - (_timer / stuck_time), 0.0, 1.0)
	if _timer >= stuck_time:
		queue_free()


func is_stuck() -> bool:
	return _stuck


func _draw() -> void:
	# Num grupo largo, uma kunai a cada CLUSTER_GAP px na largura toda.
	var count: int = 1
	if hit_width > CLUSTER_GAP:
		count = int(hit_width / CLUSTER_GAP)
	for i: int in count:
		var side: float = (i - (count - 1) / 2.0) * CLUSTER_GAP
		draw_set_transform(Vector2(0.0, side))
		_draw_one()
	draw_set_transform(Vector2.ZERO)


func _draw_one() -> void:
	# Desenhada olhando para +x (a rotação aponta para onde voa).
	draw_rect(Rect2(-7, -1, 4, 2), HANDLE_COLOR)
	draw_rect(Rect2(-9, -1, 2, 2), RING_COLOR)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, -2), Vector2(3, -2), Vector2(7, 0), Vector2(3, 2), Vector2(-3, 2)]), BLADE_COLOR)
	var lit: bool = not _stuck and int(_timer / blink_time) % 2 == 0
	draw_rect(Rect2(4, -1, 2, 1), EDGE_COLOR if lit else BLADE_COLOR)


## Bateu no cenário: fica fincada e para de machucar.
func _on_body_entered(_body: Node2D) -> void:
	if _stuck:
		return
	_stuck = true
	_timer = 0.0
	hitbox.set_deferred("monitoring", false)
	hitbox.active = false
