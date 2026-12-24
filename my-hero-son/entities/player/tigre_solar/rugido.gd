extends Projectile
## O alcance do rastro nunca ultrapassa o ponto de lançamento.
var origin_x := 0.0


func _ready() -> void:
	super()
	origin_x = position.x
	$Visual.animation_changed.connect(_on_animation)


func _on_animation() -> void:
	if $Visual.animation == &"large":
		$Visual.scale = Vector2.ONE * 1.34
		z_index = 2
		queue_redraw()


func _physics_process(delta: float) -> void:
	super(delta)
	if $Visual.animation == &"large":
		queue_redraw()


func _draw() -> void:
	if $Visual.animation != &"large":
		return
	var length := minf(78.0, absf(position.x - origin_x))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(direction, 1))
	for layer in 4:
		var r := 19.0 - layer * 4.0
		var shape := PackedVector2Array([Vector2(-length, 0), Vector2(-7, -r),
				Vector2(13, -r*0.55), Vector2(20, 0), Vector2(13, r*0.55), Vector2(-7, r)])
		draw_colored_polygon(shape, Color(1.0, 0.28 + 0.16*layer, 0.03, 0.25 + layer*0.14))
	for i in [-1, 0, 1]:
		draw_line(Vector2(-length * (1.0 - absf(i)*0.17), i*4.0),
				Vector2(11, i*9.0), Color("#fff5a3"), 1.6)
	draw_circle(Vector2.ZERO, 7.0, Color("#fffee5"))
