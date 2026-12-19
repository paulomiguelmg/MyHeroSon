class_name PlayerFallState
extends PlayerState

## Caindo. Aqui vivem o coyote time e a entrada no wall-slide.


func physics_update(delta: float) -> void:
	var direction: int = player.get_input_direction()

	if player.is_on_floor():
		change_state(get_ground_state())
		return
	# Coyote time: acabou de sair da borda e ainda pode pular.
	if player.wants_jump() and player.has_coyote_time():
		change_state(JUMP)
		return
	if try_air_actions():
		return
	if try_wall_climb(direction):
		return
	if try_glide():
		return
	# Caindo e segurando na direção de uma parede: desliza nela.
	if (
		direction != 0
		and player.velocity.y > 0.0
		and player.form.can_wall_jump
		and player.can_grip_wall(direction)
	):
		change_state(WALL_SLIDE)
		return

	player.move_horizontally(direction, player.get_air_speed())
	player.apply_gravity(delta)
