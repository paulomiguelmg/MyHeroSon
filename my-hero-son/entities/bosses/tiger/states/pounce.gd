extends BossTigerState

## Salto:
## 1. Antecipação: inclina e cai sobre as 4 patas (aviso).
## 2. Ação: pula em arco mirando onde o herói está, esticado para a frente.
## 3. Pouso: bate as garras no chão (poeira e tremor) e levanta devagar
##    (`pounce_recover_time`, janela para o herói bater).
## Furioso, a queda solta duas ondas de choque pelo chão.
## De perto, recua de costas até a outra extremidade e arma o canhão.

enum Phase { TELEGRAPH, AIR, RECOVER }

const RETREAT_TIME := .46
const RETREAT_RISE := 146.0
var retreat := false
var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _airborne: bool = false
var _air_timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.set_on_all_fours(true)
	retreat = boss.distance_to_target() < 165.
	if retreat:
		var left := boss.wall_limit(-1) + 42.
		var right := boss.wall_limit(1) - 42.
		var center := (left + right) * .5
		_to = Vector2(right if boss.target.global_position.x < center else left, boss.global_position.y)
		boss.set_facing(-1 if _to.x > boss.global_position.x else 1)
	else:
		boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = .16 if retreat else boss.pounce_telegraph_time
	_airborne = false
	_air_timer = boss.pounce_max_time
	boss.play_pose(BossTiger.POSE_DROP, BossTiger.POSE_CROUCH, _timer)
	boss.set_telegraph(not retreat)


func physics_update(delta: float) -> void:
	match _phase:
		Phase.TELEGRAPH:
			boss.velocity.x = 0.0
			boss.apply_gravity(delta)
			_timer -= delta
			if _timer <= 0.0:
				_jump(delta)
		Phase.AIR:
			if retreat:
				_retreat_step(delta)
				return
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
				if retreat and boss.distance_to_target() > 165.:
					boss.last_attack = BURST
					change_state(BURST)
				else:
					change_state(IDLE)


func retreat_progress() -> float:
	return clampf(_air_timer / RETREAT_TIME, 0., 1.)


func _retreat_step(delta: float) -> void:
	if _air_timer >= RETREAT_TIME:
		_land()
		return
	_air_timer += delta
	var u := retreat_progress()
	var point := _from.lerp(_to, u) - Vector2.DOWN * (4.0 * RETREAT_RISE * u * (1.0 - u))
	boss.velocity = (point - boss.global_position) / delta


func exit() -> void:
	boss.set_on_all_fours(false)
	boss.set_telegraph(false)
	boss.set_pounce_damage(false)


func _jump(delta: float) -> void:
	_phase = Phase.AIR
	boss.set_telegraph(false)
	boss.set_pose(BossTiger.POSE_LEAP)
	boss.set_pounce_damage(not retreat)
	boss.spawn_dust(boss.global_position)
	if retreat:
		_from = boss.global_position
		_air_timer = 0.0
		_retreat_step(delta)
		return
	# Tempo no ar de um salto que sobe e desce até a mesma altura.
	var flight_time: float = 2.0 * boss.pounce_jump_velocity / boss.gravity
	var target_x: float = boss.target.global_position.x if boss.target else boss.global_position.x
	var max_speed: float = boss.pounce_max_horizontal_speed * boss.get_speed_multiplier()
	boss.velocity = Vector2(
		clampf((target_x - boss.global_position.x) / flight_time, -max_speed, max_speed),
		-boss.pounce_jump_velocity
	)


func _land() -> void:
	_phase = Phase.RECOVER
	_timer = .16 if retreat else boss.pounce_recover_time
	boss.set_pounce_damage(false)
	boss.velocity = Vector2.ZERO
	boss.land_impact()
	if boss.is_enraged() and not retreat:
		boss.spawn_shockwaves()
	boss.play_pose(BossTiger.POSE_RECOVER, BossTiger.POSE_IDLE, _timer)
