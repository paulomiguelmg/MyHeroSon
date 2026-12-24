extends HurtboxComponent

func receive_hit(hitbox: HitboxComponent) -> bool:
	shielded = get_parent().blocks(hitbox.global_position)
	return super.receive_hit(hitbox)
