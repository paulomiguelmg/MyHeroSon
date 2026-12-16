extends BossSamuraiPigState

## Corte relâmpago:
## 1. Aviso: em guarda, avermelhado, com a lâmina brilhando (`iai_warn_time`).
## 2. Atravessa a arena rente ao chão até a parede (a área de dano é baixa:
##    no degrau ou pulando, o corte passa por baixo).
## 3. Para na parede (faíscas); no duelo solta uma onda de volta.
## Depois vai para a janela (Idle).

enum Phase { WARN, DASH, RECOVER }

var _phase: Phase = Phase.WARN
var _timer: float = 0.0
var _dash_frames: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.WARN
	_timer = boss.iai_warn_time
	boss.velocity.x = 0.0
	boss.set_guard_stance(true)
	boss.set_telegraph(true)
	boss.blade_glint()


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.WARN:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				_dash()
		Phase.DASH:
			boss.velocity.x = boss.facing * boss.iai_speed * boss.get_speed_multiplier()
			_dash_frames += 1
			if (_dash_frames > 1 and boss.is_on_wall()) or _timer <= 0.0:
				_stop()
		Phase.RECOVER:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_slash_active(false)
	boss.set_telegraph(false)
	boss.set_guard_stance(false)


func _dash() -> void:
	_phase = Phase.DASH
	_timer = boss.iai_max_time
	_dash_frames = 0
	boss.set_guard_stance(false)
	boss.set_telegraph(false)
	boss.set_slash_active(true)
	boss.velocity.x = boss.facing * boss.iai_speed * boss.get_speed_multiplier()


func _stop() -> void:
	_phase = Phase.RECOVER
	_timer = boss.iai_recover_time
	boss.velocity.x = 0.0
	boss.set_slash_active(false)
	boss.slash_stop_impact()
	if boss.is_dueling():
		boss.spawn_wave(-boss.facing)
