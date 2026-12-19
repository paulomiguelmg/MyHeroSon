extends BossMotherState

## Derrotada: as cuspidoras dela estouram, o bulbo abre e ela pisca branco
## soltando explosões, explode e some (a sequência fica na base Boss).


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.contact_hitbox.active = false
	boss.set_exposed(false)
	boss.shell.shielded = true
	boss.set_pose(BossJungleMother.Pose.OPEN)
	boss.clear_spitters()
	boss.begin_defeat()


func physics_update(delta: float) -> void:
	if boss.update_defeat(delta):
		boss.finish_defeat()
