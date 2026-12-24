extends JungleSpitter

# Uma ficha por abertura. O ritmo e a vida são os da invocação original.
func solve_launch(from: Vector2, to: Vector2) -> Vector2:
	return from.direction_to(to - Vector2.DOWN * TARGET_CHEST_HEIGHT) * seed_max_speed
