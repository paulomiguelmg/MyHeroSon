class_name TigerQuake
extends Projectile

## Onda de energia do pisão do Tigre: corre pelo chão (pule por cima).
## Mais alta e "terrosa" que a ondinha de choque do pouso: crista âmbar
## com pedras do chão quebrado e um rastro de pedrinhas voando.
## A origem fica no chão; a arte olha para a direita e espelha sozinha.

## Ronco da onda correndo pelo chão.
const QUAKE_SOUND: StringName = &"quake"

## Altura (px) e largura (px) da área de dano.
@export var height: float = 30.0
@export var width: float = 14.0

@onready var _hit_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _pebbles: CPUParticles2D = $Pebbles


func _ready() -> void:
	super()
	Audio.play(QUAKE_SOUND, global_position)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, height)
	_hit_shape.shape = rect
	_hit_shape.position = Vector2(0.0, -height / 2.0)
	if direction < 0:
		_sprite.flip_h = true
		_sprite.offset.x = -_sprite.offset.x
	# as pedrinhas voam para trás da onda
	_pebbles.direction = Vector2(-direction, -2.0)
