class_name PlayerDashState
extends PlayerState

## Dash com duração fixa, no chão ou no ar.
## - Chão: termina ao soltar o botão, virar para trás, bater na parede ou
##   acabar o tempo. Pular durante o dash = dash-jump (mantém a velocidade).
## - Ar: horizontal, sem gravidade, consome um dash aéreo.

var _timer: float = 0.0
var _in_air: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	player.set_facing(player.get_input_direction())
	_timer = player.form.dash_duration
	_in_air = not player.is_on_floor()
	if _in_air:
		player.air_dashes_left -= 1
		player.velocity.y = 0.0
	player.velocity.x = player.facing * player.form.dash_speed


func physics_update(delta: float) -> void:
	_timer -= delta
	if _in_air:
		_air_dash()
	else:
		_ground_dash(delta)


func _ground_dash(delta: float) -> void:
	if player.wants_jump():
		player.is_dash_jumping = true
		change_state(JUMP)
		return
	# Saiu da borda dashando: cai mantendo o embalo.
	if not player.is_on_floor():
		player.is_dash_jumping = true
		change_state(FALL)
		return
	var released: bool = not Input.is_action_pressed(&"dash")
	var turned_back: bool = player.get_input_direction() == -player.facing
	if _timer <= 0.0 or released or turned_back or player.is_on_wall():
		change_state(get_ground_state())
		return

	player.velocity.x = player.facing * player.form.dash_speed
	player.apply_gravity(delta)


func _air_dash() -> void:
	if player.is_on_floor():
		change_state(get_ground_state())
		return
	if player.wants_jump() and player.form.can_wall_jump and player.get_adjacent_wall() != 0:
		change_state(WALL_JUMP)
		return
	if _timer <= 0.0 or player.is_on_wall():
		change_state(FALL)
		return

	player.velocity = Vector2(player.facing * player.form.dash_speed, 0.0)
