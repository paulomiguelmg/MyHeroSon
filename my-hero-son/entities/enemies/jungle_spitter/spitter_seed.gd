class_name SpitterSeed
extends Area2D

## Semente-granada da planta cuspidora (JungleSpitter): voa em arco com
## gravidade e estoura ao tocar o cenário (camada world) ou o herói. O
## estouro liga por um instante uma área de dano um pouco maior (quem está
## do lado do impacto também apanha) e solta um efeito pequeno.

## Estourou (o teste usa para saber onde caiu).
signal burst(at: Vector2)

@export var burst_effect_scene: PackedScene
## Tempo (s) que a área do estouro fica ligada.
@export var burst_time: float = 0.1
## Some sozinha depois deste tempo (s), se não bater em nada.
@export var lifetime: float = 4.0
## Giro (graus por segundo) do desenho no ar.
@export var spin_speed: float = 540.0

var velocity: Vector2 = Vector2.ZERO
## Gravidade (px/s²); quem cospe define (a mira usa o mesmo valor).
var fall_gravity: float = 640.0

var _burst: bool = false

@onready var hitbox: HitboxComponent = $Hitbox
@onready var burst_hitbox: HitboxComponent = $BurstHitbox
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	burst_hitbox.active = false
	hitbox.hit_landed.connect(_on_hit_landed)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _burst:
		return
	velocity.y += fall_gravity * delta
	position += velocity * delta
	_visual.rotation_degrees += spin_speed * delta * signf(velocity.x)
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func is_burst() -> bool:
	return _burst


func _on_hit_landed(_hurtbox: HurtboxComponent) -> void:
	_explode()


func _on_body_entered(_body: Node2D) -> void:
	_explode()


func _explode() -> void:
	if _burst:
		return
	_burst = true
	_visual.visible = false
	hitbox.active = false
	burst_hitbox.active = true
	burst.emit(global_position)
	if burst_effect_scene:
		var effect: Node2D = burst_effect_scene.instantiate() as Node2D
		effect.global_position = global_position
		get_parent().add_child.call_deferred(effect)
	get_tree().create_timer(burst_time, false, true).timeout.connect(queue_free)
