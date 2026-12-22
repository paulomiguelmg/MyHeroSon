class_name HealthComponent
extends Node

## Vida de qualquer personagem: recebe dano, controla a invencibilidade
## depois de apanhar e avisa quando morre. Quem causa o dano é o
## HitboxComponent; quem recebe e repassa para cá é o HurtboxComponent.

signal health_changed(current: int, maximum: int)
## Levou dano. `from_position` é de onde veio o golpe (para o empurrão).
signal damaged(amount: int, from_position: Vector2)
signal died

@export var max_health: int = 16
## Tempo (s) sem levar dano depois de apanhar.
@export var invincibility_time: float = 1.0
## Ignora qualquer dano (ex.: chefe durante a apresentação).
@export var invulnerable: bool = false

var current_health: int = 0
## Origem do último dano aceito, disponível durante o sinal damaged.
var last_hit_was_contact: bool = false

var _invincibility_timer: float = 0.0


func _ready() -> void:
	current_health = max_health


func _physics_process(delta: float) -> void:
	_invincibility_timer = maxf(_invincibility_timer - delta, 0.0)


func is_dead() -> bool:
	return current_health <= 0


func is_invincible() -> bool:
	return _invincibility_timer > 0.0


## Aplica dano. Retorna false se o golpe foi ignorado (morto ou invencível).
func take_damage(amount: int, from_position: Vector2, body_contact: bool = false) -> bool:
	if invulnerable or is_dead() or is_invincible() or amount <= 0:
		return false
	last_hit_was_contact = body_contact
	current_health = maxi(current_health - amount, 0)
	_invincibility_timer = invincibility_time
	health_changed.emit(current_health, max_health)
	damaged.emit(amount, from_position)
	if is_dead():
		died.emit()
	return true


## Define a vida direto (ex.: o herói chega na sala nova com a vida que
## tinha). Limitada entre 1 e o máximo; não serve para matar.
func set_current(value: int) -> void:
	current_health = clampi(value, 1, max_health)
	health_changed.emit(current_health, max_health)


func heal(amount: int) -> void:
	if is_dead():
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)
