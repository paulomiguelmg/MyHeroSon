class_name ScreamShot
extends Projectile

## Grito sônico da Forma Morcego: uma onda curta que vai abrindo
## (o desenho e a área de dano crescem enquanto ela anda) e some logo.
## Bate em parede como um tiro comum.

## Quanto a onda cresce (escala) do começo ao fim da vida.
@export var end_scale: float = 1.8

var _start_lifetime: float = 0.0

@onready var _visual: Node2D = $Visual


func _ready() -> void:
	super()
	_start_lifetime = lifetime


func _physics_process(delta: float) -> void:
	super(delta)
	var progress: float = 1.0 - clampf(lifetime / _start_lifetime, 0.0, 1.0)
	var grow: float = lerpf(1.0, end_scale, progress)
	_visual.scale = Vector2(grow, grow)
	hitbox.scale = Vector2(grow, grow)
	# some aos poucos no fim
	_visual.modulate.a = 1.0 - maxf(progress - 0.7, 0.0) / 0.3
