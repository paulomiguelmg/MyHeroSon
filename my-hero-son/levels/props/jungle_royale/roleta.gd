extends Node2D

const RADIUS := 150.0
const COUNT := 6
const SPEED := 0.62
var angle := 0.0
var pads: Array[AnimatableBody2D] = []

func _ready() -> void:
	for i in COUNT:
		var pad := AnimatableBody2D.new()
		pad.collision_mask = 0
		pad.position = _point(i)
		var hit := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(92,8)
		hit.position.y = 4
		hit.shape = shape
		hit.one_way_collision = true
		hit.one_way_collision_margin = 2
		pad.add_child(hit)
		add_child(pad)
		pads.append(pad)

func _point(i: int) -> Vector2:
	return Vector2.from_angle(angle + i*TAU/COUNT) * RADIUS

func _physics_process(delta: float) -> void:
	angle = fmod(angle + delta * SPEED, TAU)
	for i in COUNT:
		pads[i].position = _point(i)
