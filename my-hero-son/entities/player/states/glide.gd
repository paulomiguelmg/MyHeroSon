class_name PlayerGlideState
extends PlayerState

## Planando (Forma com `FormData.glide_fall_speed` > 0 e a tag `glide`, ex.:
## Águia). No ar, segurando o especial, as asas abrem: a queda freia até
## `glide_fall_speed` e o herói anda para os lados em `glide_speed`.
## Soltar o especial fecha as asas (volta a cair). Dá para dar wall-jump,
## dash aéreo, deslizar na parede e mergulhar com as garras daqui.


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	player.is_dash_jumping = false


func physics_update(delta: float) -> void:
	var direction: int = player.get_input_direction()
	if player.is_on_floor():
		change_state(get_ground_state())
		return
	if not Input.is_action_pressed(&"special") or not player.can_glide() or player.is_diving():
		change_state(FALL)
		return
	if try_air_actions():
		return
	if direction != 0 and player.form.can_wall_jump and player.can_grip_wall(direction):
		change_state(WALL_SLIDE)
		return

	player.move_horizontally(direction, player.form.glide_speed)
	var form: FormData = player.form
	if player.velocity.y > form.glide_fall_speed:
		# Abriu as asas caindo rápido: freia até a queda lenta.
		player.velocity.y = maxf(player.velocity.y - form.glide_brake * delta, form.glide_fall_speed)
	else:
		player.velocity.y = minf(player.velocity.y + form.gravity * delta, form.glide_fall_speed)
