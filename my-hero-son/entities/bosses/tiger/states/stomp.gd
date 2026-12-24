extends BossTigerState

## Pisão com onda rente ao chão:
## 1. Antecipação: se ergue com as garras no alto (brilho de aviso) e segura
##    tremendo um instante.
## 2. Ação: bate as garras no chão. Tremor, poeira, faíscas e uma onda de
##    energia que corre pelo chão até o herói (pule por cima).
## 3. Recuperação: levanta devagar (janela para o herói bater).
## Furioso: dois pisões seguidos; o segundo avisa mais rápido. O intervalo
## entre as ondas dá tempo de pousar de um pulo antes da segunda.

enum Phase { RISE, SLAM, FOLLOWUP, RECOVER }

## Parte do aviso gasta subindo (o resto é segurando no alto, tremendo).
const RISE_FRACTION: float = 0.66

var phase: Phase = Phase.RISE
var _timer: float = 0.0
var _duration := 1.
var repeat := false
var _stomps_left: int = 0
## O brilho de aviso sai quando as garras chegam lá em cima.
var _glint_timer: float = 0.0


func progress() -> float:
	return clampf(1. - _timer / _duration, 0., 1.)


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	repeat = false
	_stomps_left = 2 if boss.is_enraged() else 1
	var telegraph: float = boss.enraged_stomp_telegraph_time if boss.is_enraged() else boss.stomp_telegraph_time
	_start_rise(telegraph)


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _glint_timer > 0.0:
		_glint_timer -= delta
		if _glint_timer <= 0.0:
			boss.spawn_glint(boss.stomp_glint_point, BossTiger.GLINT_COLOR)
	if _timer > 0.0:
		return
	match phase:
		Phase.RISE:
			phase = Phase.SLAM
			_timer = boss.stomp_slam_time
			_duration = _timer
			boss.set_telegraph(false)
			boss.play_pose(BossTiger.POSE_STOMP_SLAM, &"", boss.stomp_slam_time)
		Phase.SLAM:
			boss.stomp_impact()
			_stomps_left -= 1
			if _stomps_left > 0:
				phase = Phase.FOLLOWUP
				_timer = boss.stomp_followup_time
				_duration = _timer
			else:
				phase = Phase.RECOVER
				_timer = boss.stomp_recover_time
				_duration = _timer
				boss.play_pose(BossTiger.POSE_RECOVER, BossTiger.POSE_IDLE, boss.stomp_recover_time)
		Phase.FOLLOWUP:
			repeat = true
			_start_rise(boss.stomp_followup_telegraph_time)
		Phase.RECOVER:
			change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)


func _start_rise(telegraph: float) -> void:
	boss.face_target()
	phase = Phase.RISE
	_timer = telegraph
	_duration = _timer
	boss.set_telegraph(true)
	# Sobe em ~2/3 do aviso e segura tremendo no resto.
	var rise_time: float = telegraph * RISE_FRACTION
	boss.play_pose(BossTiger.POSE_STOMP_RISE, BossTiger.POSE_STOMP_HOLD, rise_time)
	_glint_timer = rise_time
