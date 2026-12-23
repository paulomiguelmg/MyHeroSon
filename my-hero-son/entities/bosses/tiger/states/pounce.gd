extends BossTigerState

## Salto:
## 1. Antecipação: inclina e cai sobre as 4 patas (aviso).
## 2. Ação: pula em arco mirando onde o herói está, esticado para a frente.
## 3. Pouso: bate as garras no chão (poeira e tremor) e levanta devagar
##    (`pounce_recover_time`, janela para o herói bater).
## Furioso, a queda solta duas ondas de choque pelo chão.

enum Phase { TELEGRAPH, AIR, RECOVER }

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _vault: int = 0
var _airborne: bool = false
var _air_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.set_on_all_fours(true)
	_vault = 0
	if boss.distance_to_target() < 165.:
		# Ganha espaço sem perseguir o herói nem girar no meio do salto.
		var center := (boss.wall_limit(-1) + boss.wall_limit(1)) * .5
		_vault = 1 if boss.global_position.x < center else -1
		boss.set_facing(_vault)
	else:
		boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.pounce_telegraph_time
	_airborne = false
	_air_timer = boss.pounce_max_time
	boss.play_pose(BossTiger.POSE_DROP, BossTiger.POSE_CROUCH, boss.pounce_telegraph_time)
	boss.set_telegraph(_vault == 0)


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
					# segurança: preso no ar (não deve acontecer); cai reto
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
	boss.set_on_all_fours(false)
	boss.set_telegraph(false)
	boss.set_pounce_damage(false)


func _jump() -> void:
	_phase = Phase.AIR
	boss.set_telegraph(false)
	boss.set_pose(BossTiger.POSE_LEAP)
	boss.set_pounce_damage(_vault == 0)
	boss.spawn_dust(boss.global_position)
	# Tempo no ar de um salto que sobe e desce até a mesma altura.
	var flight_time: float = 2.0 * boss.pounce_jump_velocity / boss.gravity
	var target_x: float = boss.target.global_position.x if boss.target else boss.global_position.x
	if _vault != 0:
		target_x = boss.global_position.x + _vault * 300.
	var max_speed: float = boss.pounce_max_horizontal_speed * boss.get_speed_multiplier()
	boss.velocity = Vector2(
		clampf((target_x - boss.global_position.x) / flight_time, -max_speed, max_speed),
		-boss.pounce_jump_velocity
	)


func _land() -> void:
	_phase = Phase.RECOVER
	_timer = boss.pounce_recover_time
	boss.set_pounce_damage(false)
	boss.velocity.x = 0.0
	boss.land_impact()
	if boss.is_enraged() and _vault == 0:
		boss.spawn_shockwaves()
	boss.play_pose(BossTiger.POSE_RECOVER, BossTiger.POSE_IDLE, boss.pounce_recover_time)
