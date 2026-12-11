class_name PlayerIdleState
extends PlayerState

## Parado no chão.


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	player.velocity.x = 0.0


func physics_update(delta: float) -> void:
	if not player.is_on_floor():
		change_state(FALL)
		return
	# Recuperação de um golpe pesado: fica parado até o golpe soltar.
	if player.is_attack_locked():
		player.velocity.x = 0.0
		player.apply_gravity(delta)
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
	if try_wall_climb(player.facing):
		return
	if player.get_input_direction() != 0 and not player.is_movement_locked():
		change_state(RUN)
		return

	player.velocity.x = 0.0
	player.apply_gravity(delta)
