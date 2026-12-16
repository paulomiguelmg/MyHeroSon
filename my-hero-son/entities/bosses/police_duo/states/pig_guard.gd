extends BossSamuraiPigState

## Parado em guarda, de frente para o herói (golpes de frente batem na
## guarda). Se o herói passa para o outro lado, vira depois de `turn_delay`
## (dá tempo de bater pelas costas). Com `auto_attack`, escolhe o próximo
## ataque depois de `idle_time`; senão espera alguém mandar (`start_attack`).

const MAX_REPEATS: int = 2
const ATTACKS: Array[StringName] = [&"iai", &"iai", &"overhead"]

var _timer: float = 0.0
## Quanto tempo (s) o herói está do outro lado.
var _behind_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	_behind_timer = 0.0
	boss.velocity.x = 0.0
	boss.set_guard_stance(true)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _is_target_behind():
		_behind_timer += delta
		if _behind_timer >= boss.turn_delay:
			_behind_timer = 0.0
			boss.face_target()
		return
	_behind_timer = 0.0
	if boss.auto_attack and _timer <= 0.0 and boss.is_on_floor() and boss.target != null:
		boss.start_attack(boss.pick_attack(ATTACKS, MAX_REPEATS))


func exit() -> void:
	boss.set_guard_stance(false)


func _is_target_behind() -> bool:
	if boss.target == null:
		return false
	var side: float = signf(boss.target.global_position.x - boss.global_position.x)
	return side != 0.0 and int(side) != boss.facing
