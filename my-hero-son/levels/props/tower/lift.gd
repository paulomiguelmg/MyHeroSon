class_name TowerLift
extends AnimatableBody2D

## Cabine aberta entre dois andares. O piso carrega o Player pela física
## normal de plataformas. Quem saiu antes do destino pode chamar de novo.
enum Ride { BOARD, CLOSE, UP, LAND, RETURN }
const WAIT := 0.36
const DWELL := 2.4
const SPEED := 132.0
const HALF := 50.0
const INK := Color("081b2d")
const GOLD := Color("e4b677")
const TEAL := Color("76e6dd")

@export var rise := 192.0
var ride := Ride.BOARD
var _base := Vector2.ZERO
var _time := 0.0
var _hero: Player


func _ready() -> void:
	_base = position
	_hero = get_tree().get_first_node_in_group(Player.GROUP) as Player
	collision_layer = 256
	collision_mask = 0
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(HALF*2,8)
	c.shape = r
	c.position.y = 4
	c.one_way_collision = true
	c.one_way_collision_margin = 2
	add_child(c)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_hero):
		return
	_time += delta
	var local := _hero.global_position-global_position
	var aboard := absf(local.x) < HALF-9 and absf(local.y)<4 and _hero.is_on_floor()
	match ride:
		Ride.BOARD:
			if aboard:
				_state(Ride.CLOSE)
				Audio.play(&"reel_stop",global_position,0)
		Ride.CLOSE:
			if not aboard:
				_state(Ride.BOARD)
			elif _time >= WAIT:
				_state(Ride.UP)
				Audio.play(&"door",global_position,0)
		Ride.UP, Ride.RETURN:
			var t := minf(1.0, _time*SPEED/rise)
			var progress := smoothstep(0.0,1.0,t)
			position = _base-Vector2(0,rise*(progress if ride == Ride.UP else 1.0-progress))
			if t >= 1:
				if ride == Ride.UP:
					Audio.play(&"reel_stop",global_position,0)
					_state(Ride.LAND)
				else:
					_state(Ride.BOARD)
			queue_redraw()
		Ride.LAND:
			if _time >= DWELL and not aboard:
				_state(Ride.RETURN)


func _state(next: Ride) -> void:
	ride = next
	_time = 0
	queue_redraw()


func _draw() -> void:
	var y := position.y-_base.y
	for side: int in [-1,1]:
		var rail := side*43
		draw_rect(Rect2(rail-2,-rise-y-88,4,rise+88),INK)
		draw_rect(Rect2(rail,-rise-y-88,1,rise+88),GOLD)
	draw_rect(Rect2(-48,-90,96,91),INK)
	for x in range(-39,40,13):
		draw_rect(Rect2(x,-80,10,80),Color("165268"))
	for side: int in [-1,1]:
		draw_rect(Rect2(43*side-3,-90,6,90),GOLD)
		draw_rect(Rect2(34*side-1,-75,2,63),TEAL)
	for sy in [-90,0]:
		draw_rect(Rect2(-HALF,sy,HALF*2,10),INK)
		draw_rect(Rect2(-HALF,sy,HALF*2,2),GOLD)
		draw_rect(Rect2(-HALF+4,sy+6,HALF*2-8,2),Color("46899b"))
	for i in 5:
		var color := TEAL if i <= roundi(-y/rise*4.0) else Color("395467")
		draw_rect(Rect2(-18+8*i,-87,5,4),color)
