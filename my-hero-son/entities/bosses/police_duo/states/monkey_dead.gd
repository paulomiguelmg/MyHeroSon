extends BossNinjaMonkeyState

## Derrotado: solta da viga, cai, pisca branco soltando explosões, explode e
## some (a sequência fica na base Boss). Depois avisa a vitória.


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.flying = false
	boss.drop_from_perch()
	boss.velocity = Vector2.ZERO
	boss.contact_hitbox.active = false
	boss.stop_katana()
	boss.set_body_attack(0)
	boss.set_telegraph(false)
	boss.set_eye_lit(false)
	boss.begin_defeat()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	if boss.update_defeat(delta):
		boss.finish_defeat()
