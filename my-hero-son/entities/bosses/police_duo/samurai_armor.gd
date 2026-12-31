class_name SamuraiArmor
extends Node2D

## Montagem em camadas. Pivôs em pixels da arena, peças em resolução de origem.
const Motion := preload("samurai_motion.gd")
const HELM := preload("res://assets/sprites/central/kabuto.png")
const PLATES := preload("res://assets/sprites/central/lamellar.png")
const SWORDS := preload("res://assets/sprites/central/daisho.png")
const HEADS := [Rect2(0, 0, 690, 724), Rect2(720, 0, 680, 724), Rect2(1440, 0, 702, 724)]
const SHOULDER := Rect2(50, 8, 321, 389)
const BRACER := Rect2(540, 7, 170, 400)
const FIST := Rect2(890, 70, 306, 262)
const SKIRT := Rect2(0, 435, 416, 382)
const THIGH := Rect2(520, 416, 211, 405)
const SHIN := Rect2(930, 410, 155, 295)
const BOOT := Rect2(930, 673, 253, 140)
const ARM := Rect2(121, 840, 186, 390)
const OPEN := Rect2(425, 905, 390, 265)
const CORD := Rect2(836, 835, 418, 419)
const SHADE := Color(.71, .76, .89)
const STEEL := Rect2(0, 48, 2172, 263)
const SHEATH := Rect2(0, 426, 2172, 250)

var pose: Motion
var clip: StringName
var dual := false
var thrown := false
var clock: AnimatedSprite2D
var boss: Node


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	set_process(clock != null)
	if clock:
		_process(0)


func _process(_delta: float) -> void:
	clip = clock.animation
	var frames := clock.sprite_frames.get_frame_count(clip)
	var t := (clock.frame + clock.frame_progress) / maxf(frames, 1)
	pose = Motion.new()
	pose.sample(boss, clip, t)
	dual = boss.is_offhand_katana_visible()
	thrown = boss.is_katana_thrown()
	queue_redraw()


func leave_echo(container: Node) -> void:
	var echo := SamuraiArmor.new()
	echo.pose = pose
	echo.clip = clip
	echo.dual = dual
	echo.thrown = thrown
	echo.modulate = Color("ff553752")
	echo.z_index = -1
	container.add_child(echo)
	echo.global_transform = global_transform
	var fade := echo.create_tween()
	fade.tween_property(echo, "modulate:a", 0.0, .13)
	fade.tween_callback(echo.queue_free)


func _draw() -> void:
	if not pose:
		return
	var hip := pose.waist
	var swing := pose.lean
	var near := hip + Vector2(-13, -16).rotated(swing)
	# O ombro acompanha a extensão, sem alongar o antebraço até a ponta.
	near = pose.grip + (near - pose.grip).limit_length(42)
	var far := hip + Vector2(15, -16).rotated(swing)
	var lifted := pose.drawing and not thrown
	if not dual and not thrown and not lifted:
		_piece(SWORDS, SHEATH, hip + Vector2(-26, -46), -2.05, Rect2(-50, -4, 63, 8))
	_piece(PLATES, CORD, hip + Vector2(-19, -2), .34 + swing * 1.6, Rect2(-29, -6, 34, 33))
	_leg(hip + Vector2(-10, 0), pose.back, SHADE)
	_leg(hip + Vector2(10, 0), pose.front, Color.WHITE)
	_arm(far, pose.spare, SHADE)
	if dual or lifted:
		_sword(pose.spare, pose.spare_angle, 1.0)
	_hand(pose.spare, 0, thrown)
	_piece(PLATES, SKIRT, hip, swing * .36, Rect2(-26, -6, 52, 29))
	_piece(HELM, HEADS[pose.expression], hip, swing, Rect2(-34, -70, 68, 72))
	_arm(near, pose.grip, Color.WHITE)
	_piece(PLATES, SHOULDER, near, swing - .08, Rect2(-14, -9, 24, 23))
	if clip == &"iai_dash":
		draw_set_transform(pose.grip, pose.angle)
		draw_line(Vector2(-51, 0), Vector2(44, 0), Color(1, .17, .06, .45), 7, true)
		draw_line(Vector2(-47, 0), Vector2(42, 0), Color(1, .88, .72, .86), 1.6, true)
	var length := 47.0
	if clip == &"spin":
		length = 33
	elif clip == &"overhead_slam":
		length = minf(length, -pose.grip.y / maxf(.1, sin(pose.angle)))
	if absf(pose.arc) > .03:
		_ribbon(length)
	_sword(pose.grip, pose.angle, length / 47.0, clip == &"cut_2")
	_hand(pose.grip, clampf(sin(pose.angle) * .48, -.48, .48), false)


# As regiões são medidas nos originais. O importador reduz cada atlas
# para perto da resolução do jogo antes da filtragem linear.
static func region(tex: Texture2D, src: Rect2) -> Rect2:
	var original := Vector2(1254, 1254) if tex == PLATES else Vector2(2172, 724)
	return Rect2(src.position / original * tex.get_size(), src.size / original * tex.get_size())


func _piece(tex: Texture2D, src: Rect2, point: Vector2, rotation_rad: float,
		target: Rect2, tint: Color = Color.WHITE) -> void:
	draw_set_transform(point, rotation_rad)
	draw_texture_rect_region(tex, target, region(tex, src), tint)


func _leg(hip: Vector2, foot: Vector2, tint: Color) -> void:
	var ankle := foot + Vector2(-3, -7)
	var knee := _joint(hip, ankle, 19, -1)
	_link(THIGH, hip, knee, 17, tint)
	_piece(PLATES, SHIN, knee, (ankle - knee).angle() - PI / 2,
		Rect2(-7, -5, 14, knee.distance_to(ankle) + 7), tint)
	# A caneleira acompanha o joelho. A sola só gira quando sai do chão.
	var lift := clampf(-foot.y / 14.0, 0, 1)
	_piece(PLATES, BOOT, ankle, lift * .38, Rect2(-7, -5, 23, 13), tint)


func _arm(shoulder: Vector2, wrist: Vector2, tint: Color) -> void:
	var elbow := _joint(shoulder, wrist, 21, 1)
	_link(ARM, shoulder, elbow, 16, tint)
	_link(BRACER, elbow, wrist, 15, tint)


func _joint(a: Vector2, b: Vector2, radius: float, bend: float) -> Vector2:
	var height := sqrt(maxf(0, radius * radius - a.distance_squared_to(b) * .25))
	return a.lerp(b, .5) + (b - a).normalized().rotated(PI / 2) * height * bend


func _link(part: Rect2, a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	_piece(PLATES, part, a, (b - a).angle() - PI / 2,
		Rect2(-width * .5, -5, width, a.distance_to(b) + 10), tint)


func _sword(point: Vector2, radians: float, ratio: float, reverse: bool = false) -> void:
	draw_set_transform(point, radians, Vector2(ratio, -1 if reverse else 1))
	draw_texture_rect_region(SWORDS, Rect2(-12, -5.5, 59, 11), region(SWORDS, STEEL))


func _hand(point: Vector2, radians: float, opened: bool) -> void:
	if opened:
		_piece(PLATES, OPEN, point, radians, Rect2(-8, -7, 21, 14))
	else:
		_piece(PLATES, FIST, point, radians, Rect2(-8, -7, 16, 14))


func _ribbon(radius: float) -> void:
	draw_set_transform(pose.grip, pose.angle)
	var edge := PackedVector2Array()
	for i in 18:
		var p := float(i) / 18
		var a := Vector2.from_angle(-pose.arc * (1.0 - p))
		var b := Vector2.from_angle(-pose.arc * (1.0 - p - 1.0 / 18))
		draw_line(a * radius, b * radius, Color(1, .09, .06, p * .64), 9 * p + .4, true)
		edge.append(a * (radius + 2))
	edge.append(Vector2.RIGHT * (radius + 2))
	draw_polyline(edge, Color(1, .85, .58, .92), 1.6, true)
