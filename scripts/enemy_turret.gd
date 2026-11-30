extends StaticBody2D
## Torre fixa que atira na direção do herói.

const Bullet := preload("res://scripts/bullet.gd")
const Pop := preload("res://scripts/pop.gd")
const HALF := Vector2(7, 7)

var hp := 4
var _cooldown := 1.0
var _flash := 0.0
var _aim := Vector2.LEFT


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group("enemy")
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = HALF * 2.0
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_cooldown -= delta
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var d: Vector2 = p.global_position - global_position
	_aim = d.normalized()
	if _cooldown <= 0.0 and absf(d.x) < 200.0 and absf(d.y) < 90.0:
		_cooldown = 1.8
		var b := Bullet.new()
		b.from_player = false
		b.damage = 2
		b.speed = 120.0
		b.life = 2.5
		b.direction = _aim
		b.position = position + _aim * 9.0
		get_parent().add_child(b)
	if absf(d.x) < HALF.x + 6.0 and absf(d.y) < HALF.y + 11.0:
		p.take_damage(2, global_position.x)
	queue_redraw()


func hit(damage: int) -> void:
	hp -= damage
	_flash = 0.1
	if hp <= 0:
		var p := Pop.new()
		p.position = position
		p.color = Color("ff8c42")
		p.max_radius = 24.0
		get_parent().add_child(p)
		queue_free()


func _draw() -> void:
	var body := Color.WHITE if _flash > 0.0 else Color("8e44ad")
	draw_rect(Rect2(-7, -3, 14, 10), body)
	draw_circle(Vector2(0, -3), 5.0, body)
	draw_line(Vector2(0, -3), Vector2(0, -3) + _aim * 9.0, Color("2b2f45"), 3.0)
	draw_circle(Vector2(0, -3), 2.0, Color("ff5d73"))
