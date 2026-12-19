class_name Knockback
extends RefCounted

## Empurrão num inimigo comum (golpes corpo a corpo do herói e a investida
## da Forma Rinoceronte).
## O inimigo guarda um destes e chama `apply` logo antes do
## `move_and_slide()`: enquanto o empurrão dura, ele manda na velocidade
## horizontal (o inimigo regrava a velocidade a cada quadro, então somar
## não funcionaria) e vai freando até parar.

## Freada do empurrão (px/s²).
const FRICTION: float = 900.0
## Abaixo desta velocidade (px/s) o empurrão acabou.
const MIN_SPEED: float = 1.0
## Tranco de quem não sai do lugar (torre, planta): o desenho pula até
## JOLT_MAX px para o lado do empurrão (JOLT_PER_SPEED px por px/s) e volta
## em JOLT_TIME s.
const JOLT_PER_SPEED: float = 0.012
const JOLT_MAX: float = 4.0
const JOLT_TIME: float = 0.1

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


## Tranco só visual para inimigos presos no lugar: desloca o desenho
## (`visual`, parado em `base`) para o lado do empurrão e volta.
static func jolt(visual: Node2D, base: Vector2, push_velocity: Vector2) -> void:
	if push_velocity.x == 0.0:
		return
	var distance: float = minf(absf(push_velocity.x) * JOLT_PER_SPEED, JOLT_MAX)
	visual.position = base + Vector2(roundf(signf(push_velocity.x) * maxf(distance, 1.0)), 0.0)
	var tween: Tween = visual.create_tween()
	tween.tween_property(visual, "position", base, JOLT_TIME)
