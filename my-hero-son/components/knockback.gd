class_name Knockback
extends RefCounted

## Empurrão num inimigo comum (ex.: a investida da Forma Rinoceronte).
## O inimigo guarda um destes e chama `apply` logo antes do
## `move_and_slide()`: enquanto o empurrão dura, ele manda na velocidade
## horizontal (o inimigo regrava a velocidade a cada quadro, então somar
## não funcionaria) e vai freando até parar.

## Freada do empurrão (px/s²).
const FRICTION: float = 900.0
## Abaixo desta velocidade (px/s) o empurrão acabou.
const MIN_SPEED: float = 1.0

var velocity_x: float = 0.0


## Começa um empurrão. `push.y` < 0 dá um pulinho (só se estiver no chão).
func push(push_velocity: Vector2, body: CharacterBody2D) -> void:
	velocity_x = push_velocity.x
	if push_velocity.y != 0.0 and body.is_on_floor():
		body.velocity.y = push_velocity.y


func is_active() -> bool:
	return absf(velocity_x) > MIN_SPEED


## Troca a velocidade horizontal do corpo pela do empurrão enquanto ele dura.
func apply(body: CharacterBody2D, delta: float) -> void:
	if not is_active():
		return
	body.velocity.x = velocity_x
	velocity_x = move_toward(velocity_x, 0.0, FRICTION * delta)
