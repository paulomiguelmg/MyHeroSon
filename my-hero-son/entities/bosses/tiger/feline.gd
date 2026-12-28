extends Node2D
## Poses exclusivas dos saltos. Coordenadas em texels do Tigre V3,
## com a origem nos pés. O pai já espelha a direção de combate.
const ATLAS := preload("res://entities/bosses/tiger/tigre.webp")
const FAR := Color(0.70, 0.73, 0.80)
const WHITE := Color.WHITE
const INK := Color("131422")

# Cada recorte conserva o contorno da placa inteira, incluindo a junta.
# Célula, pivô, eixo de referência e perímetro no atlas original.
const CHEST := [19, Vector2(219, 129), Vector2(209, 72),
	[170, 70, 192, 52, 221, 50, 243, 60, 252, 74, 248, 96, 238, 111, 245, 134, 227, 151,
	206, 142, 201, 121, 200, 107, 183, 100]]
const HEAD := [17, Vector2(243, 61), Vector2(264, 61),
	[167, 80, 175, 30, 249, 16, 297, 65, 289, 85, 277, 91, 269, 89, 262, 98, 244, 88,
	235, 77, 228, 75, 218, 70, 210, 67, 200, 66, 184, 71, 178, 81]]
# A mandíbula roda pela articulação atrás da presa. O focinho acompanha a cabeça.
const UPPER := [17, Vector2(244, 61), Vector2(265, 61),
	[167, 80, 175, 30, 249, 16, 297, 65, 287, 77, 280, 78, 274, 81, 271, 77,
	258, 76, 249, 87, 244, 88, 235, 77, 228, 75, 218, 70, 210, 67, 200, 66, 184, 71, 178, 81]]
const JAW := [17, Vector2(259, 76), Vector2(280, 76),
	[251, 84, 256, 76, 267, 77, 274, 81, 285, 78, 287, 85, 277, 91, 269, 89, 262, 98]]
const FRONT := [40, Vector2(211, 55), Vector2(232, 55),
	[168, 19, 244, 3, 264, 27, 252, 46, 236, 78, 215, 91, 188, 79, 174, 53]]
const CAP := [0, Vector2(257, 116), Vector2(278, 116),
	[232, 117, 239, 105, 251, 101, 261, 101, 271, 106, 276, 115, 270, 125, 258, 132,
	245, 131, 238, 127]]
const ARM := [17, Vector2(199, 82), Vector2(175, 113),
	[178, 80, 195, 69, 217, 88, 206, 105, 186, 118, 171, 114, 175, 96]]
const BRACER := [0, Vector2(288, 148), Vector2(340, 151),
	[274, 147, 280, 139, 290, 137, 297, 138, 310, 133, 330, 138, 342, 142, 340, 161,
	303, 165, 293, 161, 280, 157]]
const CLAWS := [0, Vector2(340, 151), Vector2(361, 151),
	[332, 159, 337, 142, 348, 141, 370, 141, 398, 149, 398, 187, 359, 187, 346, 169, 335, 162]]
# Dedos de perfil, apoiados na face vertical. As pontas entram nas fissuras.
const GRIP_HAND := [0, Vector2(338, 151), Vector2(359, 151),
	[332, 159, 337, 142, 348, 141, 370, 141, 390, 148, 393, 163, 355, 164, 335, 162]]
const PALM := [19, Vector2(132, 89), Vector2(153, 89),
	[97, 58, 103, 19, 144, 23, 142, 60, 138, 91, 131, 97, 121, 93, 107, 80]]
const THIGH := [19, Vector2(207, 132), Vector2(195, 171),
	[180, 153, 187, 135, 199, 117, 211, 115, 219, 124, 216, 151, 212, 167,
	201, 182, 187, 183, 180, 174]]
const SHIN := [17, Vector2(176, 177), Vector2(165, 221),
	[154, 216, 155, 191, 163, 171, 175, 162, 186, 168, 184, 190, 176, 215, 173, 225, 155, 225]]
const FOOT := [17, Vector2(165, 221), Vector2(186, 221),
	[146, 221, 158, 215, 172, 216, 188, 224, 184, 237, 144, 237]]
const TUFT := [0, Vector2(70, 112), Vector2(19, 125),
	[69, 107, 72, 117, 49, 141, 10, 139, 12, 112, 37, 108]]
const PLATE := [0, Vector2(135, 99), Vector2(122, 99), [136, 92, 136, 107, 120, 107, 120, 92]]

var hip: Vector2
var shoulder: Vector2
var wrist: Vector2
var ankle: Vector2
var foot_angle: float
var claw_angle: float
var other_angle: float
var reach: Vector2
var stride: Vector2
var gaze: float
var jaw_open := 0.0
var tail: Vector3
var turn := 1.0
var profile := 1.0
var load_arm := 0.0
var incoming := false
var roll := 0.0
var releasing := false
var palm := false
var palm_angle := 0.0


# Os mesmos polígonos são usados em todas as poses e nos dois lados do corpo.
var _contours := {}


func _ready() -> void:
	for piece in [CHEST, HEAD, UPPER, JAW, FRONT, CAP, ARM, BRACER, CLAWS, GRIP_HAND, PALM, THIGH, SHIN, FOOT, TUFT, PLATE]:
		_cache_piece(piece)


func _cache_piece(piece: Array) -> void:
	var origin := Vector2(piece[0] % 8, int(piece[0] / 8)) * Vector2(448, 252)
	var contour: Array = piece[3]
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in range(0, contour.size(), 2):
		var v := Vector2(contour[i], contour[i+1])
		points.append(v - piece[1])
		uv.append((origin + v) / ATLAS.get_size())
	_contours[Vector3i(piece[0], piece[1].x, piece[1].y)] = [points, uv]


func _part(piece: Array, pivot: Vector2, angle: float, tint := WHITE, length := 0.0, mirror := false) -> void:
	var axis: Vector2 = piece[2] - piece[1]
	var scale_x := length / axis.length() if length > 0.0 else 1.0
	var shape: Array = _contours[Vector3i(piece[0], piece[1].x, piece[1].y)]
	draw_set_transform(pivot, angle - axis.angle(), Vector2(-scale_x if mirror else scale_x, 1.0))
	draw_colored_polygon(shape[0], tint, shape[1], ATLAS)
	draw_set_transform(Vector2.ZERO)


func _joint(start: Vector2, end: Vector2, upper: float, lower: float, bend: float) -> Vector2:
	var span := end - start
	var d := maxf(span.length(), 0.1)
	var along := (d * d + upper * upper - lower * lower) / (2.0 * d)
	var height := sqrt(maxf(0.0, upper * upper - along * along))
	return start + span.normalized() * clampf(along, 0.0, d) + span.normalized().rotated(PI / 2.0) * height * bend


func _leg(root: Vector2, paw: Vector2, tint: Color) -> void:
	var knee := _joint(root, paw, 43.0, 55.0, -1.0)
	var hock := knee.lerp(paw, 0.23) + Vector2(-10, 0).rotated(foot_angle * 0.45)
	draw_line(knee, hock, INK, 23.0, true)
	draw_line(knee, hock, Color("823120") * tint, 16.0, true)
	_part(SHIN, hock, hock.angle_to_point(paw), tint, hock.distance_to(paw))
	_part(FOOT, paw, foot_angle, tint)
	_part(THIGH, root, root.angle_to_point(knee), tint, root.distance_to(knee))


func _arm(root: Vector2, hand: Vector2, tint: Color, angle: float) -> void:
	var elbow := _joint(root, hand, 41.0, 52.0, 1.0)
	var near := tint == WHITE
	if near and roll > 0.0 and not incoming:
		# O cotovelo desce enquanto o ombro gira. A palma continua fixa.
		var brace := _joint(root, hand, 41.0, 52.0, -1.0)
		brace.x = maxf(brace.x, hand.x + 9.0)
		elbow = brace
		if releasing:
			var free := _joint(root, hand, 41.0, 52.0, 1.0)
			elbow = free.lerp(brace, roll)
	draw_line(root, elbow, INK, 24.0, true)
	_part(ARM, root, root.angle_to_point(elbow), tint, root.distance_to(elbow))
	_part(BRACER, elbow, elbow.angle_to_point(hand), tint, elbow.distance_to(hand))
	if near and palm and not incoming:
		_part(GRIP_HAND, hand, PI / 2.0 + palm_angle, tint, 0.0, true)
	elif near and palm:
		_part(PALM, hand, palm_angle, tint, 0.0, incoming)
	else:
		_part(CLAWS, hand, angle, tint)
	var twist := root.angle_to_point(elbow) - PI * 0.5
	_part(CAP, root, (twist * 0.6 - load_arm * 0.6) if near and palm else 0.0, tint)


func _tail() -> void:
	var p := hip
	var angle := 0.0
	for i in 9:
		var t := float(i) / 8.0
		angle = deg_to_rad(lerpf(lerpf(tail.x, tail.y, t), lerpf(tail.y, tail.z, t), t))
		_part(PLATE, p, angle)
		p += Vector2.from_angle(angle) * 11.7
	_part(TUFT, p, angle)


func _head_center() -> Vector2:
	return shoulder + Vector2(25 * turn + jaw_open * 8, -12 - roll * 4.0).rotated(gaze)


func muzzle_point() -> Vector2:
	return _head_center() + Vector2(39, 18 + jaw_open * 7).rotated(gaze)


func _draw() -> void:
	var spine := hip.angle_to_point(shoulder)
	var across := Vector2.from_angle(spine + PI / 2.0)
	var near := shoulder - across * profile * 16.0
	if roll > 0.0:
		var side := 1.0 if incoming else -1.0
		var socket := Vector2(21.0 * side, -4.0).rotated(side * load_arm * 1.09)
		near = near.lerp(shoulder + socket, roll)
	_tail()
	_leg(hip + across * 10.0, ankle + stride, FAR)
	_arm(shoulder + across * (12.0 * profile), wrist + reach, FAR, other_angle)
	var head := _head_center()
	draw_line(shoulder, head, Color("282532"), 32.0, true)
	draw_circle(head + Vector2(-8, 7), 20.0, INK)
	_part(CHEST, hip, spine, WHITE, hip.distance_to(shoulder))
	_leg(hip - across * 9.0, ankle, WHITE)
	if absf(turn) < 0.45:
		_part(FRONT, head, gaze)
	elif jaw_open > .01:
		var hinge := head + Vector2(16, 15).rotated(gaze)
		draw_line(hinge, muzzle_point(), Color("441525"), 14.0, true)
		draw_line(hinge, muzzle_point(), Color("ff8423"), 7.0 * jaw_open, true)
		_part(JAW, hinge, gaze + .74 * jaw_open)
		_part(UPPER, head + Vector2.RIGHT.rotated(gaze), gaze)
	else:
		_part(HEAD, head, gaze)
	_arm(near, wrist, WHITE, claw_angle)
