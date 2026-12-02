class_name HurtboxComponent
extends Area2D

## Área que RECEBE dano. Repassa o golpe para o HealthComponent.
## Fica parada esperando: quem procura alvos é o HitboxComponent.

@export var health: HealthComponent


func _ready() -> void:
	monitoring = false
	monitorable = true


## Chamado por um HitboxComponent. Retorna true se o dano entrou.
func receive_hit(hitbox: HitboxComponent) -> bool:
	if health == null:
		return false
	return health.take_damage(hitbox.damage, hitbox.global_position)
