class_name PlayerWallJumpState
extends PlayerState

## Impulso para longe da parede. Durante um instante o input horizontal
## fica travado, depois o jogador pode voltar para a parede (e escalar
## com wall-jumps seguidos). Segurar dash ao pular = wall-jump com dash.

var _wall_side: int = 0
var _lock_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_wall_side = player.get_wall_jump_side()
	if _wall_side == 0:
		_wall_side = -player.facing

	player.is_dash_jumping = Input.is_action_pressed(&"dash")
	var kick_speed: float = player.form.wall_jump_velocity.x
	if player.is_dash_jumping:
		kick_speed = player.form.dash_speed

	player.start_jump(player.form.wall_jump_velocity.y)
	player.velocity.x = -_wall_side * kick_speed
	player.set_facing(-_wall_side)
	_lock_timer = player.form.wall_jump_lock_time


func physics_update(delta: float) -> void:
	_lock_timer -= delta
	if player.velocity.y >= 0.0:
		change_state(FALL)
		return
	if try_air_actions():
		return
	if _lock_timer <= 0.0 and try_wall_climb(player.get_input_direction()):
		return

	player.apply_jump_cut()
	if _lock_timer <= 0.0:
		player.move_horizontally(player.get_input_direction(), player.get_air_speed())
	player.apply_gravity(delta)
