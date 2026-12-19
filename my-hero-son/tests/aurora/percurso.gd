extends SceneTree
func _initialize(): call_deferred("go")
func go():
	var scene="res://levels/rooms/room_city_01.tscn" if "base" in OS.get_cmdline_user_args() else "res://tests/aurora/rua.tscn"
	var room=load(scene).instantiate()
	root.add_child(room)
	current_scene=room
	var p=room.get_node("Player")
	var s=p.get_node("Sprite")
	var press={29:"move_right",95:"jump",117:"dash",179:"move_left",185:"melee",203:"melee",218:"melee",262:"move_left",303:"shoot",321:"move_right",362:"shoot"}
	var release={126:"jump",144:"dash",177:"move_right",183:"move_left",189:"melee",207:"melee",222:"melee",300:"move_left",308:"shoot",367:"shoot",385:"move_right"}
	var last=""
	for i in 400:
		await physics_frame
		if press.has(i): Input.action_press(press[i])
		if release.has(i): Input.action_release(release[i])
		if last!=s.animation or i%30==0:
			last=s.animation
			print(i," ",s.animation," ",p.position," ",s.frame)
	quit()
