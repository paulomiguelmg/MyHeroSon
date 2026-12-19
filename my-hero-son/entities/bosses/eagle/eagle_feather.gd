class_name EagleFeather
extends Projectile

## Pena-lâmina da Águia: voa reta (na direção de `aim_direction`), acerta o
## herói uma vez e some; ao bater no cenário fica cravada um instante (sem
## dano) e desaparece. Atravessa os degraus finos (só bate na camada world).
## A ponta brilha piscando, para ser fácil de ver no céu escuro.

## Tempo (s) cravada no chão antes de sumir e o ritmo (s) do brilho.
const STUCK_TIME: float = 0.5
const BLINK_TIME: float = 0.08

## Dano (o chefe usa menos nas penas que caem na ventania). 0 = o da cena.
var damage: int = 0

var _stuck: bool = false
var _timer: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	super()
	if damage > 0:
		hitbox.damage = damage


func _physics_process(delta: float) -> void:
	_timer += delta
	if not _stuck:
		_sprite.frame = int(_timer / BLINK_TIME) % 2
		super(delta)
		return
	_sprite.modulate.a = clampf(1.0 - (_timer / STUCK_TIME), 0.0, 1.0)
	if _timer >= STUCK_TIME:
		queue_free()


func is_stuck() -> bool:
	return _stuck


## Bateu no cenário: fica cravada (a ponta entra um pouco) e para de machucar.
func _on_body_entered(_body: Node2D) -> void:
	if _stuck:
		return
	_stuck = true
	_timer = 0.0
	_sprite.frame = 0
	hitbox.set_deferred("monitoring", false)
	hitbox.active = false
