extends Node2D

## O trilho sobe com a mão durante o salto. A chuva é independente do
## sorteio dos ataques, inclusive quando o jogo roda sem renderização.
const COURT := preload("res://assets/sprites/central/court.png")
const WINCH := preload("res://assets/sprites/central/winch.png")
const KIT := preload("res://assets/sprites/central/fixtures.png")
const STREET := preload("res://assets/sprites/central/street.png")
const EDGE := Rect2(9, 744, 1754, 137)
const BEAM := Rect2(936, 464, 810, 165)
const PANEL := Rect2(141, 331, 487, 304)
const NAVY := Color("13233b")
var _time := 0.0
@onready var _monkey: BossNinjaMonkey = $"../BossNinjaMonkey"
@onready var _door: SceneDoor = $"../DoorToGarage"
@onready var _rail: Node2D = $"../Perches"


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 200.0)
	queue_redraw()


func _draw_post() -> void:
	draw_texture_rect_region(KIT, Rect2(354, 139, 252, 109), PANEL, Color("647ea4"))
	draw_rect(Rect2(364, 151, 232, 81), Color("12263c"))
	for x in [371, 553]:
		draw_texture_rect_region(KIT, Rect2(x, 165, 36, 28), PANEL, Color("6892ae"))
	draw_texture_rect_region(STREET, Rect2(361, 231, 238, 17), BEAM, Color("516581"))


func _draw_winches() -> void:
	for marker: Marker2D in _rail.get_children():
		var p := marker.position
		for side in [-1, 1]:
			var end := p + Vector2(side * 9, -25)
			draw_line(Vector2(end.x, -230), end, NAVY, 3)
			draw_line(Vector2(end.x, -230), end, Color("798eaa"), 1)
		draw_texture_rect(WINCH, Rect2(p - Vector2(26, 32), Vector2(52, 51)), false)
	if is_instance_valid(_monkey) and _monkey.flying and _monkey.hanging:
		var anchor := _monkey.get_perch_point(_monkey.perch_index)
		draw_line(anchor, _monkey.position, Color("12243a"), 3)
		draw_line(anchor, _monkey.position, Color("b1c3d5"), 1)


func _draw_weather() -> void:
	if _door.active:
		draw_texture_rect_region(KIT, Rect2(0, 162, 66, 86), Rect2(127, 671, 515, 334))
	for i in 160:
		var p := Vector2(16 + (i * 193) % 928, fmod(i * 89 + _time * (270 + (i % 4) * 45), 478) - 230)
		draw_line(p, p + Vector2(-0.6, 5 + i % 7), Color(0.65, 0.84, 1, 0.21), 0.8)
