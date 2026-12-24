extends BossTigerState

## Primeiro ganha a parede próxima. Cruza em diagonal, escorrega na outra
## parede e cruza de volta por cima. O bote final trava a mira antes de sair.
## Percurso original entre apoios em pixels. O vão maior conserva a velocidade horizontal.
const BASE_SPAN := 552.0

enum Step { COIL, APPROACH, GRIP, CROSS, SLIDE, AIM, DIVE, REST }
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


func elapsed() -> float:
	return _time if step in [Step.APPROACH, Step.CROSS, Step.SLIDE, Step.DIVE] else _duration - _time


func progress() -> float:
	return clampf(elapsed() / _duration, 0., 1.)


func distance_left() -> float:
	return _goal.x - boss.global_position.x


func remaining() -> float:
	return _duration - elapsed()


func enter(_previous_state: StringName, _data: Dictionary) -> void:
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
			_flight(Step.APPROACH, Vector2(_left if _wall < 0 else _right, _floor - 98), .34, 34.)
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
			_flight(Step.DIVE, boss.mark, .36, 12.)
		Step.REST:
			change_state(IDLE)


func _arrive() -> void:
	match step:
		Step.APPROACH, Step.SLIDE:
			step = Step.GRIP
			_grip(.14)
		Step.CROSS:
			crossings += 1
			_grip(.48)
			if crossings == 1:
				_flight(Step.SLIDE, Vector2(boss.global_position.x, _floor - 98), .26, 0.)
				boss.braced = true
			else:
				step = Step.AIM
				boss.mark = Vector2(
					clampf(boss.target.global_position.x, _left + 12, _right - 12), _floor
				)
				boss.marked = true
				boss.set_telegraph(true)
				boss.spawn_glint(Vector2(24, -50), BossTiger.GLINT_COLOR)
		Step.DIVE:
			step = Step.REST
			boss.velocity = Vector2.ZERO
			boss.set_body_attack(0)
			boss.land_impact()
			_time = .52
			_duration = _time
			boss.play_pose(BossTiger.POSE_RECOVER, BossTiger.POSE_IDLE, _time)


func exit() -> void:
	boss.marked = false
	boss.braced = false
	boss.set_body_attack(0)
	boss.set_telegraph(false)
	boss.set_on_all_fours(false)
	boss.velocity = Vector2.ZERO
