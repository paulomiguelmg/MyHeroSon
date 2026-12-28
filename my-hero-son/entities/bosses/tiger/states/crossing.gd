extends BossTigerState

## Primeiro ganha a parede próxima. Cruza em diagonal, escorrega na outra
## parede e cruza de volta por cima. O bote final trava a mira antes de sair.
## Percurso original entre apoios em pixels. O vão maior conserva a velocidade horizontal.
const BASE_SPAN := 552.0

enum Step { COIL, APPROACH, GRIP, CROSS, SLIDE, AIM, DIVE, REST, ROAR }
var step := Step.COIL
var crossings := 0
var _time := 0.0
var _start := Vector2.ZERO
var _goal := Vector2.ZERO
var _duration := 1.
var _arc := 0.0
var _floor := 0.0
var _left := 0.0
var _right := 0.0
var _wall := 1
var _ambush := false
var _connected := false
enum Pattern { DIRECT, SHORT, LONG }
var pattern := Pattern.DIRECT


func elapsed() -> float:
	return _time if step in [Step.APPROACH, Step.CROSS, Step.SLIDE, Step.DIVE] else _duration - _time


func progress() -> float:
	return clampf(elapsed() / _duration, 0., 1.)


func distance_left() -> float:
	return _goal.x - boss.global_position.x


func remaining() -> float:
	return _duration - elapsed()


func enter(_previous_state: StringName, data: Dictionary) -> void:
	_ambush = data.get("ambush", false)
	pattern = data.get("pattern", 0)
	_connected = false
	if _ambush:
		boss.contact_hitbox.hit_landed.connect(_on_hit)
	boss.set_on_all_fours(true)
	_floor = boss.global_position.y
	_left = boss.wall_limit(-1)
	_right = boss.wall_limit(1)
	if _right - _left < 280.:
		step = Step.REST
		_time = 0.
		return
	_wall = -1 if boss.global_position.x < (_left + _right) * .5 else 1
	crossings = 0
	step = Step.COIL
	_time = .27
	_duration = _time
	boss.velocity = Vector2.ZERO
	boss.set_facing(_wall)
	boss.play_pose(BossTiger.POSE_DROP, BossTiger.POSE_CROUCH, _time)


func _flight(next: Step, point: Vector2, seconds: float, rise: float) -> void:
	step = next
	_start = boss.global_position
	_goal = point
	_time = 0.
	_duration = seconds
	_arc = rise
	boss.braced = false
	boss.set_pose(BossTiger.POSE_LEAP)
	boss.set_facing(int(signf(point.x - _start.x)))
	boss.set_telegraph(false)
	if next == Step.CROSS or next == Step.DIVE:
		boss.set_pounce_damage(true)


func _grip(duration: float) -> void:
	boss.set_body_attack(0)
	boss.velocity = Vector2.ZERO
	boss.set_facing(-_wall)
	boss.braced = true
	_time = duration
	_duration = duration
	boss.spawn_sparks(
		boss.to_world_point(Vector2(-28, -78)), Vector2(-_wall, -.4), BossTiger.SPARK_COLOR, 7
	)


func physics_update(delta: float) -> void:
	if step == Step.ROAR:
		_time = maxf(0., _time - delta)
		boss.roar.advance(elapsed())
		if _time <= 0.0:
			boss.roar.stop()
			_aim()
		return
	if step in [Step.APPROACH, Step.CROSS, Step.SLIDE, Step.DIVE]:
		# move_and_slide aplica o último passo antes da troca de apoio.
		if _time >= _duration:
			_arrive()
			return
		_time = minf(_time + delta, _duration)
		var u := _time / _duration
		if step == Step.SLIDE:
			u = u * u
		var point := _start.lerp(_goal, u) - Vector2(0, 4. * _arc * u * (1. - u))
		if step == Step.DIVE and _ambush:
			point = BossTiger.ambush_point(_start, _goal, u)
		boss.velocity = (point - boss.global_position) / delta
		return
	_time -= delta
	if step == Step.REST or step == Step.COIL:
		boss.apply_gravity(delta)
	if _time > 0.:
		return
	match step:
		Step.COIL:
			boss.spawn_dust(boss.global_position)
			var height := 164.0 if _ambush else 98.0
			_flight(Step.APPROACH, Vector2(_left if _wall < 0 else _right, _floor - height), .34, 34.)
		Step.GRIP:
			_wall *= -1
			boss.spawn_glint(Vector2(0, -46), BossTiger.GLINT_COLOR, false)
			_flight(
				Step.CROSS,
				Vector2(_left if _wall < 0 else _right, _floor - 207),
				(.49 if boss.is_enraged() else .57) * (_right - _left) / BASE_SPAN,
				19.
			)
		Step.AIM:
			boss.marked = false
			var duration := .36
			if _ambush:
				duration = maxf(duration, absf(boss.mark.x - boss.global_position.x) / 1050.0)
			_flight(Step.DIVE, boss.mark, duration, 12.)
		Step.REST:
			change_state(IDLE)


func _arrive() -> void:
	match step:
		Step.APPROACH, Step.SLIDE:
			if _ambush:
				_prepare_dive()
			else:
				step = Step.GRIP
				_grip(.14)
		Step.CROSS:
			crossings += 1
			if crossings == 1 and pattern != Pattern.SHORT:
				_grip(.48)
				_flight(Step.SLIDE, Vector2(boss.global_position.x, _floor - 98), .26, 0.)
				boss.braced = true
			else:
				_prepare_dive()
		Step.DIVE:
			step = Step.REST
			boss.velocity = Vector2.ZERO
			boss.set_body_attack(0)
			boss.land_impact()
			_time = .20 if _connected else .52
			_duration = _time
			boss.play_pose(BossTiger.POSE_RECOVER, BossTiger.POSE_IDLE, _time)


func _prepare_dive() -> void:
	_grip(.48)
	if pattern != Pattern.DIRECT and not _ambush:
		_duration = boss.roar.prepare(boss, _floor, _right - _left, pattern == Pattern.SHORT)
		_time = _duration
		step = Step.ROAR
	else:
		_aim()


func _aim() -> void:
	_time = .48
	_duration = _time
	step = Step.AIM
	boss.mark = Vector2(clampf(boss.target.global_position.x, _left + 12, _right - 12), _floor)
	boss.marked = true
	boss.ambush_aim = _ambush
	boss.set_telegraph(true)
	boss.spawn_glint(Vector2(24, -50), BossTiger.GLINT_COLOR)


func _on_hit(_hurtbox: HurtboxComponent) -> void:
	if step == Step.DIVE:
		_connected = true


func exit() -> void:
	boss.roar.stop()
	boss.ambush_aim = false
	if _ambush:
		boss.contact_hitbox.hit_landed.disconnect(_on_hit)
	boss.marked = false
	boss.braced = false
	boss.set_body_attack(0)
	boss.set_telegraph(false)
	boss.set_on_all_fours(false)
	boss.velocity = Vector2.ZERO
