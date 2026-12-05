class_name MiniBat
extends Area2D

## Morceguinho-robô do enxame do chefe Morcego.
## Persegue o herói devagar (voando em zigue-zague), estoura ao encostar
## (dando dano) e cai com 1 tiro ou golpe. Some sozinho depois de um tempo.
## Não colide com o cenário: voa por cima de tudo.

@export var speed: float = 70.0
## Zigue-zague: amplitude (px/s na vertical) e voltas por segundo.
@export var wobble_amplitude: float = 40.0
@export var wobble_speed: float = 1.5
@export var lifetime: float = 9.0
@export var explosion_scene: PackedScene

## Quem ele persegue (o chefe preenche ao soltar).
var target: Player

var _time: float = 0.0
var _gone: bool = false

@onready var _health: HealthComponent = $HealthComponent
@onready var _contact: HitboxComponent = $ContactHitbox
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	_time = randf() * TAU
	_health.died.connect(burst)
	_contact.hit_landed.connect(_on_hit_landed)


func _physics_process(delta: float) -> void:
	_time += delta
	lifetime -= delta
	if lifetime <= 0.0:
		burst()
		return
	var velocity: Vector2 = Vector2.ZERO
	if is_instance_valid(target):
		var goal: Vector2 = target.global_position + Vector2(0.0, -BossBat.TARGET_CHEST_HEIGHT)
		velocity = (goal - global_position).normalized() * speed
		_visual.scale.x = signf(velocity.x) if velocity.x != 0.0 else _visual.scale.x
	velocity.y += sin(_time * wobble_speed * TAU) * wobble_amplitude
	global_position += velocity * delta
	# asinhas batendo
	_visual.scale.y = 0.6 + 0.4 * absf(sin(_time * 8.0))


## Estoura (acertou o herói, morreu ou o tempo acabou).
func burst() -> void:
	if _gone:
		return
	_gone = true
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position
		get_parent().add_child.call_deferred(explosion)
	queue_free()


func _on_hit_landed(_hurtbox: HurtboxComponent) -> void:
	burst()
