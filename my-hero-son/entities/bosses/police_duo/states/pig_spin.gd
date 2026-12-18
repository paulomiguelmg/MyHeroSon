extends BossSamuraiPigState

## Tornado de lâmina:
## 1. Aviso: avermelhado, a katana começa a girar devagar na mão, na frente
##    do corpo, com brilho (`spin_windup_time`).
## 2. Avança pela arena com a lâmina girando como hélice (área de dano na
##    frente, que acerta de novo a cada `spin_rehit_time`), até a parede,
##    `spin_max_distance` px (`spin_chain_max_distance` emendado no combo) ou
##    `spin_max_time` s. Furioso, mais rápido.
##    A área fica abaixo do degrau: no degrau ou pulando, escapa.
## 3. Para, a lâmina desacelera e vai para a janela (Idle).

enum Phase { WINDUP, ADVANCE, WIND_DOWN }

## Uma poeirinha a cada tanto (s) avançando.
const DUST_INTERVAL: float = 0.12

var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0
var _rehit_timer: float = 0.0
var _dust_timer: float = 0.0
var _start_x: float = 0.0
var _frames_moving: int = 0
var _started: bool = false
## Distância máxima (px) deste avanço (menor quando emenda no combo).
var _max_distance: float = 0.0


func enter(previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.WINDUP
	_started = false
	_max_distance = boss.spin_chain_max_distance if previous_state == COMBO else boss.spin_max_distance
	boss.set_guard_stance(false)


func physics_update(delta: float) -> void:
	if _phase == Phase.WINDUP and not _started:
		if wait_landing(delta):
			return
		_begin_windup()
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.WINDUP:
			boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.walk_accel * delta)
			if _timer <= 0.0:
				_advance()
		Phase.ADVANCE:
			boss.velocity.x = boss.facing * _get_speed()
			_frames_moving += 1
			_rehit_timer -= delta
			if _rehit_timer <= 0.0:
				_rehit_timer = boss.spin_rehit_time
				boss.rehit_spin()
			_dust_timer -= delta
			if _dust_timer <= 0.0:
				_dust_timer = DUST_INTERVAL
				boss.kick_dust(-boss.facing, 3)
			var traveled: float = absf(boss.global_position.x - _start_x)
			if (_frames_moving > 1 and boss.is_on_wall()) or traveled >= _max_distance or _timer <= 0.0:
				_wind_down()
		Phase.WIND_DOWN:
			boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.walk_accel * 2.0 * delta)
			boss.set_spin_rate(boss.spin_blade_turns_per_second * maxf(_timer / boss.spin_recover_time, 0.0))
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_spin_blade(false)
	boss.set_telegraph(false)


## Velocidade do avanço (px/s): mais rápido furioso e no duelo.
func _get_speed() -> float:
	var bonus: float = boss.spin_enraged_bonus if boss.is_enraged() else 1.0
	return boss.spin_speed * boss.get_speed_multiplier() * bonus


func _begin_windup() -> void:
	_started = true
	_timer = boss.spin_windup_time / boss.get_speed_multiplier()
	boss.face_target()
	boss.set_telegraph(true)
	boss.blade_glint()
	boss.set_pose(BossSamuraiPig.POSE_SPIN)
	boss.set_spin_blade(true, false)
	boss.set_spin_rate(boss.spin_windup_turns_per_second)


func _advance() -> void:
	_phase = Phase.ADVANCE
	_timer = boss.spin_max_time
	_rehit_timer = boss.spin_rehit_time
	_dust_timer = 0.0
	_frames_moving = 0
	_start_x = boss.global_position.x
	boss.set_telegraph(false)
	boss.set_spin_blade(true, true)
	boss.set_spin_rate(boss.spin_blade_turns_per_second)
	boss.velocity.x = boss.facing * _get_speed()


func _wind_down() -> void:
	_phase = Phase.WIND_DOWN
	_timer = boss.spin_recover_time
	boss.set_spin_blade(true, false)
	boss.slash_stop_impact()
