extends BossBatState

## Rasante em "V", com antecipação, mergulho e recuperação:
##   1. aviso: freia no ar, fica vermelho, olhos brilham, e uma linha de mira
##      acompanha o herói; no fim do aviso a linha trava (fica clara). Nos
##      últimos `dive_tuck_time` ela recolhe as asas (pose `tuck`) e recua
##      de leve, para trás e para cima (antecipação);
##   2. mergulha na mira travada, começando mais devagar e acelerando,
##      deixando rastro (pose `dive`);
##   3. no fundo faz a curva (sem inverter seco), abre as asas (`arrive`) e
##      vai freando até a altura de voo. Se for a vez de pousar, desce até
##      perto do chão e assenta (estado Landed).
## Quem sai da linha depois da trava escapa.
## Data opcional: {"land": true/false} força pousar ou não (testes).

enum Phase { TELEGRAPH, DOWN, UP }

## Folga (px) entre o corpo e o chão para considerar que chegou embaixo.
const FLOOR_MARGIN: float = 4.0

var _phase: Phase = Phase.TELEGRAPH
var _timer: float = 0.0
var _direction: Vector2 = Vector2.ZERO
var _bottom_y: float = 0.0
var _land: bool = false
var _aim_point: Vector2 = Vector2.ZERO
var _locked: bool = false
var _tucked: bool = false
var _speed: float = 0.0
var _opened: bool = false


func enter(_previous_state: StringName, data: Dictionary) -> void:
	_phase = Phase.TELEGRAPH
	_timer = boss.dive_telegraph_time
	boss.set_telegraph(true)
	boss.spawn_glint(boss.eyes_point, BossBat.GLINT_COLOR)
	_locked = false
	_tucked = false
	_opened = false
	if data.has("land"):
		_land = data["land"]
	else:
		boss.dives_until_landing -= 1
		_land = boss.dives_until_landing <= 0
	if _land:
		boss.dives_until_landing = boss.dives_per_landing


func physics_update(delta: float) -> void:
	match _phase:
		Phase.TELEGRAPH:
			_timer -= delta
			if not _locked:
				boss.face_target()
				_aim_point = _get_aim_point()
				_locked = _timer <= boss.dive_lock_time
			boss.show_dive_sight(_aim_point, _locked)
			if not _tucked and _timer <= boss.dive_tuck_time:
				_tucked = true
				boss.play_pose(BossBat.POSE_TUCK, boss.dive_tuck_time)
			if _tucked:
				# Antecipação: recua de leve, contra a direção do mergulho.
				var back: Vector2 = (boss.global_position - _aim_point).normalized()
				boss.velocity = back * boss.dive_windup_speed
			else:
				boss.brake(delta)
				boss.update_flight_pose()
			if _timer <= 0.0:
				_start_dive()
		Phase.DOWN:
			var full: float = boss.dive_speed * boss.get_speed_multiplier()
			_speed = move_toward(_speed, full, boss.dive_accel * delta)
			boss.velocity = _direction * _speed
			boss.update_afterimages(delta)
			_timer -= delta
			# Sem pousar, começa a curva um pouco antes do fundo (o tanto que
			# ela ainda desce enquanto vira), para não passar do ponto.
			var overshoot: float = 0.0
			if not _land:
				overshoot = boss.velocity.y * boss.velocity.y / (4.0 * boss.dive_pullup_accel)
			if boss.global_position.y >= _bottom_y - overshoot or boss.is_on_floor() \
					or boss.is_on_wall() or _timer <= 0.0:
				if _land:
					change_state(LANDED)
				else:
					_phase = Phase.UP
					_direction.y = -_direction.y
					_timer = boss.dive_max_time
		Phase.UP:
			var full_up: float = boss.dive_speed * boss.get_speed_multiplier()
			# Freia ao chegar perto da altura de voo.
			var left: float = boss.global_position.y - boss.hover_y
			var ratio: float = clampf(left / boss.dive_exit_brake_distance, boss.dive_exit_min_ratio, 1.0)
			var desired: Vector2 = _direction * full_up * ratio
			# Chegando na borda da arena, sobe reto em vez de bater na parede.
			var x: float = boss.global_position.x
			if (desired.x < 0.0 and x <= boss.arena_min_x) or (desired.x > 0.0 and x >= boss.arena_max_x):
				desired = Vector2(0.0, -desired.length())
			# Faz a curva: a velocidade vira aos poucos, sem inverter seco.
			boss.velocity = boss.velocity.move_toward(desired, boss.dive_pullup_accel * delta)
			if not _opened and boss.velocity.y < 0.0:
				_opened = true
				boss.play_pose(BossBat.POSE_ARRIVE, boss.dive_open_time)
			if _opened:
				boss.update_flight_pose()
			_timer -= delta
			if boss.global_position.y <= boss.hover_y or boss.is_on_wall() or _timer <= 0.0:
				change_state(HOVER)


func exit() -> void:
	boss.set_body_attack(0)
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	boss.play_pose(BossBat.POSE_HOVER)


## Para onde o rasante vai (e a linha de mira aponta): o peito do herói.
## Indo pousar, o ponto em que o tronco fica `land_dive_height` acima do chão
## (a pose em pé do pouso).
func _get_aim_point() -> Vector2:
	var aim: Vector2 = boss.get_target_point()
	if _land:
		aim.y = boss.floor_y - boss.land_dive_height
	return Vector2(aim.x, minf(aim.y, boss.floor_y - _get_half_height() - FLOOR_MARGIN))


## Até onde o tronco desce de verdade: segue a linha da mira, mas para
## `dive_floor_clearance` acima do chão (a pose não entra no chão).
func _get_bottom_y(aim: Vector2) -> float:
	if _land:
		return aim.y
	return minf(aim.y, boss.floor_y - boss.dive_floor_clearance)


## Mergulha na mira travada.
func _start_dive() -> void:
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	var aim: Vector2 = _aim_point
	_bottom_y = _get_bottom_y(aim)
	_direction = (aim - boss.global_position).normalized()
	if _direction.y < 0.2:
		# herói mais alto que o Morcego: mergulho raso, só para a frente
		_direction = Vector2(signf(_direction.x) if _direction.x != 0.0 else float(boss.facing), 0.4).normalized()
		if _land:
			_bottom_y = boss.floor_y - boss.land_dive_height
	boss.set_facing(int(signf(_direction.x)))
	_phase = Phase.DOWN
	_timer = boss.dive_max_time
	boss.set_body_attack(boss.dive_damage)
	_speed = boss.dive_speed * boss.get_speed_multiplier() * boss.dive_start_ratio
	boss.play_pose(BossBat.POSE_DIVE)


func _get_half_height() -> float:
	var shape: RectangleShape2D = (boss.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	return shape.size.y / 2.0
