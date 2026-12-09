class_name PlayerJumpState
extends PlayerState

## Subindo após um pulo. Soltar o botão corta a altura.
## Se vier de um dash, `player.is_dash_jumping` já está ligado e o
## movimento no ar usa a velocidade do dash.


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	player.start_jump(player.form.jump_velocity)


func physics_update(delta: float) -> void:
	# Chegou no topo (ou bateu a cabeça no teto).
	if player.velocity.y >= 0.0:
		change_state(FALL)
		return
	if try_air_actions():
		return
	if try_wall_climb(player.get_input_direction()):
		return

	player.apply_jump_cut()
	player.move_horizontally(player.get_input_direction(), player.get_air_speed())
	player.apply_gravity(delta)
