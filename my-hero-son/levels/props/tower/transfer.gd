class_name TowerTransfer
extends SceneDoor

## Elevador entre setores. Mantém as portas e os destinos do save da
## campanha. Quando as folhas fecham, o jogador viaja dentro da cabine.
const BOARD := 0.18
const SHUT := 0.30
const RIDE := 0.72
const TRAVEL := 68.0

@export var down := false
var _passenger: Player
var _boarding := Vector2.ZERO
var _elapsed := 0.0
var _previous_mode: Node.ProcessMode
@onready var _cabin: Node2D = $Cabin


func enter(player: Player) -> bool:
	if not active or is_instance_valid(_passenger) or RoomTransition.is_active() \
			or player.get_health().is_dead() or not ResourceLoader.exists(target_scene):
		return false
	_passenger = player
	_boarding = player.global_position
	_previous_mode = player.process_mode
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_elapsed = 0
	Audio.play(&"door",global_position,0)
	return true


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_passenger):
		return
	_elapsed += delta
	var t := smoothstep(0.0,RIDE,_elapsed-BOARD-SHUT)
	_cabin.position.y = (1 if down else -1)*t*TRAVEL
	_passenger.global_position = _boarding.lerp(_cabin.global_position,smoothstep(0,BOARD,_elapsed))
	queue_redraw()
	if _elapsed < BOARD+SHUT+RIDE:
		return
	var rider := _passenger
	# RoomTransition pausa a árvore até a sala nova estar pronta.
	if super.enter(rider):
		set_physics_process(false)
	else:
		_passenger = null
		_cabin.position = Vector2.ZERO
		rider.global_position = _boarding
		rider.process_mode = _previous_mode
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_passenger):
		return
	var shut := smoothstep(0.0,SHUT,_elapsed-BOARD)
	if shut <= 0:
		return
	draw_set_transform(_cabin.position)
	for side: int in [-1,1]:
		var x := 15.0*side
		var end := x*(1-shut)
		draw_rect(Rect2(minf(x,end),-73,15.0*shut,73), Color("25526a",0.42))
		draw_rect(Rect2(end-1,-73,2,73),Color("f2ce90"))
		for i in 3:
			var a := lerpf(x,end,i/3.0)
			var b := lerpf(x,end,(i+1)/3.0)
			draw_polyline(PackedVector2Array([Vector2(a,-72),Vector2(b,-39),Vector2(a,-2)]),Color("70b4bf"),1)
	draw_rect(Rect2(-28,0,56,4),Color("ffcd7a"))
