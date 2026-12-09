extends BossEagleState

## Mergulho de garras, em cinco tempos:
##   1. sobe: voa até bem acima do herói (`dive_height`);
##   2. aviso: ergue as asas (pose `wings_up`), fica avermelhada, as garras
##      brilham e uma linha com uma marca no chão segue o herói. Nos últimos
##      `dive_lock_time` a mira trava (fica clara): quem sai da marca escapa;
##   3. despenca em linha reta até a marca, acelerando, com as garras (dano
##      maior) e rastro dourado (pose `strike`);
##   4. crava as garras no chão (tremor, poeira, faíscas) e fica presa
##      (`stuck_time`): é a janela de dano; o corpo não machuca nessa hora.
##      No fim pisca vermelho e se debate (vai se soltar);
##   5. arranca as garras com uma batida de asas e sobe.
## Furiosa: emenda `enraged_dive_chain` mergulhos seguidos.
## Data opcional: {"chain": n} mergulhos que faltam (contando este).

enum Phase { RISE, TELEGRAPH, PLUNGE, STUCK, PULLOUT }

## Chegou perto o bastante do ponto de mira (px).
const RISE_REACH: float = 16.0

var _phase: Phase = Phase.RISE
var _timer: float = 0.0
var _chain: int = 1
var _aim: Vector2 = Vector2.ZERO
var _locked: bool = false
var _direction: Vector2 = Vector2.ZERO
var _speed: float = 0.0
var _warned: bool = false


func enter(_previous_state: StringName, data: Dictionary) -> void:
	if data.has("chain"):
		_chain = data["chain"]
	else:
		_chain = boss.enraged_dive_chain if boss.is_enraged() else 1
	_phase = Phase.RISE
	_timer = boss.dive_rise_max_time
	_locked = false
	_warned = false


func physics_update(delta: float) -> void:
	_timer -= delta
	match _phase:
		Phase.RISE:
			var goal := Vector2(boss.get_target_x(), boss.dive_height)
			boss.steer_toward(goal, boss.dive_rise_speed * boss.get_speed_multiplier(), delta)
			boss.face_target_lazy()
			boss.update_flight_pose()
			if boss.global_position.distance_to(goal) < RISE_REACH or _timer <= 0.0:
				_start_telegraph()
		Phase.TELEGRAPH:
			if not _locked:
				_aim = Vector2(boss.get_target_x(), boss.floor_y)
				_locked = _timer <= boss.dive_lock_time
				# Acompanha o herói de lado, devagar, para a linha ficar quase reta.
				var dx: float = _aim.x - boss.global_position.x
				boss.velocity = Vector2(clampf(dx / maxf(delta, 0.001), -boss.dive_track_speed, boss.dive_track_speed), 0.0)
			else:
				boss.brake(delta)
			boss.show_dive_sight(_aim, _locked)
			if _timer <= 0.0:
				_start_plunge()
		Phase.PLUNGE:
			var full: float = boss.dive_speed * boss.get_speed_multiplier()
			_speed = move_toward(_speed, full, boss.dive_accel * delta)
			boss.velocity = _direction * _speed
			boss.update_afterimages(delta)
			var stop_y: float = boss.floor_y - BossEagle.STUCK_GROUND
			if boss.global_position.y + boss.velocity.y * delta >= stop_y or _timer <= 0.0 or boss.is_on_wall():
				boss.global_position.y = maxf(boss.global_position.y, minf(stop_y, boss.global_position.y + boss.velocity.y * delta))
				_start_stuck()
		Phase.STUCK:
			boss.velocity = Vector2.ZERO
			if not _warned and _timer <= boss.stuck_warn_time:
				_warned = true
				boss.set_telegraph(true)
				boss.shake(1.5, boss.stuck_warn_time)
			if _timer <= 0.0:
				_start_pullout()
		Phase.PULLOUT:
			boss.velocity.y = move_toward(boss.velocity.y, 0.0, boss.pullout_speed * delta)
			if _timer <= 0.0:
				if _chain > 1:
					change_state(TALON_DIVE, {"chain": _chain - 1})
				else:
					change_state(HOVER)


func exit() -> void:
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	boss.talon_hitbox.active = false
	boss.contact_hitbox.active = true
	if boss.get_pose() != BossEagle.POSE_HOVER:
		boss.play_pose(BossEagle.POSE_HOVER)


func is_stuck() -> bool:
	return _phase == Phase.STUCK


func _start_telegraph() -> void:
	_phase = Phase.TELEGRAPH
	_timer = boss.enraged_dive_telegraph_time if boss.is_enraged() else boss.dive_telegraph_time
	_locked = false
	boss.face_target()
	boss.set_telegraph(true)
	boss.play_pose(BossEagle.POSE_WINGS_UP, _timer * 0.6)
	boss.spawn_glint(boss.talons_point, BossEagle.GLINT_COLOR)
	boss.spawn_glint(boss.eye_point, BossEagle.EYE_COLOR)


func _start_plunge() -> void:
	_phase = Phase.PLUNGE
	_timer = boss.dive_max_time
	var stop := Vector2(_aim.x, boss.floor_y - BossEagle.STUCK_GROUND)
	_direction = (stop - boss.global_position).normalized()
	if _direction.y < 0.3:
		_direction = Vector2(signf(_direction.x), 1.0).normalized()
	_speed = boss.dive_speed * boss.get_speed_multiplier() * boss.dive_start_ratio
	boss.hide_dive_sight()
	boss.set_telegraph(false)
	boss.play_pose(BossEagle.POSE_STRIKE)
	boss.talon_hitbox.reset_hits()
	boss.talon_hitbox.active = true


func _start_stuck() -> void:
	_phase = Phase.STUCK
	_timer = boss.enraged_stuck_time if boss.is_enraged() else boss.stuck_time
	_warned = false
	boss.velocity = Vector2.ZERO
	boss.talon_hitbox.active = false
	boss.contact_hitbox.active = false
	boss.play_pose(BossEagle.POSE_STUCK)
	boss.heavy_impact()
	boss.spawn_dust(boss.global_position.x, boss.dust_amount + 8)
	boss.spawn_sparks(Vector2(boss.global_position.x, boss.floor_y - 2.0), Vector2.UP, BossEagle.SPARK_COLOR, 14)


func _start_pullout() -> void:
	_phase = Phase.PULLOUT
	_timer = boss.pullout_time
	boss.set_telegraph(false)
	boss.contact_hitbox.active = true
	boss.play_pose(BossEagle.POSE_BEAT, boss.pullout_time)
	boss.velocity = Vector2(0.0, -boss.pullout_speed)
	boss.spawn_dust(boss.global_position.x)
