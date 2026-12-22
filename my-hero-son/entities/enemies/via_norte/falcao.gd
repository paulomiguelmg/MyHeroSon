extends PatrolDrone
## O interceptor estima a passagem de Miguel uma vez. Mudar de ritmo quebra a previsão.
const LEAD_TIME := .55
const MAX_LEAD := 78.
const MARK_COLOR := Color(1.,.67,.19,.9)
@export var sector: Vector2


func _find_target() -> Vector2:
	var chest := super()
	if chest == Vector2.INF or chest.x < sector.x or chest.x > sector.y:
		return Vector2.INF
	var hero := get_tree().get_first_node_in_group(Player.GROUP) as Player
	var lead := clampf(hero.velocity.x*LEAD_TIME, -MAX_LEAD, MAX_LEAD)
	var mark := Vector2(clampf(chest.x+lead,sector.x,sector.y),chest.y)
	_sight.target_position = _sight.to_local(mark)
	_sight.force_raycast_update()
	return chest if _sight.is_colliding() else mark


func _update_sprite() -> void:
	_visual.scale.x = direction
	var pitch := 0.
	if _mode == Mode.DIVE or _mode == Mode.WARN:
		var delta_y := _dive_target.y-global_position.y
		pitch = atan2(delta_y,absf(_dive_target.x-global_position.x))
		if _mode == Mode.WARN:
			pitch *= .45
	elif _mode == Mode.RETURN:
		pitch = -.48
	elif _mode == Mode.RECOIL:
		pitch = -.75
	_visual.rotation = rotate_toward(_visual.rotation, pitch*direction, .12)
	_sprite.modulate = Color(1.5,1.,.67) if _mode == Mode.WARN else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if _mode == Mode.WARN:
		var mark := to_local(_dive_target)
		draw_dashed_line(Vector2.ZERO,mark,Color(1.,.7,.16,.9),1.,4.)
		var radius := 6.+7.*_timer/warn_time
		for i in 4:
			var angle := i*PI/2.
			draw_arc(mark,radius,angle+.2,angle+1.37,8,Color("511c23"),3.)
			draw_arc(mark,radius,angle+.2,angle+1.37,8,MARK_COLOR,1.5)
		draw_circle(mark,1.5,Color.WHITE)
	if _mode == Mode.DIVE:
		var tail := -Vector2.from_angle(_visual.rotation)*direction
		draw_line(tail*10.,tail*36.,Color(.1,.6,1.,.5),4.)
		draw_line(tail*12.,tail*30.,Color("bbf8ff"),2.)
