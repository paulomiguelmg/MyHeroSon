extends Area2D
## Tiro do herói ou dos inimigos.

var direction := Vector2.RIGHT
var speed := 260.0
var from_player := true
var damage := 1
var life := 1.2


func _ready() -> void:
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 3.0
	col.shape = shape
	add_child(col)
	if from_player:
		add_to_group("player_bullet")
		collision_layer = 8
		collision_mask = 1 | 4  # cenário + inimigos
	else:
		collision_layer = 16
		collision_mask = 1 | 2  # cenário + herói
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body) -> void:
	if from_player and body.has_method("hit"):
		body.hit(damage)
	elif not from_player and body.is_in_group("player"):
		body.take_damage(damage, global_position.x)
	queue_free()


func _draw() -> void:
	if from_player:
		draw_circle(Vector2.ZERO, 3.0, Color("ffd166"))
		draw_circle(Vector2.ZERO, 1.5, Color("fff6d5"))
	else:
		draw_circle(Vector2.ZERO, 3.0, Color("ff5d73"))
