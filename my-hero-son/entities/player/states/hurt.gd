class_name PlayerHurtState
extends PlayerState

## Levou dano: é empurrado para trás e para cima e perde o controle
## por um instante. A invencibilidade vem do HealthComponent.

## Empurrão: x = para longe do golpe, y = para cima (px/s).
@export var knockback: Vector2 = Vector2(150.0, 220.0)
## Tempo (s) sem controle.
@export var stun_time: float = 0.35

## Contato simples: recuo curto, sem lançar Miguel nem cortar o arco do salto.
@export var contact_speed: float = 80.0
@export var contact_stun_time: float = 0.12

var _timer: float = 0.0


func enter(_previous_state: StringName, data: Dictionary) -> void:
	var contact: bool = data.get("contact", false)
	_timer = contact_stun_time if contact else stun_time
	var from_position: Vector2 = data.get("from_position", player.global_position)
	var push_side: int = int(signf(player.global_position.x - from_position.x))
	if push_side == 0:
		push_side = -player.facing
	player.set_facing(-push_side)
	if contact:
		player.velocity.x = push_side * contact_speed
	else:
		player.velocity = Vector2(push_side * knockback.x, -knockback.y)
	player.is_dash_jumping = false


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		change_state(get_ground_state() if player.is_on_floor() else FALL)
		return
	player.apply_gravity(delta)
