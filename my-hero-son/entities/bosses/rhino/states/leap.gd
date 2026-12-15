extends BossRhinoState

## Salto com onda de choque:
## 1. Aviso: abaixa o corpo (fica avermelhado).
## 2. Salta em arco na direção do herói, com os punhos no alto.
## 3. Pouso: tremor, poeira e duas ondas pelo chão, uma para cada lado
##    (pule por cima). Levanta devagar (janela para o herói bater).

enum Phase { TELEGRAPH, AIR, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _airborne: bool = false
var _air_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.enraged_leap_telegraph_time if boss.is_enraged() else boss.leap_telegraph_time
	_airborne = false
	_air_timer = boss.leap_max_time
	boss.play_pose(BossRhino.POSE_CROUCH, &"", _timer * 0.6)
	boss.set_telegraph(true)


func physics_update(delta: float) -> void:
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			boss.apply_gravity(delta)
			_timer -= delta
			if _timer <= 0.0:
				_jump()
		Phase.AIR:
			_air_timer -= delta
			if not boss.is_on_floor():
				_airborne = true
				if _air_timer <= 0.0:
					boss.velocity.x = 0.0
			elif _airborne or _air_timer <= 0.0:
				_land()
				return
			boss.apply_gravity(delta)
		Phase.RECOVER:
			boss.velocity.x = 0.0
			boss.apply_gravity(delta)
			_timer -= delta
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_leap_damage(false)


func _jump() -> void:
	_phase = Phase.AIR
	boss.set_telegraph(false)
	boss.set_pose(BossRhino.POSE_LEAP)
	boss.set_leap_damage(true)
	boss.face_target()
	boss.spawn_dust(boss.global_position)
	# Tempo no ar de um salto que sobe e desce até a mesma altura.
	var flight_time: float = 2.0 * boss.leap_jump_velocity / boss.gravity
	var target_x: float = boss.target.global_position.x if boss.target else boss.global_position.x
	var max_speed: float = boss.leap_max_horizontal_speed * boss.get_speed_multiplier()
	boss.velocity = Vector2(
		clampf((target_x - boss.global_position.x) / flight_time, -max_speed, max_speed),
		-boss.leap_jump_velocity
	)


func _land() -> void:
	_phase = Phase.RECOVER
	_timer = boss.leap_recover_time
	boss.set_leap_damage(false)
	boss.velocity.x = 0.0
	boss.land_impact()
	boss.spawn_quake_waves()
	boss.play_pose(BossRhino.POSE_CROUCH, BossRhino.POSE_RISE, boss.leap_recover_time * 0.4)
