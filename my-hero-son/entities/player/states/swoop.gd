class_name PlayerSwoopState
extends PlayerState

## Rasante (Forma com `FormData.swoop_speed` > 0, ex.: Morcego).
## Apertar `special` (no chão ou no ar): o herói mergulha para a frente e
## sobe de novo, desenhando um "V" arredondado. Durante o rasante ele é
## intocável e o corpo dá dano em quem encostar. Um rasante por pulo.

var _elapsed: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	player.set_facing(player.get_input_direction())
	player.swoop_ready = false
	player.is_dash_jumping = false
	_elapsed = 0.0
	player.set_swoop_active(true)
	_apply_velocity()


func exit() -> void:
	player.set_swoop_active(false)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= player.form.swoop_duration or player.is_on_wall():
		change_state(get_ground_state() if player.is_on_floor() and player.velocity.y >= 0.0 else FALL)
		return
	_apply_velocity()


## Velocidade vertical segue um cosseno: desce no começo, sobe no fim.
func _apply_velocity() -> void:
	var progress: float = clampf(_elapsed / player.form.swoop_duration, 0.0, 1.0)
	player.velocity = Vector2(player.facing * player.form.swoop_speed,
		player.form.swoop_drop_speed * cos(PI * progress))
