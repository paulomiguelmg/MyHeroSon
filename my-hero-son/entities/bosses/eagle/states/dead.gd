extends BossEagleState

## Derrotada: leva um tranco para cima, as asas param (o desenho congela) e
## ela cai com peso até as garras baterem no chão (tremor, poeira e a pose
## de garras cravadas). Enquanto isso pisca branco soltando explosões,
## explode e some (a sequência fica na base Boss). Depois avisa a vitória.
## O vento e as penas somem junto.

## Tranco para cima (px/s) e para trás ao ser derrotada.
const KNOCK_UP: float = 160.0
const KNOCK_BACK: float = 50.0

var _falling: bool = true


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.contact_hitbox.active = false
	boss.talon_hitbox.active = false
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	boss.stop_wind()
	_falling = boss.global_position.y < boss.floor_y - BossEagle.STUCK_GROUND - 1.0
	boss.velocity = Vector2(-boss.facing * KNOCK_BACK, -KNOCK_UP) if _falling else Vector2.ZERO
	if _falling:
		boss.play_pose(BossEagle.POSE_STRIKE)
	boss.freeze_pose(true)
	boss.begin_defeat()


func physics_update(delta: float) -> void:
	if _falling:
		boss.apply_gravity(delta)
		var ground: float = boss.floor_y - BossEagle.STUCK_GROUND
		if boss.velocity.y > 0.0 and boss.global_position.y + boss.velocity.y * delta >= ground:
			_falling = false
			boss.global_position.y = ground
			boss.velocity = Vector2.ZERO
			boss.heavy_impact()
			boss.spawn_dust(boss.global_position.x)
			boss.play_pose(BossEagle.POSE_STUCK)
			boss.freeze_pose(true)
	else:
		boss.velocity = Vector2.ZERO
	if boss.update_defeat(delta):
		boss.finish_defeat()
