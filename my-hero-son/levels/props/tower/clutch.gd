extends SmoothWall

## O cabo só acompanha as garras em contato com este vidro.
const TIGER: FormData = preload("res://data/forms/tiger_form.tres")
const FLAG := &"tower_lobby_clutch"
const TRAVEL := 96.0
const GOLD := Color("e4b677")
const GLASS := Color("76e6dd")
const DARK := Color("081b2d")
var travel := 0.0
var _last_y := 0.0
var _latched := false
var _height := 176.0
var _maintenance := false
@onready var _hero: Player = $"../Player"
@onready var _lift: TowerLift = $"../Lift"


func _ready() -> void:
	wall_size = Vector2(32, _height)
	super()
	_maintenance = not GameState.is_form_unlocked(TIGER) and not GameState.has_flag(FLAG)
	_lift.clutch_locked = not (_maintenance or GameState.has_flag(FLAG))
	if not _lift.clutch_locked:
		_shape.disabled = true
		_height = 0.0
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not _lift.clutch_locked:
		_height = move_toward(_height, 0, 460 * delta)
		queue_redraw()
		if _height <= 0:
			set_physics_process(false)
		return
	if not is_instance_valid(_hero):
		return
	var feet := to_local(_hero.global_position)
	var gap := absf(feet.x - wall_size.x * .5) - (wall_size.x + _hero.form.body_size.x) * .5
	var on_glass := absf(gap) < 2 and feet.y > 0 and feet.y <= wall_size.y + 1
	if on_glass and _hero.get_state_name() == PlayerState.WALL_CLIMB:
		if _latched:
			travel = clampf(travel + _last_y - feet.y, 0, TRAVEL)
		_last_y = feet.y
		_latched = true
		queue_redraw()
	elif _latched or travel > 0:
		_latched = false
		travel = move_toward(travel, 0, 190 * delta)
		queue_redraw()
	if travel >= TRAVEL:
		_lift.clutch_locked = false
		_shape.disabled = true
		GameState.set_flag(FLAG)
		GameState.autosave()
		Audio.play(&"door", global_position)


func _draw() -> void:
	var center := Vector2(16, 10)
	var font := ThemeDB.fallback_font
	if _height > 0:
		draw_rect(Rect2(0, 0, 32, _height), Color("083855ed"))
		draw_rect(Rect2(5, 0, 22, _height), Color("227689ac"))
		for dx in [1, 4, 26, 30]:
			draw_line(Vector2(dx, 0), Vector2(dx, _height), GOLD if dx in [1,30] else GLASS, 2)
		for y in range(28, int(_height)-10, 22):
			draw_polyline(PackedVector2Array([Vector2(6,y),Vector2(16,y+8),Vector2(26,y)]), Color("83ebe488"), 2)
		draw_rect(Rect2(0,_height-5,32,5), GOLD)
		var shoe := minf(_height, 136 - travel)
		draw_line(Vector2(16,0),Vector2(16,shoe),DARK,4)
		draw_line(Vector2(16,0),Vector2(16,shoe),GOLD,1)
		draw_rect(Rect2(0,shoe-4,32,8),DARK)
		draw_rect(Rect2(2,shoe-2,28,4),GLASS)
	draw_rect(Rect2(-9,0,50,16),DARK)
	draw_rect(Rect2(-9,0,50,2),GOLD)
	draw_circle(center,15,GOLD)
	draw_circle(center,13,DARK)
	draw_arc(center,10,-PI/2, -PI/2 + TAU * travel / TRAVEL,32,GLASS,3)
	draw_string(font,Vector2(0,15),"V",HORIZONTAL_ALIGNMENT_CENTER,32,14,GOLD)
	if _lift.clutch_locked or _maintenance:
		var hint := "MANUTENÇÃO" if _maintenance else "TIGRE   ESPECIAL + ↑"
		draw_rect(Rect2(-128,20,124,20),DARK)
		draw_rect(Rect2(-128,20,124,20),GOLD,false,1)
		draw_string(font,Vector2(-128,34),hint,HORIZONTAL_ALIGNMENT_CENTER,124,11,GLASS)
