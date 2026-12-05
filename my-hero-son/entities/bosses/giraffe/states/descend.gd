extends BossGiraffeState

## Desce do poleiro: salta de volta para o chão, para o lado de dentro
## da arena, e volta a lutar no chão.

var _leap_speed: float = 0.0
var _left_floor: bool = false


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	var inward: int = 1 if boss.global_position.x < boss.get_perch_center_x() else -1
	var landing := Vector2(boss.global_position.x + inward * boss.leap_distance, boss.floor_y)
	boss.set_facing(inward)
	boss.set_pose(BossGiraffe.POSE_TROT)
	_leap_speed = boss.start_leap_to(landing)
	_left_floor = false


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	boss.velocity.x = _leap_speed
	if not boss.is_on_floor():
		_left_floor = true
	elif _left_floor:
		change_state(IDLE)


func exit() -> void:
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_IDLE)

