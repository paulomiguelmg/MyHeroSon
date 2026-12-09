extends BossBatState

## Chegada como míssil: ela entra na diagonal pelo alto, de asas fechadas
## (pose de mergulho), freia na altura de voo e abre as asas (pose `arrive`).
## Rastro de míssil no mergulho; ao frear, faíscas, tremor e os olhos
## acendem. Depois de uma pausa curta a luta começa. Enquanto isso não leva
## dano nem machuca por contato.

enum Phase { DIVE, OPEN, PAUSE }

## Distância (px) à frente do tronco onde saem as faíscas da freada.
const BRAKE_SPARK_DISTANCE: float = 15.0

var _phase: Phase = Phase.DIVE
var _timer: float = 0.0
var _goal: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.ZERO
## Ela nasce acima do teto da arena: sem colisão até parar.
var _saved_mask: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	boss.health.invulnerable = true
	boss.contact_hitbox.active = false
	_phase = Phase.DIVE
	_goal = Vector2(boss.global_position.x, boss.hover_y)
	# Vem do lado do herói: passa por cima dele e para do outro lado.
	var side: float = -1.0
	if boss.target != null and boss.target.global_position.x > _goal.x:
		side = 1.0
	var start: Vector2 = _goal + Vector2(side, -1.0) * boss.intro_dive_distance
	boss.global_position = start
	_saved_mask = boss.collision_mask
	boss.collision_mask = 0
	_direction = (_goal - start).normalized()
	boss.set_facing(int(signf(_direction.x)))
	boss.play_pose(BossBat.POSE_DIVE)


func physics_update(delta: float) -> void:
	match _phase:
		Phase.DIVE:
			boss.fly_toward(_goal, boss.intro_dive_speed, delta)
			boss.update_afterimages(delta)
			if boss.global_position.distance_to(_goal) < 2.0:
				boss.velocity = Vector2.ZERO
				boss.collision_mask = _saved_mask
				_phase = Phase.OPEN
				boss.play_pose(BossBat.POSE_ARRIVE)
				_brake()
		Phase.OPEN:
			boss.velocity = Vector2.ZERO
			if boss.is_pose_finished():
				_phase = Phase.PAUSE
				_timer = boss.intro_time
				boss.play_pose(BossBat.POSE_HOVER)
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
	boss.play_pose(BossBat.POSE_HOVER)
	boss.begin_fight()


## Freou: faíscas para a frente do mergulho, tremor e os olhos acendem.
func _brake() -> void:
	boss.spawn_sparks(boss.global_position + _direction * BRAKE_SPARK_DISTANCE, _direction, BossBat.SPARK_COLOR, 14)
	boss.heavy_impact()
	boss.spawn_glint(boss.eyes_point, BossBat.GLINT_COLOR)
