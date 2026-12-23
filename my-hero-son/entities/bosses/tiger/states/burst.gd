extends BossTigerState
## Três pulsos na mesma linha. A mira não acompanha Miguel durante o disparo.
const PULSE := preload("res://entities/bosses/tiger/pulse.tscn")
const GAP := .135
var shots := 0
var _time := 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	boss.set_on_all_fours(false)
	boss.play_pose(BossTiger.POSE_IDLE)
	boss.velocity.x = 0.
	boss.aiming = true
	boss.set_telegraph(true)
	shots = 0
	_time = .57


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	_time -= delta
	if shots == 0 and _time + delta > .32 and _time <= .32:
		boss.spawn_glint(BossTiger.MUZZLE, BossTiger.GLINT_COLOR)
	if shots >= 3 and _time < .3:
		boss.aiming = false
	if _time > 0.:
		return
	if shots >= 3:
		change_state(IDLE)
		return
	boss.set_telegraph(false)
	var pulse := PULSE.instantiate() as Projectile
	pulse.direction = boss.facing
	pulse.global_position = boss.to_world_point(BossTiger.MUZZLE)
	boss.add_projectile(pulse)
	boss.armor.flare = 1.
	boss.spawn_sparks(pulse.global_position, Vector2(boss.facing, 0.), BossTiger.SPARK_COLOR, 4)
	Audio.play(&"enemy_shoot", pulse.global_position)
	shots += 1
	_time = GAP if shots < 3 else .46


func exit() -> void:
	boss.aiming = false
	boss.set_telegraph(false)
