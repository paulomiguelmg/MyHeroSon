extends BossRhinoState

## Pausa curta em pé, respirando e olhando para o herói, e escolhe o próximo
## ataque. Se o herói passa para o outro lado, reage depois de `turn_delay` e
## vira abaixando o corpo (pose de virada), em vez de espelhar seco.
## Nunca repete um ataque mais de duas vezes seguidas.

const MAX_REPEATS: int = 2
const ATTACKS: Array[StringName] = [&"Charge", &"Charge", &"Leap", &"Rocks", &"Burrow"]

var _timer: float = 0.0
## Quanto tempo (s) o herói está do outro lado.
var _behind_timer: float = 0.0
## Tempo (s) que falta da pose de virada.
var _turn_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	_behind_timer = 0.0
	_turn_timer = 0.0
	boss.velocity.x = 0.0
	boss.set_charging(false)
	if _is_target_behind():
		_turn()
	elif boss.get_pose() != BossRhino.POSE_IDLE and boss.get_pose() != BossRhino.POSE_RISE:
		boss.play_pose(BossRhino.POSE_RISE, BossRhino.POSE_IDLE)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _turn_timer > 0.0:
		_turn_timer -= delta
		return
	if _is_target_behind():
		_behind_timer += delta
		if _behind_timer >= boss.turn_delay:
			_turn()
		return
	_behind_timer = 0.0
	if _timer <= 0.0 and boss.is_on_floor() and boss.target != null:
		change_state(boss.pick_attack(ATTACKS, MAX_REPEATS))


func _is_target_behind() -> bool:
	if boss.target == null:
		return false
	var side: float = signf(boss.target.global_position.x - boss.global_position.x)
	return side != 0.0 and int(side) != boss.facing


func _turn() -> void:
	_behind_timer = 0.0
	_turn_timer = boss.turn_time
	boss.face_target()
	boss.play_pose(BossRhino.POSE_TURN, BossRhino.POSE_IDLE, boss.turn_time)
	boss.spawn_dust(boss.global_position)
