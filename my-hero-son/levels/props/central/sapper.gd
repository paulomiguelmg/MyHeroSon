extends MonkeyGrunt

## Pivôs das três poses na mão que segura a cinta da viga.
const ATLAS := preload("res://assets/sprites/central/squad.png")
const POSES := [
	Rect2(6, 502, 295, 450), Rect2(381, 502, 276, 446),
	Rect2(724, 502, 340, 458), Rect2(1133, 731, 388, 251)
]
const HAND := [Vector2(165, 26), Vector2(163, 26), Vector2(176, 26)]
const SCALE := .089
var _run := 0.0


func _ready() -> void:
	super()
	texture_filter = TEXTURE_FILTER_LINEAR
	hand_offset = Vector2(13, 22)
	# O vão entre a mão e a viga é de 28 px. O arco longo original
	# estourava na própria quina antes de alcançar a viatura.
	bolt_flight_speed = 280.0
	bolt_min_flight_time = .4
	bolt_max_flight_time = .76
	bolt_scene = preload("res://levels/props/central/nut.tscn")


func _physics_process(delta: float) -> void:
	super(delta)
	if _phase == Phase.FLEE:
		_run += absf(velocity.x) * delta * .24


func _draw() -> void:
	if _phase == Phase.FLEE or _phase == Phase.FALL:
		var lift := absf(sin(_run)) * 3.0
		var tilt := .08 * sin(_run * 2) if _phase == Phase.FLEE else -.31
		draw_set_transform(Vector2(0, 34 - lift), tilt * direction, Vector2(direction, 1))
		draw_texture_rect_region(ATLAS, Rect2(-19, -24, 36, 24), POSES[3])
	else:
		var pose := 0
		var angle := deg_to_rad(sway_degrees) * sin(_sway_time * sway_speed)
		if _phase == Phase.WINDUP:
			pose = 1
			angle = direction * .25 * (1.0 - _timer / warn_time)
		elif _phase == Phase.THROW:
			pose = 2
			angle = -.14 * direction * sin(PI * _timer / throw_recover_time)
		draw_set_transform(Vector2.ZERO, angle, Vector2(direction, 1))
		var src: Rect2 = POSES[pose]
		draw_texture_rect_region(ATLAS, Rect2(-HAND[pose] * SCALE, src.size * SCALE), src)
		if is_warning():
			var eye := Vector2(5.4, 16)
			draw_circle(eye, 6.0, Color("ff321341"))
			draw_line(eye - Vector2(1, 1), eye + Vector2(2, 1), Color("fff0a4"), 1.5)
	draw_set_transform(Vector2.ZERO)
