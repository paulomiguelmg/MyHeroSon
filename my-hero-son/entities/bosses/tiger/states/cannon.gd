extends BossTigerState

## Canhão do braço: mira (pose do canhão, boca brilhando e estrelinha de
## aviso), dispara e se recupera.
## Normal: 1 tiro baixo, com o canhão no quadril (pule por cima).
## Furioso: tiro baixo e depois ergue o canhão no ombro para o tiro alto
## (fique no chão para o alto passar). A pose avisa qual é qual.

enum Phase { TELEGRAPH, FIRING, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
## Fila de tiros: false = baixo, true = alto.
var _shots: Array[bool] = []


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.enraged_cannon_telegraph_time if boss.is_enraged() else boss.cannon_telegraph_time
	_shots = [false]
	if boss.is_enraged():
		_shots.append(true)
	boss.set_telegraph(true)
	boss.aim_cannon(false)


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
	boss.set_pose(BossTiger.POSE_IDLE)


func _fire_next() -> void:
	boss.fire_cannon_shot(_shots.pop_front())
	if _shots.is_empty():
		_phase = Phase.RECOVER
		_timer = boss.cannon_recover_time
		boss.set_cannon_glow(false)
	else:
		# troca de pose já no intervalo: o herói vê que o próximo é o alto
		boss.aim_cannon(_shots[0])
		_timer = boss.cannon_shot_interval
