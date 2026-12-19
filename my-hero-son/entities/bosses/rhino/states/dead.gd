extends BossRhinoState

## Derrotado: para tudo, desaba, pisca branco soltando explosões, explode e
## some (a sequência fica na base Boss). Depois avisa a vitória.


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.velocity = Vector2.ZERO
	boss.contact_hitbox.active = false
	boss.set_charging(false)
	boss.set_telegraph(false)
	boss.set_sprite_offset(Vector2.ZERO)
	boss.play_pose(BossRhino.POSE_COLLAPSE)
	boss.begin_defeat()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	if boss.update_defeat(delta):
		boss.finish_defeat()
