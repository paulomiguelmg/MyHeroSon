extends BossTigerState

## Bateu na parede durante a investida: quica para trás e fica tonto.

const WOBBLE_TIME: float = 0.12

var _timer: float = 0.0
var _facing: int = 1


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.stun_time
	_facing = boss.facing
	boss.velocity.x = -boss.facing * boss.stun_bounce_speed


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	if boss.is_on_floor():
		boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.stun_bounce_speed * delta * 4.0)
	_timer -= delta
	# Balança de um lado para o outro para mostrar que está tonto.
	boss.set_facing(_facing if fmod(_timer, WOBBLE_TIME * 2.0) > WOBBLE_TIME else -_facing)
	if _timer <= 0.0:
		change_state(IDLE)


func exit() -> void:
	boss.face_target()
