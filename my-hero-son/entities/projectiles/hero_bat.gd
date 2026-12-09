class_name HeroBat
extends Area2D

## Morceguinho da revoada do Miguel (tiro carregado da Forma Morcego).
## Sai voando para a frente em leque e, quando sente um inimigo perto
## (a área `Sense`), vira para ele. Estoura ao acertar. Voa por cima do
## cenário, como os morceguinhos do chefe.

@export var speed: float = 210.0
## Quanto (graus por segundo) ele consegue virar atrás do alvo.
@export var turn_speed: float = 300.0
@export var lifetime: float = 1.6
## Zigue-zague do voo: amplitude (px/s na vertical) e voltas por segundo.
@export var wobble_amplitude: float = 35.0
@export var wobble_speed: float = 3.0
@export var explosion_scene: PackedScene

## Direção inicial (quem solta preenche).
var direction: Vector2 = Vector2.RIGHT

var _time: float = 0.0
var _gone: bool = false

@onready var hitbox: HitboxComponent = $Hitbox
@onready var _sense: Area2D = $Sense
@onready var _visual: AnimatedSprite2D = $Visual


func _ready() -> void:
	_time = randf() * TAU
	hitbox.hit_landed.connect(_on_hit_landed)
	_visual.play(&"fly")


func _physics_process(delta: float) -> void:
	_time += delta
	lifetime -= delta
	if lifetime <= 0.0:
		burst()
		return
	var target: Area2D = _find_target()
	if target:
		var wanted: float = direction.angle_to(target.global_position - global_position)
		var max_turn: float = deg_to_rad(turn_speed) * delta
		direction = direction.rotated(clampf(wanted, -max_turn, max_turn))
	var velocity: Vector2 = direction * speed
	velocity.y += sin(_time * wobble_speed * TAU) * wobble_amplitude
	global_position += velocity * delta
	_visual.flip_h = direction.x < 0.0


## Estoura (acertou, ou o tempo acabou).
func burst() -> void:
	if _gone:
		return
	_gone = true
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position
		get_parent().add_child.call_deferred(explosion)
	queue_free()


## Hurtbox de inimigo mais perto dentro da área de faro.
func _find_target() -> Area2D:
	var best: Area2D = null
	var best_distance: float = INF
	for area: Area2D in _sense.get_overlapping_areas():
		var distance: float = global_position.distance_squared_to(area.global_position)
		if distance < best_distance:
			best_distance = distance
			best = area
	return best


func _on_hit_landed(_hurtbox: HurtboxComponent) -> void:
	burst()
