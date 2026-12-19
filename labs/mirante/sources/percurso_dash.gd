extends SceneTree
## Mesmo percurso a 60 Hz para comparar a leitura lateral nos dois sentidos.
func _initialize():
	call_deferred("demonstrate")

func key(code, down):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func demonstrate():
	var room=load("res://mirante.tscn").instantiate()
	root.add_child(room)
	room.close=true
	room.hud.visible=false
	room.player.position.x=-6.6
	room.camera(0)
	# Apenas para a tomada de perfil, sem o alvo na frente do corredor.
	room.drone.hide()
	for i in 258:
		await physics_frame
		match i:
			10: key(KEY_D,true)
			56,105,168,217: tap(KEY_X)
			86,198: tap(KEY_Z)
			121: key(KEY_D,false)
			136: key(KEY_A,true)
			238: key(KEY_A,false)
	print("Percurso ",room.counts)
	quit()
