class_name CasinoBolt
extends HitboxComponent

const SPEED := 226.0
var direction: int
var wave: bool
var distance := 0.0

func _init(side: int, pulse: bool) -> void:
	direction = side
	wave = pulse
	collision_layer = 16
	collision_mask = 32
	z_index = 2
	var area := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 6.0
	area.shape = shape
	add_child(area)
	hit_landed.connect(func(_target: HurtboxComponent): queue_free())

func _physics_process(delta: float) -> void:
	var step := SPEED * delta
	var next := global_position + Vector2(direction * step, 0)
	var space := get_world_2d().direct_space_state
	var wall := PhysicsRayQueryParameters2D.create(global_position, next, 1)
	var floor_ray := PhysicsRayQueryParameters2D.create(next, next + Vector2(0, 16), 1)
	distance += step
	if distance > (138.0 if wave else 338.0) or not space.intersect_ray(wall).is_empty() \
			or (wave and space.intersect_ray(floor_ray).is_empty()):
		queue_free()
		return
	super._physics_process(delta)
	global_position = next
	queue_redraw()

func _draw() -> void:
	if wave:
		draw_line(Vector2(-direction*12, 4), Vector2(0,-4), Color("66e8ff"), 5)
		draw_circle(Vector2.ZERO, 7, Color("1ca3cc"))
		draw_circle(Vector2.ZERO, 4, Color("ceffff"))
	else:
		draw_line(Vector2(-direction*14, 0), Vector2.ZERO, Color("ffb238", 0.54), 4)
		draw_set_transform(Vector2.ZERO, 0, Vector2(0.38 + absf(cos(distance*0.056))*0.62, 1))
		draw_circle(Vector2.ZERO, 7.5, Color("63213a"))
		draw_circle(Vector2.ZERO, 6.4, Color("ffea90"))
		draw_circle(Vector2.ZERO, 4.4, Color("e99724"))
		draw_line(Vector2(0,-3), Vector2(0,3), Color("fffdd3"), 2.2)
