extends BossSamuraiPigState

## Derrotado: para tudo, pisca branco soltando explosões, explode e some (a
## sequência fica na base Boss). Depois avisa a vitória.


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity = Vector2.ZERO
	boss.contact_hitbox.active = false
	boss.set_slash_active(false)
	boss.set_cut_active(-1)
	boss.set_spin_blade(false)
	boss.set_body_attack(0)
	boss.set_guard_stance(false)
	boss.set_telegraph(false)
	boss.play_pose(BossSamuraiPig.POSE_DEAD)
	boss.begin_defeat()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	if boss.update_defeat(delta):
		boss.finish_defeat()
