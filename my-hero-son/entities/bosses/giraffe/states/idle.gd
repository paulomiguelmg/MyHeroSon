extends BossGiraffeState

## Pausa curta olhando para o herói e escolhe o próximo ataque.
## Muito perto: pisoteia. Perto: trota para longe (às vezes mira mesmo assim).
## Longe: mira e atira (às vezes troca de lugar trotando).

const MAX_REPEATS: int = 2
const NEAR_ATTACKS: Array[StringName] = [&"Trot", &"Trot", &"Snipe"]
const FAR_ATTACKS: Array[StringName] = [&"Snipe", &"Snipe", &"Snipe", &"Trot"]

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.enraged_idle_time if boss.is_enraged() else boss.idle_time
	boss.velocity.x = 0.0
	boss.set_pose(BossGiraffe.POSE_IDLE)
	boss.face_target()


func physics_update(delta: float) -> void:
	boss.velocity.x = 0.0
	boss.apply_gravity(delta)
	_timer -= delta
	if _timer <= 0.0 and boss.is_on_floor() and boss.target != null:
		change_state(_choose_attack())


func _choose_attack() -> StringName:
	var distance: float = boss.distance_to_target()
	if distance < boss.stomp_range:
		boss.last_attack = STOMP
		boss.repeat_count = 1
		return STOMP
	var options: Array[StringName] = NEAR_ATTACKS if distance < boss.retreat_range else FAR_ATTACKS
	return boss.pick_attack(options, MAX_REPEATS)
