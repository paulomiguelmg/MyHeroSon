extends HealthDrop

## O camarote alto abre a cortina só quando Miguel sobe até a varanda.
@export var alcove := false
var opening := 0.0
@onready var hero: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if alcove and is_instance_valid(hero) and hero.global_position.distance_to(global_position) < 94:
		opening = minf(1.0, opening + delta*3.5)
		queue_redraw()

func _draw() -> void:
	if alcove:
		draw_rect(Rect2(-32,-54,64,54),Color("061926"))
	draw_circle(Vector2(0,-10),10,Color("13212f"))
	draw_circle(Vector2(0,-10),8.7,Color("ffc870"))
	draw_circle(Vector2(0,-10),7,Color("048063"))
	draw_arc(Vector2(0,-10),6.6,PI,TAU,16,Color("83ffcf"),1.5,true)
	draw_rect(Rect2(-5,-11.5,10,3),Color("efffe2"))
	draw_rect(Rect2(-1.5,-15,3,10),Color("efffe2"))
	if alcove:
		for side: int in [-1,1]:
			var span := lerpf(30,8,smoothstep(0,1,opening))
			draw_set_transform(Vector2(side*32,0),0,Vector2(-side,1))
			for j in 7:
				var length := 52.0 - j*1.4
				draw_rect(Rect2(j*span/7,-54,span/7+0.5,length),Color("92243c") if j%2 else Color("661c36"))
				draw_rect(Rect2(j*span/7,length-56,span/7+0.5,2),Color("c7995c"))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(-36,-57,72,4),Color("daa964"))
