class_name PlayerRunState
extends PlayerState

## Correndo no chão, com velocidade constante (sem aceleração).


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	player.move_horizontally(player.get_input_direction(), player.form.run_speed)


func physics_update(delta: float) -> void:
	if not player.is_on_floor():
		change_state(FALL)
		return
	if player.is_attack_locked():
		change_state(IDLE)
		return
	if player.wants_jump():
		change_state(JUMP)
		return
	if Input.is_action_just_pressed(&"dash"):
		change_state(DASH)
		return
	if try_swoop():
		return
	if try_charge():
		return
	if try_wall_climb(player.get_input_direction()):
		return
	var direction: int = player.get_input_direction()
	if direction == 0 or player.is_movement_locked():
		change_state(IDLE)
		return

	player.move_horizontally(direction, player.form.run_speed)
	player.apply_gravity(delta)
