class_name PlayerState
extends State

## Base dos estados do Player: guarda a referência ao Player e oferece
## atalhos usados por vários estados.

const IDLE: StringName = &"Idle"
const RUN: StringName = &"Run"
const JUMP: StringName = &"Jump"
const FALL: StringName = &"Fall"
const DASH: StringName = &"Dash"
const WALL_SLIDE: StringName = &"WallSlide"
const WALL_JUMP: StringName = &"WallJump"
const HURT: StringName = &"Hurt"
const SWOOP: StringName = &"Swoop"
const WALL_CLIMB: StringName = &"WallClimb"
const GLIDE: StringName = &"Glide"
const CHARGE: StringName = &"Charge"

## Preenchido pelo Player no _ready.
var player: Player


func change_state(next_state: StringName, data: Dictionary = {}) -> void:
	finished.emit(next_state, data)


## Estado certo ao tocar o chão: correndo se houver input, parado se não.
func get_ground_state() -> StringName:
	return RUN if player.get_input_direction() != 0 else IDLE


## Ações comuns no ar (wall-jump e dash aéreo). Retorna true se trocou de estado.
func try_air_actions() -> bool:
	if player.wants_jump() and player.get_wall_jump_side() != 0:
		change_state(WALL_JUMP)
		return true
	if try_swoop():
		return true
	if Input.is_action_just_pressed(&"dash") and player.air_dashes_left > 0:
		change_state(DASH)
		return true
	return false


## Rasante (Formas que têm): apertar especial. Retorna true se trocou.
func try_swoop() -> bool:
	if Input.is_action_just_pressed(&"special") and player.can_swoop():
		change_state(SWOOP)
		return true
	return false


## Investida com o chifre (Formas com `charge_speed` > 0, ex.: Rinoceronte):
## apertar o especial no chão. Retorna true se trocou.
func try_charge() -> bool:
	if Input.is_action_just_pressed(&"special") and player.can_charge():
		change_state(CHARGE)
		return true
	return false


## Planar (Formas com `glide_fall_speed` > 0, ex.: Águia): segurando o
## especial caindo, as asas abrem. Retorna true se trocou.
func try_glide() -> bool:
	if player.velocity.y < 0.0 or not Input.is_action_pressed(&"special") or not player.can_glide() \
			or player.is_diving():
		return false
	change_state(GLIDE)
	return true


## Escalada (Formas com `climb_speed` > 0, ex.: Tigre): segurando o
## especial encostado na parede do lado `side`, as garras cravam.
## No chão, é preciso apertar também para cima. Retorna true se trocou.
func try_wall_climb(side: int) -> bool:
	if side == 0 or not player.can_wall_climb() or not Input.is_action_pressed(&"special"):
		return false
	if player.is_on_floor() and not Input.is_action_pressed(&"move_up"):
		return false
	if not player.is_touching_wall(side):
		return false
	change_state(WALL_CLIMB, {"side": side})
	return true
