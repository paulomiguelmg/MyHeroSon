extends SceneTree
## Partida, passadas completas, freada e retorno com as mesmas entradas a 60 Hz.
func _initialize():
	call_deferred("run")

func key(code, down):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	var room=load("res://mirante.tscn").instantiate()
	root.add_child(room)
	room.hud.visible=false
	room.drone.hide()
	room.close=true
	room.player.position.x=-3.15
	room.camera(0)
	for i in 232:
		await physics_frame
		match i:
			10: key(KEY_D,true)
			100: key(KEY_D,false)
			122: key(KEY_A,true)
			212: key(KEY_A,false)
	quit()
