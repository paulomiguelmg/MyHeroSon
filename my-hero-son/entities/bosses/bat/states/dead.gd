extends BossBatState

## Derrotado: as asas param, ela cai (pose agachada) piscando branco e soltando explosões,
## explode e some (a sequência fica na base Boss). Depois avisa a vitória.
## Os morceguinhos estouram junto.


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity = Vector2.ZERO
	boss.contact_hitbox.active = false
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	boss.clear_minions()
	boss.play_pose(BossBat.POSE_LANDED)
	boss.begin_defeat()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	if boss.update_defeat(delta):
		boss.finish_defeat()
