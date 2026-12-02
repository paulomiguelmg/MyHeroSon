class_name Projectile
extends Area2D

## Projétil genérico que anda em linha reta. O dano fica num
## HitboxComponent filho. Some ao bater em parede, ao acertar (se não
## atravessar) ou quando o tempo de vida acaba.

@export var speed: float = 360.0
@export var lifetime: float = 1.2
## Atravessa alvos (ex.: tiro carregado máximo).
@export var pierce: bool = false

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
	if not pierce:
		queue_free()


## Bateu no cenário (camada world).
func _on_body_entered(_body: Node2D) -> void:
	queue_free()
