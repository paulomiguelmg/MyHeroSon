class_name PlayerWallSlideState
extends PlayerState

## Deslizando na parede enquanto segura na direção dela.
## Encostar na parede recarrega o dash aéreo.

## Pequeno empurrão contra a parede para manter o contato.
const WALL_STICK_SPEED: float = 20.0

var _wall_side: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_wall_side = player.get_input_direction()
	if _wall_side == 0:
		_wall_side = player.get_adjacent_wall()
	player.set_facing(-_wall_side)
	player.is_dash_jumping = false
	player.air_dashes_left = player.form.max_air_dashes
	player.velocity.y = 0.0
	player.mark_wall_contact(_wall_side)


func physics_update(delta: float) -> void:
	if player.is_on_floor():
		change_state(get_ground_state())
		return
	if player.wants_jump():
		change_state(WALL_JUMP)
		return
	if try_wall_climb(_wall_side):
		return
	if player.get_input_direction() != _wall_side or not player.can_grip_wall(_wall_side):
		change_state(FALL)
		return

	player.mark_wall_contact(_wall_side)
	player.velocity.x = _wall_side * WALL_STICK_SPEED
	player.apply_gravity(delta, player.form.wall_slide_speed)
