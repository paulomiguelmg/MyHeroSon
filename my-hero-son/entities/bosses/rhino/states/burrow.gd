extends BossRhinoState

## Cavar (braços de broca):
## 1. Aviso: crava as brocas no chão, girando, com faíscas (fica avermelhado).
## 2. Afunda no chão (animação `dig`) e some: não leva nem dá dano.
## 3. Anda por baixo da terra até o herói, deixando um rastro de poeira.
## 4. Para embaixo do herói: o chão treme e solta pedras (aviso). Saia de cima!
## 5. Sai rasgando o chão para cima (dano maior de contato) e pousa.
## 6. Levanta devagar (janela para o herói bater).

enum Phase { TELEGRAPH, SINK, TUNNEL, WARN, AIR, RECOVER }

## Uma leva de faíscas das brocas a cada tantos segundos no aviso.
const SPARK_INTERVAL: float = 0.12
## No rastro, uma nuvem de poeira grande a cada tantas levas de pedrinhas.
const TRAIL_BIG_EVERY: int = 3

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _fx_timer: float = 0.0
var _airborne: bool = false
var _fx_count: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	_phase = Phase.TELEGRAPH
	_timer = boss.burrow_telegraph_time
	_fx_timer = 0.0
	_airborne = false
	boss.velocity.x = 0.0
	boss.set_telegraph(true)
	boss.play_pose(BossRhino.POSE_CROUCH, BossRhino.POSE_DRILL, boss.burrow_telegraph_time * 0.3)


func physics_update(delta: float) -> void:
	_timer -= delta
	_fx_timer -= delta
	match _phase:
		Phase.TELEGRAPH:
			_stand(delta)
			if _fx_timer <= 0.0 and boss.get_pose() == BossRhino.POSE_DRILL:
				_fx_timer = SPARK_INTERVAL
				boss.drill_sparks()
				boss.shake(1.0, SPARK_INTERVAL)
			if _timer <= 0.0:
				_phase = Phase.SINK
				_timer = boss.burrow_sink_time
				boss.set_telegraph(false)
				boss.play_pose(BossRhino.POSE_DIG, &"", boss.burrow_sink_time)
				boss.request_screen_shake(2.0, boss.burrow_sink_time)
		Phase.SINK:
			_stand(delta)
			if _fx_timer <= 0.0:
				_fx_timer = SPARK_INTERVAL
				boss.drill_sparks()
			if _timer <= 0.0:
				_phase = Phase.TUNNEL
				_timer = boss.burrow_max_time
				boss.set_underground(true)
		Phase.TUNNEL:
			boss.apply_gravity(delta)
			var dx: float = (boss.target.global_position.x - boss.global_position.x) if boss.target else 0.0
			if absf(dx) <= boss.burrow_arrive_distance or _timer <= 0.0:
				_start_warning()
				return
			boss.set_facing(int(signf(dx)))
			boss.velocity.x = signf(dx) * boss.burrow_speed * boss.get_speed_multiplier()
			if _fx_timer <= 0.0:
				_fx_timer = boss.burrow_trail_interval
				_fx_count += 1
				boss.burrow_trail(_fx_count % TRAIL_BIG_EVERY == 0)
				boss.request_screen_shake(1.0, boss.burrow_trail_interval)
		Phase.WARN:
			_stand(delta)
			if _fx_timer <= 0.0:
				_fx_timer = SPARK_INTERVAL
				_fx_count += 1
				boss.burrow_warning(_fx_count == 1)
			if _timer <= 0.0:
				_emerge()
		Phase.AIR:
			boss.velocity.x = 0.0
			if not boss.is_on_floor():
				_airborne = true
			elif _airborne:
				_land()
				return
			boss.apply_gravity(delta)
		Phase.RECOVER:
			_stand(delta)
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_telegraph(false)
	boss.set_underground(false)
	boss.set_emerge_damage(false)


func _stand(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)


func _start_warning() -> void:
	_phase = Phase.WARN
	_timer = boss.enraged_burrow_warn_time if boss.is_enraged() else boss.burrow_warn_time
	_fx_timer = 0.0
	_fx_count = 0
	boss.velocity.x = 0.0
	boss.face_target()
	boss.request_screen_shake(2.5, _timer)


func _emerge() -> void:
	_phase = Phase.AIR
	_airborne = false
	boss.set_underground(false)
	boss.set_emerge_damage(true)
	boss.play_pose(BossRhino.POSE_EMERGE, BossRhino.POSE_LEAP)
	boss.velocity = Vector2(0.0, -boss.emerge_jump_velocity)
	boss.emerge_impact()


func _land() -> void:
	_phase = Phase.RECOVER
	_timer = boss.burrow_recover_time
	boss.velocity.x = 0.0
	boss.set_emerge_damage(false)
	boss.land_impact()
	boss.play_pose(BossRhino.POSE_CROUCH, BossRhino.POSE_RISE, boss.burrow_recover_time * 0.4)
