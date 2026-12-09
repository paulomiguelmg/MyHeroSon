extends BossBatState

## Derrotada: leva um tranco para cima, as asas param (o desenho congela na
## pose em pé) e ela cai com peso. Ao bater no chão: tremor, poeira e o corpo
## desaba agachado (pose `land`). Enquanto isso pisca branco soltando
## explosões, explode e some (a sequência fica na base Boss). Depois avisa a
## vitória. Os morceguinhos estouram junto.

## Tranco para cima (px/s) e para trás ao ser derrotada.
const KNOCK_UP: float = 170.0
const KNOCK_BACK: float = 50.0
## Tempo (s) desabando agachada ao bater no chão.
const COLLAPSE_TIME: float = 0.3

var _falling: bool = true


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.contact_hitbox.active = false
	boss.set_telegraph(false)
	boss.hide_dive_sight()
	boss.clear_minions()
	boss.sink = 0.0
	_falling = true
	# A queda usa a pose em pé do pouso (origem agachada, 15 px acima dos pés):
	# o corpo desce junto para o desenho não pular de lugar.
	var crouch_offset: float = BossBat.STAND_TORSO_RISE
	var lowest: float = boss.floor_y - _get_half_height()
	boss.global_position.y = minf(boss.global_position.y + crouch_offset, lowest)
	boss.play_pose(BossBat.POSE_LAND)
	boss.freeze_pose(true)
	boss.velocity = Vector2(-boss.facing * KNOCK_BACK, -KNOCK_UP)
	boss.begin_defeat()


func physics_update(delta: float) -> void:
	if _falling:
		boss.apply_gravity(delta)
		if boss.is_on_floor() and boss.velocity.y >= 0.0:
			_falling = false
			boss.velocity = Vector2.ZERO
			boss.heavy_impact()
			boss.spawn_dust(boss.global_position.x)
			boss.play_pose(BossBat.POSE_LAND, COLLAPSE_TIME)
	else:
		boss.velocity.x = 0.0
		boss.apply_gravity(delta)
	if boss.update_defeat(delta):
		boss.finish_defeat()


func _get_half_height() -> float:
	var shape: RectangleShape2D = (boss.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	return shape.size.y / 2.0
