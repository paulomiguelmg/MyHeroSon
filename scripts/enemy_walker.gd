extends CharacterBody2D
## Robô terrorista que patrulha o chão e vira nas beiradas.

const Pop := preload("res://scripts/pop.gd")
const GRAVITY := 900.0
const HALF := Vector2(7, 7)

var dir := -1.0
var speed := 40.0
var hp := 3
var _flash := 0.0
var _anim := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group("enemy")
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = HALF * 2.0
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_anim += delta * 8.0
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	velocity.x = dir * speed
	move_and_slide()
	if is_on_wall():
		dir = -dir
	elif is_on_floor() and not test_move(global_transform.translated(Vector2(dir * 9.0, 0)), Vector2(0, 6)):
		dir = -dir  # beirada à frente
	_touch_player()
	queue_redraw()


func _touch_player() -> void:
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return
	var d: Vector2 = p.global_position - global_position
	if absf(d.x) < HALF.x + 6.0 and absf(d.y) < HALF.y + 11.0:
		p.take_damage(2, global_position.x)


func hit(damage: int) -> void:
	hp -= damage
	_flash = 0.1
	if hp <= 0:
		var p := Pop.new()
		p.position = position
		p.color = Color("ff8c42")
		get_parent().add_child(p)
		queue_free()


func _draw() -> void:
	var body := Color.WHITE if _flash > 0.0 else Color("c0392b")
	draw_rect(Rect2(-7, -7, 14, 11), body)
	draw_rect(Rect2(-5, -5, 10, 4), Color("2b2f45"))
	draw_rect(Rect2(dir * 2.0 - 1.0, -4, 3, 2), Color("ffd166"))
	var w := 1.0 if int(_anim) % 2 == 0 else -1.0
	draw_rect(Rect2(-6 + w, 4, 4, 3), Color("5b1f18"))
	draw_rect(Rect2(2 - w, 4, 4, 3), Color("5b1f18"))
