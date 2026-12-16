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

## Tempo (s) fincada antes de sumir.
@export var stuck_time: float = 0.6
## Ritmo (s) do brilho da ponta (fica fácil de ver no fundo escuro).
@export var blink_time: float = 0.08

## Dano (0 = o da cena).
var damage: int = 0

var _stuck: bool = false
var _timer: float = 0.0


func _ready() -> void:
	super()
	if damage > 0:
		hitbox.damage = damage


func _physics_process(delta: float) -> void:
	_timer += delta
	queue_redraw()
	if not _stuck:
		super(delta)
		return
	modulate.a = clampf(1.0 - (_timer / stuck_time), 0.0, 1.0)
	if _timer >= stuck_time:
		queue_free()


func is_stuck() -> bool:
	return _stuck


func _draw() -> void:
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
