extends BossNinjaMonkeyState

## Balanço até uma viga (`data["to"]`), sem física: a posição segue um arco.
## De viga em viga o arco desce no meio (como um pêndulo); do chão para a
## viga é um salto que passa um pouco acima da linha reta. Ao chegar, fica
## pendurado.

var _to_index: int = 0
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _from_hanging: bool = true
var _duration: float = 0.8
var _t: float = 0.0


func enter(_previous_state: StringName, data: Dictionary) -> void:
	_to_index = int(data.get("to", boss.perch_index))
	boss.perch_index = _to_index
	boss.flying = true
	boss.velocity = Vector2.ZERO
	boss.crossing = data.get("crossing", false)
	_from_hanging = boss.hanging
	_from = boss.global_position
	_to = boss.get_perch_point(_to_index)
	if not _from_hanging:
		# de pé, os pés chegam embaixo da viga; lá ele vira e pendura
		_to += Vector2(0.0, boss.body_length)
	var stride := clampf(_from.distance_to(_to) / 380.0, 0.78, 1.5)
	_duration = maxf(boss.get_swing_duration() * stride, 0.30)
	_t = 0.0
	boss.set_facing(int(signf(_to.x - _from.x)))


func physics_update(delta: float) -> void:
	_t = minf(_t + delta / _duration, 1.0)
	var eased: float = (1.0 - cos(_t * PI)) / 2.0
	var arc: float = sin(_t * PI) * (boss.swing_dip if _from_hanging else -boss.leap_arc)
	boss.global_position = _from.lerp(_to, eased) + Vector2(0.0, arc)
	# Cambalhota no fogo cruzado, impulso pendular nas trocas de guarda.
	if boss.crossing:
		boss.roll_body(-TAU * eased)
	elif _from_hanging:
		boss.roll_body(0.54 * sin(_t * TAU))
	else:
		boss.roll_body(PI * sin(PI * eased) * .22)
	if _t >= 1.0:
		boss.flying = false
		boss.set_hanging(true)
		boss.global_position = boss.get_perch_point(_to_index)
		change_state(KUNAI if boss.crossing else PERCH)


func exit() -> void:
	boss.crossing = false
	boss.roll_body(0.0)
	boss.flying = false
