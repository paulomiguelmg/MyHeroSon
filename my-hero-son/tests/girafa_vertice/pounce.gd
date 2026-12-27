extends BossGiraffeState

## Na fúria, escolhe o pouso ao sair do chão. Esquivar depois funciona.
## As patas dianteiras, e não o corpo inteiro, são a origem do golpe.
const DUST := preload("res://entities/effects/rhino_slam_impact.tscn")
const ARC := 96.0
const WINDUP := 0.42
const HOOF := 24.0
enum Phase { WINDUP, AIR, IMPACT, RECOVERY }
var _phase: Phase
var _time: float
var _speed: float


func enter(_previous: StringName, _data: Dictionary) -> void:
	_phase = Phase.WINDUP
	_time = WINDUP
	boss.face_target()
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_CROUCH)
	boss.spawn_dust()
	Audio.play(&"boss_roar", boss.global_position)


func physics_update(delta: float) -> void:
	_time -= delta
	boss.apply_gravity(delta)
	match _phase:
		Phase.WINDUP:
			if _time > 0.0:
				return
			boss.face_target()
			# Fique entre os poleiros para não cruzar o piso sólido deles.
			var target_x := boss.get_target_point().x - HOOF * boss.facing
			var start := boss.global_position
			var goal := Vector2(clampf(target_x, 166, 602), start.y)
			_speed = boss.start_leap_to(goal, ARC)
			boss.set_pose(BossGiraffe.POSE_LEAP)
			_time = boss.leap_max_time
			_phase = Phase.AIR
		Phase.AIR:
			boss.velocity.x = _speed
			if not boss.is_on_floor() and _time > 0:
				return
			boss.velocity.x = 0.0
			if not boss.is_on_floor():
				change_state(IDLE)
				return
			boss.ground_impact()
			boss.set_stomp_active(true)
			boss.spawn_shockwaves()
			var impact := DUST.instantiate() as OneShotEffect
			impact.position = boss.to_world_point(Vector2(HOOF, 0))
			impact.scale = Vector2(1.6, 1.4)
			boss.get_parent().add_child(impact)
			Audio.play(&"block_break", impact.position)
			_time = boss.stomp_active_time
			_phase = Phase.IMPACT
		Phase.IMPACT:
			if _time <= 0:
				boss.set_stomp_active(false)
				_time = 0.46
				_phase = Phase.RECOVERY
		Phase.RECOVERY:
			if _time <= 0:
				change_state(IDLE)


func exit() -> void:
	boss.set_stomp_active(false)
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_IDLE)
