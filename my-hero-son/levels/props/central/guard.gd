extends PigGrunt

## Patrulha da Central. Distâncias em texels a partir do apoio das botas.
const ATLAS := preload("res://assets/sprites/central/squad.png")
const POSES := [
	Rect2(9, 60, 328, 411), Rect2(386, 65, 340, 404),
	Rect2(758, 3, 344, 465), Rect2(1096, 90, 440, 380)
]
const SOLES := [Vector2(155, 407), Vector2(162, 401), Vector2(131, 459), Vector2(132, 374)]
@export var patrol := Vector2.ZERO
var _stride := 0.0
var _pace := 0.0


func _ready() -> void:
	super()
	texture_filter = TEXTURE_FILTER_LINEAR
	_pace = walk_speed


func _physics_process(delta: float) -> void:
	var old_x := position.x
	super(delta)
	if _phase == Phase.WALK:
		_stride += absf(position.x - old_x) / 10.0
	queue_redraw()


func _should_turn() -> bool:
	if patrol.x < patrol.y:
		if direction < 0 and position.x <= patrol.x:
			return true
		if direction > 0 and position.x >= patrol.y:
			return true
	return super()


func _walk() -> void:
	# Acelera quando vê Miguel à frente. O ataque mantém o tempo de resposta
	# e a janela sem escudo da patrulha original.
	var hero := get_tree().get_first_node_in_group(Player.GROUP) as Player
	var pressing := false
	if hero and not hero.get_health().is_dead():
		var gap := hero.global_position - global_position
		pressing = gap.x * direction > 0 and absf(gap.x) < 108 and absf(gap.y) < 26
	walk_speed = _pace * (1.65 if pressing else 1.0)
	super()


func _start_windup() -> void:
	super()
	# Marcador na ponta do bastão durante a preparação.
	modulate = Color.WHITE
	for effect in get_children():
		if effect is BossGlint:
			effect.position = Vector2(-1, -57)


func _state_color() -> Color:
	return Color.WHITE


func _draw() -> void:
	var pose := floori(_stride) % 2
	var lift := sin(fposmod(_stride, 1.0) * PI)
	var lean := 0.0
	var tilt := 0.0
	match _phase:
		Phase.WINDUP:
			pose = 2
			var tension := 1.0 - _phase_timer / windup_time
			lean = -2.0 * tension
			tilt = -.11 * tension
			lift = 0
		Phase.STRIKE:
			pose = 3
			lean = 2.0
			lift = 0
		Phase.RECOVER:
			var opening := _phase_timer / recover_time
			pose = 3
			tilt = .42 * sin(PI * opening)
			lean = -3.0 * (1.0 - opening)
			lift = 0
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, .18))
	draw_circle(Vector2.ZERO, 18, Color("03071ece"))
	draw_set_transform(Vector2(lean * direction, -lift), tilt * direction, Vector2(direction, 1))
	var src: Rect2 = POSES[pose]
	var factor := Vector2(.119, .13)
	if pose == 3:
		factor = Vector2(.115, .14)
	draw_texture_rect_region(ATLAS, Rect2(-SOLES[pose] * factor, src.size * factor), src)
	draw_set_transform(Vector2.ZERO)
