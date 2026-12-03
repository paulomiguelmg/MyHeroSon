class_name Projectile
extends Area2D

## Projétil genérico que anda em linha reta. O dano fica num
## HitboxComponent filho. Some ao bater em parede, ao acertar (se não
## atravessar) ou quando o tempo de vida acaba.

## Quanto (px) à frente do centro a faísca de impacto aparece.
const IMPACT_FORWARD: float = 4.0

@export var speed: float = 360.0
@export var lifetime: float = 1.2
## Atravessa alvos (ex.: tiro carregado máximo).
@export var pierce: bool = false
## Efeito criado onde o projétil acerta um alvo ou o cenário (opcional).
@export var impact_scene: PackedScene

## 1 = direita, -1 = esquerda.
var direction: int = 1

@onready var hitbox: HitboxComponent = $Hitbox


func _ready() -> void:
	hitbox.hit_landed.connect(_on_hit_landed)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_hit_landed(_hurtbox: HurtboxComponent) -> void:
	_spawn_impact()
	if not pierce:
		queue_free()


## Bateu no cenário (camada world).
func _on_body_entered(_body: Node2D) -> void:
	_spawn_impact()
	queue_free()


func _spawn_impact() -> void:
	if impact_scene == null:
		return
	var impact: Node2D = impact_scene.instantiate() as Node2D
	impact.global_position = global_position + Vector2(direction * IMPACT_FORWARD, 0.0)
	get_parent().add_child.call_deferred(impact)
