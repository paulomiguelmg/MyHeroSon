class_name HealthDrop
extends Area2D

## Cura que os policiais jogam na luta da dupla: cai (pode vir num arco,
## `velocity`), para no chão ou num degrau fino, cura `heal_amount` ao
## encostar e some sozinha em `lifetime` (pisca antes de sumir).
## Não machuca ninguém. A origem fica embaixo (no chão quando pousada).
## Placeholder desenhado por código até a arte.

const PICKUP_SOUND: StringName = &"capsule"
const SHELL_COLOR: Color = Color(0.9, 0.92, 0.96)
const CORE_COLOR: Color = Color(0.25, 0.85, 0.45)
const CROSS_COLOR: Color = Color(1.0, 1.0, 1.0)
## Camadas onde ela pousa: world (1) e os degraus finos (hero_platform, 256).
const WORLD_LAYER: int = 1
const PLATFORM_LAYER: int = 256
## Tamanho (px) do desenho: casca e núcleo; cruz do núcleo.
const SHELL_SIZE: Vector2 = Vector2(10, 12)
const CORE_SIZE: Vector2 = Vector2(6, 8)
const CROSS_LONG: float = 4.0
const CROSS_THIN: float = 2.0

## Vida que cura.
@export var heal_amount: int = 4
## Tempo (s) até sumir sozinha.
@export var lifetime: float = 8.0
## Queda.
@export var fall_gravity: float = 600.0
@export var max_fall_speed: float = 420.0
## Pisca nos últimos `blink_before_end` s, trocando a cada `blink_time`.
@export var blink_before_end: float = 2.0
@export var blink_time: float = 0.1

## Ignora plataformas mais altas que o destino da cura lançada.
var target_floor_y := -INF
## Velocidade (px/s) enquanto cai (quem joga pode dar um arco).
var velocity: Vector2 = Vector2.ZERO

var _landed: bool = false
var _timer: float = 0.0
var _taken: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= lifetime:
		queue_free()
		return
	var left: float = lifetime - _timer
	visible = left > blink_before_end or int(left / blink_time) % 2 == 0
	if not _landed:
		_fall(delta)


func is_landed() -> bool:
	return _landed


func _draw() -> void:
	draw_rect(Rect2(Vector2(-SHELL_SIZE.x / 2.0, -SHELL_SIZE.y), SHELL_SIZE), SHELL_COLOR)
	var core_top: float = -SHELL_SIZE.y + (SHELL_SIZE.y - CORE_SIZE.y) / 2.0
	draw_rect(Rect2(Vector2(-CORE_SIZE.x / 2.0, core_top), CORE_SIZE), CORE_COLOR)
	var center: Vector2 = Vector2(0.0, -SHELL_SIZE.y / 2.0)
	draw_rect(Rect2(center - Vector2(CROSS_THIN, CROSS_LONG) / 2.0, Vector2(CROSS_THIN, CROSS_LONG)), CROSS_COLOR)
	draw_rect(Rect2(center - Vector2(CROSS_LONG, CROSS_THIN) / 2.0, Vector2(CROSS_LONG, CROSS_THIN)), CROSS_COLOR)


## Cai com gravidade; um raio na direção do movimento acha onde pousar.
## Subindo, passa pelos degraus finos (de mão única, como o herói).
func _fall(delta: float) -> void:
	velocity.y = minf(velocity.y + fall_gravity * delta, max_fall_speed)
	var motion: Vector2 = velocity * delta
	var mask: int = WORLD_LAYER
	if velocity.y >= 0.0 and global_position.y + motion.y >= target_floor_y - 1.0:
		mask |= PLATFORM_LAYER
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + motion, mask)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position += motion
		return
	var normal: Vector2 = hit["normal"]
	if normal.y < -0.5 and velocity.y >= 0.0:
		global_position = hit["position"]
		velocity = Vector2.ZERO
		_landed = true
	elif absf(normal.x) > 0.5:
		# bateu de lado numa parede: perde o embalo de lado e continua caindo
		velocity.x = 0.0
		global_position.y += motion.y
	else:
		# bateu no teto: para de subir
		velocity.y = 0.0


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player == null or _taken or player.get_health().is_dead():
		return
	_taken = true
	player.get_health().heal(heal_amount)
	Audio.play(PICKUP_SOUND, global_position)
	queue_free()
