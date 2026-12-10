class_name SoldierWalker
extends CharacterBody2D

## Soldado robô andador: patrulha para um lado, vira ao encontrar parede
## ou borda, machuca ao encostar e explode ao morrer.

const HIT_FLASH_COLOR: Color = Color(2.5, 2.5, 2.5)
const HIT_FLASH_TIME: float = 0.08
## Distância (px) à frente dos pés onde procura chão.
const LEDGE_CHECK_AHEAD: float = 10.0
const LEDGE_CHECK_DEPTH: float = 12.0

@export var walk_speed: float = 40.0
@export var gravity: float = 1350.0
@export var max_fall_speed: float = 500.0
## 1 = começa indo para a direita, -1 = esquerda.
@export var start_direction: int = -1
@export var explosion_scene: PackedScene

var direction: int = -1
## Empurrão recebido (ex.: investida da Forma Rinoceronte).
var _knockback: Knockback = Knockback.new()

@onready var health: HealthComponent = $HealthComponent
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _ledge_ray: RayCast2D = $LedgeRay


func _ready() -> void:
	direction = start_direction
	_update_facing()
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	if _sprite.sprite_frames:
		# Com arte, o retângulo greybox some.
		$Visual/Body.visible = false
		_sprite.play(&"walk")


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	if is_on_floor() and _should_turn():
		direction = -direction
		_update_facing()
	velocity.x = direction * walk_speed
	_knockback.apply(self, delta)
	move_and_slide()


## Empurra o inimigo (o Player chama na investida da Forma Rinoceronte).
func apply_knockback(push_velocity: Vector2) -> void:
	_knockback.push(push_velocity, self)


func _should_turn() -> bool:
	if is_on_wall() and signf(get_wall_normal().x) == -direction:
		return true
	_ledge_ray.force_raycast_update()
	return not _ledge_ray.is_colliding()


func _update_facing() -> void:
	_visual.scale.x = direction
	_ledge_ray.position.x = LEDGE_CHECK_AHEAD * direction
	_ledge_ray.target_position = Vector2(0.0, LEDGE_CHECK_DEPTH)


func _on_damaged(_amount: int, _from_position: Vector2) -> void:
	_visual.modulate = HIT_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, HIT_FLASH_TIME)


func _on_died() -> void:
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position + Vector2(0.0, -16.0)
		get_parent().add_child(explosion)
	queue_free()
