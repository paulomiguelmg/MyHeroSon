extends SceneTree
## Repete o combo em close, com opções para comparar a silhueta da mão.
func _initialize():
	call_deferred("run")

func run():
	var options=OS.get_cmdline_user_args()
	var room=load("res://mirante.tscn").instantiate()
	root.add_child(room)
	room.hud.visible=false
	room.drone.hide()
	room.close=true
	room.facing=-1 if options.has("esquerda") else 1
	room.player.position.x=-room.facing
	room.gear._trail.visible=not options.has("sem_rastro")
	room.camera(0)
	for i in 90:
		await physics_frame
		if i in [8,22,39]:
			room.strike()
	quit()
