extends BossEagleState

## Chegada: ela despenca do alto na pose do mergulho (garras para baixo,
## rastro dourado), freia na altura de voo com uma batida de asas (faíscas,
## tremor) e o olho brilha. Depois de uma pausa curta a luta começa.
## Enquanto isso não leva dano nem machuca por contato.

enum Phase { DIVE, OPEN, PAUSE }

var _phase: Phase = Phase.DIVE
var _timer: float = 0.0
var _goal: Vector2 = Vector2.ZERO
## Ela nasce acima do teto da arena: sem colisão até parar.
var _saved_mask: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	boss.contact_hitbox.active = false
	_phase = Phase.DIVE
	_goal = Vector2(boss.global_position.x, boss.hover_y)
	boss.global_position = _goal + Vector2(0.0, -boss.intro_dive_distance)
	_saved_mask = boss.collision_mask
	boss.collision_mask = 0
	boss.face_target()
	boss.play_pose(BossEagle.POSE_STRIKE)


func physics_update(delta: float) -> void:
	match _phase:
		Phase.DIVE:
			boss.fly_toward(_goal, boss.intro_dive_speed, delta)
			boss.update_afterimages(delta)
			if boss.global_position.distance_to(_goal) < 2.0:
				boss.velocity = Vector2.ZERO
				boss.collision_mask = _saved_mask
				_phase = Phase.OPEN
				boss.play_pose(BossEagle.POSE_BEAT)
				boss.spawn_sparks(boss.to_world_point(boss.talons_point), Vector2.UP, BossEagle.SPARK_COLOR, 14)
				boss.heavy_impact()
				boss.spawn_glint(boss.eye_point, BossEagle.EYE_COLOR)
		Phase.OPEN:
			boss.velocity = Vector2.ZERO
			if boss.is_pose_finished():
				_phase = Phase.PAUSE
				_timer = boss.intro_time
				boss.play_pose(BossEagle.POSE_HOVER)
				boss.face_target()
		Phase.PAUSE:
			boss.velocity = Vector2.ZERO
			_timer -= delta
			if _timer <= 0.0:
				change_state(HOVER)


func exit() -> void:
	if boss.collision_mask == 0:
		boss.collision_mask = _saved_mask
	boss.health.invulnerable = false
	boss.contact_hitbox.active = true
	boss.play_pose(BossEagle.POSE_HOVER)
	boss.begin_fight()
