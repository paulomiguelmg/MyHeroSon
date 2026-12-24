extends CasinoUnit

const ART = preload("res://assets/sprites/jungle_royale/drone.png")
const SHOT = preload("res://entities/enemies/casino/vip_shot.gd")
enum Phase { SEARCH, TRACK, LOCK, COOL }

@export var floor_y := 320.0
@export var patrol_radius := 138.0
@export var watch_zone := Rect2()
var phase := Phase.SEARCH
var target := Vector2.ZERO
var origin: Vector2
var flight := 0.0
var timer := 0.0
var beam_end := Vector2.ZERO
var scan := 0.0

func _ready() -> void:
	super._ready()
	origin = position

func _sight(end: Vector2) -> Vector2:
	var ray := PhysicsRayQueryParameters2D.create(global_position, end, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.get("position", end)

func _physics_process(delta: float) -> void:
	var watching := watch_zone == Rect2() or (is_instance_valid(hero) and watch_zone.has_point(hero.global_position))
	if not watching and phase in [Phase.TRACK, Phase.LOCK]:
		phase = Phase.SEARCH
	timer += delta
	if phase == Phase.SEARCH or phase == Phase.COOL:
		flight += delta
		position.x = origin.x + sin(flight*1.32)*patrol_radius
		position.y = lerpf(origin.y, floor_y-32, smoothstep(0.08,0.95,-cos(flight*1.85)))
		scan = sin(flight * 2.1) * 1.22
		var ray := Vector2.DOWN.rotated(scan)
		beam_end = _sight(global_position + ray * 264)
		if phase == Phase.COOL:
			if timer >= 1.25:
				phase = Phase.SEARCH
		elif watching and can_start(252, 178):
			var chest := hero.global_position - Vector2(0,22)
			if ray.dot(global_position.direction_to(chest)) > 0.91 and _sight(chest) == chest:
				phase = Phase.TRACK
				timer = 0
				target = chest
	elif phase == Phase.TRACK:
		target = hero.global_position - Vector2(0,22)
		if not can_start(282,190) or _sight(target) != target:
			phase = Phase.SEARCH
		elif timer >= 0.46:
			phase = Phase.LOCK
	elif timer >= 0.75:
		if in_view():
			var shot := SHOT.new()
			shot.position = position
			shot.laser = true
			shot.velocity = global_position.direction_to(target) * 358
			get_parent().add_child(shot)
		timer = 0
		phase = Phase.COOL
	queue_redraw()

func _draw() -> void:
	var aiming := phase in [Phase.TRACK, Phase.LOCK]
	if phase == Phase.SEARCH:
		var tip := to_local(beam_end)
		draw_colored_polygon([Vector2.ZERO,tip.rotated(-0.43),tip.rotated(0.43)], Color("ffe8a52b"))
	elif aiming:
		var point := to_local(target)
		draw_line(Vector2.ZERO, point, Color("ff9c58") if phase == Phase.TRACK else Color("ff5167"),1.2,true)
		draw_arc(point, lerpf(23,7,minf(timer/0.46,1)), 0, TAU, 28, Color("ffedbf"),1.5,true)
	draw_texture_rect(ART,Rect2(-33,-31,66,66),false)
	draw_circle(Vector2.ZERO,5,Color("ff3857") if aiming else Color("ffbb4d"))
	draw_circle(Vector2(-1,-1),2,Color.WHITE)
