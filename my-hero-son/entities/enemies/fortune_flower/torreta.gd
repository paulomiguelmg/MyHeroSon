extends JungleSpitter

## As pétalas abrem uma vez por rajada. A mira acompanha Miguel entre tiros.
## Depois de sair da boca, cada ficha mantém a direção que tinha ao sair.
const SHOTS := 3
const SHOT_INTERVAL := 0.24
const SHOT_SPEED := 390.0

var _remaining := 0
var _next_shot := 0.0
var _target: Player


func _ready() -> void:
	super._ready()
	_contact.setup_contact(contact_damage)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _phase == Phase.OPEN and _remaining > 0:
		_next_shot -= delta
		if _next_shot <= 0.0:
			if _target:
				_fire()
			else:
				_remaining = 0
	queue_redraw()


func _find_target() -> Player:
	_target = null
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if not player or player.get_health().is_dead():
		return null
	var chest := player.global_position - Vector2.DOWN * TARGET_CHEST_HEIGHT
	var side := signf(chest.x - global_position.x)
	_sight.position = Vector2(mouth_offset.x * side, mouth_offset.y)
	if _sight.global_position.distance_to(chest) > sight_range:
		return null
	_sight.target_position = _sight.to_local(chest)
	_sight.force_raycast_update()
	if _sight.is_colliding():
		return null
	_target = player
	if is_open():
		_face(int(side))
	return player


func _spit() -> void:
	if _target:
		_remaining = SHOTS
		_fire()


func _fire() -> void:
	_remaining -= 1
	_next_shot = SHOT_INTERVAL
	super._spit()


func solve_launch(from: Vector2, to: Vector2) -> Vector2:
	return from.direction_to(to - Vector2.DOWN * TARGET_CHEST_HEIGHT) * SHOT_SPEED


func _draw() -> void:
	if not is_instance_valid(_target) or not (is_warning() or _remaining > 0):
		return
	var muzzle := to_local(get_mouth_position())
	var end := to_local(_target.global_position) - Vector2.DOWN * TARGET_CHEST_HEIGHT
	var progress := 1.0 - (_timer / warn_time if is_warning() else _next_shot / SHOT_INTERVAL)
	var aim := Color("ff754d", 0.55 + 0.4 * progress)
	draw_dashed_line(muzzle, end, aim, 1.1, 5.0, true, true)
	draw_arc(end, 6, 0, TAU, 24, aim, 1.1, true)
	draw_circle(muzzle, 2.5 + 3.0 * progress, Color("fff2a3"))
