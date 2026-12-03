extends BossTigerState

## Canhão do braço: mira (o canhão brilha), dispara e se recupera.
## Normal: 1 tiro baixo (pule por cima).
## Furioso: tiro baixo e depois tiro alto (fique no chão para o alto passar).

enum Phase { TELEGRAPH, FIRING, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _heights: Array[float] = []


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.enraged_cannon_telegraph_time if boss.is_enraged() else boss.cannon_telegraph_time
	_heights = [boss.cannon_low_height]
	if boss.is_enraged():
		_heights.append(boss.cannon_high_height)
	boss.set_telegraph(true)
	boss.set_cannon_glow(true)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _timer > 0.0:
		return
	match _phase:
		Phase.TELEGRAPH:
			boss.set_telegraph(false)
			_phase = Phase.FIRING
			_fire_next()
		Phase.FIRING:
			_fire_next()
		Phase.RECOVER:
			change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_cannon_glow(false)


func _fire_next() -> void:
	boss.fire_cannon_shot(_heights.pop_front())
	if _heights.is_empty():
		_phase = Phase.RECOVER
		_timer = boss.cannon_recover_time
		boss.set_cannon_glow(false)
	else:
		_timer = boss.cannon_shot_interval
