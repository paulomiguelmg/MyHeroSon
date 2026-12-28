extends BossTigerState

func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.face_target()
	boss.set_on_all_fours(false)
	boss.play_pose(BossTiger.POSE_IDLE)
	boss.velocity.x = 0.
	boss.cannon.prepare(boss)


func physics_update(delta: float) -> void:
	boss.apply_gravity(delta)
	if boss.cannon.advance(boss, delta):
		change_state(IDLE)


func exit() -> void:
	boss.cannon.cancel(boss)
