extends BossGiraffeState

## Desce do poleiro: agacha (antecipação), salta de volta para o chão, para o
## lado de dentro da arena, assenta o pouso e volta a lutar no chão.

enum Phase { CROUCH, LEAP, LAND }

var _phase: Phase = Phase.CROUCH
var _inward: int = 1
var _leap_speed: float = 0.0
var _left_floor: bool = false
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_inward = 1 if boss.global_position.x < boss.get_perch_center_x() else -1
	boss.set_facing(_inward)
	boss.set_pose(BossGiraffe.POSE_CROUCH)
	_phase = Phase.CROUCH
	_left_floor = false
	_timer = boss.leap_anticipation_time


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_timer -= delta
	match _phase:
		Phase.CROUCH:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				var landing := Vector2(boss.global_position.x + _inward * boss.leap_distance, boss.floor_y)
				_leap_speed = boss.start_leap_to(landing)
				boss.set_pose(BossGiraffe.POSE_LEAP)
				_phase = Phase.LEAP
				_timer = boss.leap_max_time
		Phase.LEAP:
			boss.velocity.x = _leap_speed
			if not boss.is_on_floor():
				_left_floor = true
			elif _left_floor or _timer <= 0.0:
				boss.velocity.x = 0.0
				boss.ground_impact()
				_phase = Phase.LAND
				_timer = boss.land_recover_time
		Phase.LAND:
			boss.velocity.x = 0.0
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_IDLE)
