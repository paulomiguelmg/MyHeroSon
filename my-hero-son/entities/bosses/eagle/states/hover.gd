extends BossEagleState

## Paira ao lado do herói (com peso, inclinando o corpo) e escolhe o próximo
## ataque: mergulho de garras, penas-lâmina ou ventania, sem repetir o mesmo
## mais de MAX_REPEATS vezes seguidas.

const MAX_REPEATS: int = 1
const ATTACKS: Array[StringName] = [&"TalonDive", &"Feathers", &"Gale"]

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.set_moving_contact(true)
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time


func exit() -> void:
	boss.set_moving_contact(false)


func physics_update(delta: float) -> void:
	boss.steer_toward(boss.get_hover_point(delta), boss.hover_speed * boss.get_speed_multiplier(), delta)
	boss.face_target_lazy()
	boss.update_flight_pose()
	_timer -= delta
	if _timer <= 0.0 and boss.target != null:
		change_state(boss.pick_attack(ATTACKS, MAX_REPEATS))
