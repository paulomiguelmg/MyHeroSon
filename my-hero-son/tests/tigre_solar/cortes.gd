extends Node2D
## Rastro das garras acompanha o quadro exibido, inclusive durante o hit-stop.
@onready var hero: Player = get_parent()
@onready var sprite: AnimatedSprite2D = $"../Sprite"


func _ready() -> void:
	sprite.frame_changed.connect(queue_redraw)
	sprite.animation_changed.connect(queue_redraw)
	hero.get_node("FormComponent").form_changed.connect(_refresh)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _refresh(_form: FormData) -> void:
	queue_redraw()


func _draw() -> void:
	if not sprite.visible or not sprite.sprite_frames.has_animation(&"brace"):
		return
	var f := float(sprite.frame)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(hero.facing, 1))
	if sprite.animation == &"claw_air" and f >= 6 and f < 20:
		# Dois feixes convergem sobre o centro da área de dano.
		_rake(Vector2(13, -65), Vector2(40, -23), Vector2(74, 4), f - 6.0, 1.0)
		_rake(Vector2(71, -65), Vector2(46, -26), Vector2(12, 4), f - 6.5, -1.0)
	elif sprite.animation == &"claw_2" and f >= 6 and f < 19:
		_rake(Vector2(11, -10), Vector2(60, -33), Vector2(17, -68), f - 6.0, 1.0)


func _rake(a: Vector2, b: Vector2, c: Vector2, age: float, side: float) -> void:
	var head := clampf(age / 5.0, 0.0, 1.0)
	var tail := smoothstep(6.0, 13.0, age)
	var fade := 1.0 - smoothstep(5.5, 13.0, age)
	if head <= tail:
		return
	for blade in [-1, 0, 1]:
		var offset := Vector2(side * blade * 4.3, 0.0)
		var points := PackedVector2Array()
		for i in 17:
			var t := lerpf(tail, head, i / 16.0)
			points.append(a.lerp(b, t).lerp(b.lerp(c, t), t) + offset)
		for layer in 3:
			var tint: Color = [Color(1, 0.28, 0.01, 0.28), Color(1, 0.48, 0.025), Color(1, 1, 0.76)][layer]
			tint.a *= fade
			var width: float = [4.5, 2.1, 0.94][layer] * (1.22 if blade == 0 else 0.86)
			for i in 16:
				var taper := sin(PI * (i + 0.5) / 16.0)
				draw_line(points[i], points[i + 1], tint, maxf(0.3, width * taper * fade), true)
		if age > 4.0:
			var spark := points[11] + Vector2(side * (7.0 + blade * 3), blade * 4.0) * (age - 4.0) * 0.28
			draw_line(spark, spark + Vector2(side * 2, 1), Color(1, 0.79, 0.25, fade), 1.1)
