extends Node2D

enum State { HANGING, WARNING, FALLING, LANDED }
const WARNING := 0.73
const FALL := 0.32
const CREST = preload("res://assets/sprites/jungle_royale/fachada.png")
const BRASS := Color("b27b30")
const GOLD := Color("ffdb86")
const SHADOW := Color("271519")
const HINGE := Vector2(-26, -212)
var state := State.HANGING
var elapsed := 0.0
var font := SystemFont.new()
var _release: Transform2D
@onready var piece: Node2D = $Piece
@onready var hit: HitboxComponent = $Piece/Hitbox


func _ready() -> void:
	font.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	font.font_weight = 700
	piece.texture_filter = TEXTURE_FILTER_LINEAR
	piece.draw.connect(_letter)
	piece.queue_redraw()


func _physics_process(delta: float) -> void:
	elapsed += delta
	match state:
		State.HANGING:
			var p := get_tree().get_first_node_in_group(Player.GROUP) as Player
			if p and absf(p.global_position.x - global_position.x) < 124:
				state = State.WARNING
				elapsed = 0
		State.WARNING:
			# A argola direita cede. O letreiro oscila em torno da esquerda.
			piece.rotation = 0.20 * (1.0 - cos(elapsed * 15.0) * exp(-elapsed * 2.0))
			piece.position = HINGE + Vector2(26, 14).rotated(piece.rotation)
			if elapsed >= WARNING:
				_release = piece.transform
				Audio.play(&"block_break", piece.global_position)
				state = State.FALLING
				elapsed = 0
				hit.active = true
		State.FALLING:
			var k := minf(elapsed / FALL, 1)
			piece.position = _release.origin.lerp(Vector2(0, -16), k * k)
			piece.rotation = _release.get_rotation() * (1.0 - k)
			if k >= 1:
				Audio.play(&"land_heavy", global_position)
				state = State.LANDED
				elapsed = 0
				hit.active = false
				$Landed/Shape.set_deferred("disabled", false)
		State.LANDED:
			if elapsed > 0.45:
				set_physics_process(false)
	queue_redraw()


# Desenho em 2x. O contorno acompanha a caixa de dano de 72 x 32.
func _letter() -> void:
	piece.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * 0.5)
	var edge := PackedVector2Array([
		Vector2(-72,-17), Vector2(-64,-17), Vector2(-64,-25), Vector2(-39,-25),
		Vector2(-34,-31), Vector2(34,-31), Vector2(39,-25), Vector2(64,-25),
		Vector2(64,-17), Vector2(72,-17), Vector2(72,14), Vector2(64,14),
		Vector2(64,23), Vector2(39,23), Vector2(34,30), Vector2(-34,30),
		Vector2(-39,23), Vector2(-64,23), Vector2(-64,14), Vector2(-72,14),
		Vector2(-72,-17)])
	piece.draw_colored_polygon(edge, Color("063833"))
	piece.draw_polyline(edge, SHADOW, 7, true)
	piece.draw_polyline(edge, BRASS, 4, true)
	piece.draw_polyline(edge, GOLD, 1.4, true)
	piece.draw_rect(Rect2(-60,-16,120,32), Color("062629"))
	piece.draw_rect(Rect2(-59,-15,118,14), Color("125346"))
	piece.draw_rect(Rect2(-60,-16,120,32), BRASS, false, 1.5)
	for side in [-1, 1]:
		piece.draw_set_transform(Vector2.ZERO, 0, Vector2(0.5 * side, 0.5))
		for i in 3:
			var end := 58.0 - i * 11
			piece.draw_line(Vector2(13, -19 - i*3), Vector2(end, -19 - i*3), GOLD, 1.6)
			piece.draw_line(Vector2(7, 19 + i*3), Vector2(end, 19 + i*3), BRASS, 1.6)
		for x in [65, 69]:
			piece.draw_line(Vector2(x,-13), Vector2(x,10), GOLD, 1.5)
		piece.draw_circle(Vector2(52,-24), 4.0, SHADOW)
		piece.draw_circle(Vector2(52,-24), 2.4, GOLD)
		piece.draw_circle(Vector2(51,-25), 1.1, Color.WHITE)
	piece.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * 0.5)
	# Mesmo emblema esculpido que fica sobre a entrada.
	piece.draw_texture_rect_region(CREST, Rect2(-14,-35,28,27), Rect2(435,189,128,125))
	piece.draw_string(font, Vector2(-59,11), "ROYALE", HORIZONTAL_ALIGNMENT_CENTER, 118, 23, SHADOW)
	piece.draw_string(font, Vector2(-59,9), "ROYALE", HORIZONTAL_ALIGNMENT_CENTER, 118, 23, Color("ffedac"))
	var jewel := PackedVector2Array([Vector2(0,16),Vector2(6,22),Vector2(0,28),Vector2(-6,22),Vector2(0,16)])
	piece.draw_colored_polygon(jewel, Color("b31b3e"))
	piece.draw_polyline(jewel, GOLD, 1.4, true)
	piece.draw_line(Vector2(-3,21), Vector2(0,18), Color("fff8df"), 1.5)


func _draw() -> void:
	for side in [-1, 1]:
		var x: float = 26.0 * side
		var attached: bool = state == State.HANGING or (state == State.WARNING and side == -1)
		var end := -212.0 if attached else -217.0
		draw_line(Vector2(x,-281), Vector2(x,end), SHADOW, 2.8)
		draw_line(Vector2(x-0.4,-281), Vector2(x-0.4,end), BRASS, 1.2)
		for y in range(-277, int(end), 5):
			draw_line(Vector2(x-1,y), Vector2(x+1,y+1), GOLD, 0.85)
		draw_arc(Vector2(x,end), 2.0, 0, TAU if attached else PI*1.45, 14, BRASS, 1.2, true)
	if state == State.WARNING:
		# Parafuso e pó se soltam da corrente. Sem marcadores na área de impacto.
		var screw := Vector2(26 + 13 * elapsed, -212 + 345 * elapsed * elapsed)
		draw_circle(screw, 2.1, SHADOW)
		draw_circle(screw, 1.4, BRASS)
		for i in 9:
			var t := clampf((elapsed - 0.019*i) / 0.5, 0, 1)
			var dust := Vector2(26 + sin(i*11.0) * t * 18, -212 + (18+i*4)*t*t)
			draw_circle(dust, 0.8 + t * 2, Color("d5c6aa", 0.58 * (1-t)))
	elif state == State.LANDED:
		var t := clampf(elapsed / 0.44, 0, 1)
		for j in 16:
			var x: float = (1 if j%2 else -1) * (32 + t * (12 + j))
			draw_circle(Vector2(x, -6 - sin(PI*t) * (6+j)), 4.0*(1-t), Color("dfd0b4", 1-t))
