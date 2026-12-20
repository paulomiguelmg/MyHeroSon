extends SceneTree

# Grava o mesmo percurso a 60 Hz para comparar revisões da Forma Base.
func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	seed(2048)
	var room = load("res://levels/rooms/room_city_01.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	var hero = room.get_node("Player")
	var sprite = hero.get_node("Sprite")
	hero.position.x = 60
	var presses := {18:"move_right", 24:"dash", 62:"move_left", 63:"jump",
		83:"dash", 115:"move_right", 160:"melee", 173:"melee", 184:"melee",
		233:"move_left", 238:"melee", 255:"melee", 271:"melee", 310:"jump", 326:"melee", 370:"move_right", 374:"jump", 393:"melee"}
	var releases := {53:"dash", 54:"move_right", 86:"jump", 112:"dash", 114:"move_left",
		158:"move_right", 162:"melee", 175:"melee", 186:"melee",
		236:"move_left", 240:"melee", 257:"melee", 273:"melee", 332:"jump", 328:"melee", 382:"move_right", 398:"jump", 395:"melee"}
	var previous := ""
	for tick in 440:
		await physics_frame
		if presses.has(tick):
			Input.action_press(presses[tick])
		if releases.has(tick):
			Input.action_release(releases[tick])
		if previous != sprite.animation:
			print(tick, " ", sprite.animation, " ", hero.position, " ", hero.facing)
			previous = sprite.animation
	quit()
