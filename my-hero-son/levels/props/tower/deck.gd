class_name TowerDeck
extends Node2D

## Vigas vazadas deixam o herói passar por baixo. As lajes maciças são
## tiles da própria sala. O mesmo acabamento indica a borda de pouso.
const DARK := Color("091526")
const GOLD := Color("e6a657")
const LIGHT := Color("ffe0a1")
const BEAM := preload("res://assets/sprites/vertice/viga.png")
const AQUA := Color("82f4ee")
const DROP := 0.42
const REBUILD := 2.15
const RETURN := 0.28

@export var width := 80
@export var thin := false
@export var level := 0
## Zero mantém o patamar firme (incluindo os abrigos do poço).
@export var give_way := 0.0
var _collision: CollisionShape2D
var _player: Player
var _age := -1.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var foot := _player.global_position-global_position
	var above := foot.x > -6 and foot.x < width+6
	if _age < 0:
		if above and absf(foot.y)<1.2 and _player.is_on_floor():
			_age = 0
			Audio.play(&"reel_stop",global_position,0)
		return
	var before := _age
	_age += delta
	if before < give_way and _age >= give_way:
		_collision.disabled = true
		Audio.play(&"block_break",global_position,0)
	var progress := (_age-give_way)/DROP
	modulate.a = 1.0-progress if progress > 0 and progress < 1.0 else 1.0
	if _age >= give_way+REBUILD and above and foot.y > 0 and foot.y < _player.form.body_size.y+8:
		_age = give_way+REBUILD-0.01
	if _age >= give_way+REBUILD+RETURN:
		_collision.disabled = false
		_age = -1
	queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_physics_process(thin and give_way > 0)
	if thin:
		# Na subida o jogador atravessa a viga de baixo para cima.
		z_index = -1
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
		var body := StaticBody2D.new()
		body.collision_layer = 256
		body.collision_mask = 0
		var collision := CollisionShape2D.new()
		_collision = collision
		var rect := RectangleShape2D.new()
		rect.size = Vector2(width, 7)
		collision.shape = rect
		collision.position = rect.size * 0.5
		collision.one_way_collision = true
		collision.one_way_collision_margin = 2.0
		body.add_child(collision)
		add_child(body)


func _draw() -> void:
	if _age >= 0:
		var t := clampf(_age/give_way,0,1)
		var fall := maxf(0,(_age-give_way)/DROP)
		if fall >= 1.0:
			if _age < give_way+REBUILD:
				return
			var slide := smoothstep(0,RETURN,_age-give_way-REBUILD)
			draw_set_transform(Vector2(width*(1-slide)*0.5,0),0,Vector2(slide,1))
		else:
			for i in 9:
				var f := fmod(_age*2.1+i/9.0,1.0)
				var p := Vector2((i*19)%width+4*sin(i*13+f),12+f*f*34)
				draw_circle(p,1+t,Color(0.94,0.79,0.6,(1-f)*0.75))
			draw_set_transform(Vector2(0,t*1.5*sin(_age*48)+fall*fall*58),0.035*t*sin(_age*27)+fall*0.21)
	var h := 13 if thin else 32
	draw_rect(Rect2(0,0,width,h), DARK)
	var count := maxi(1, roundi(width/152.0))
	var length := float(width)/count
	for i in count:
		draw_texture_rect_region(BEAM, Rect2(i*length,1,length,h-1), Rect2(14,266,612,106))
	draw_rect(Rect2(0,0,width,1),LIGHT)
	draw_rect(Rect2(0,1,width,1),GOLD)
	if thin and give_way == 0:
		draw_rect(Rect2(2,h-3,width-4,2),AQUA)
		for end: int in [6,width-6]:
			draw_circle(Vector2(end,7),3,DARK)
			draw_circle(Vector2(end,7),2,LIGHT)
	if give_way > 0:
		var split := 3.0+6.0*clampf(_age/give_way,0,1)
		for x in [width*0.22,width*0.72]:
			draw_polyline(PackedVector2Array([Vector2(x,0), Vector2(x+3,split*0.5),
				Vector2(x+1,split)]),DARK,1.6)
	if level > 0:
		var x := width*0.5
		draw_rect(Rect2(x-18,6,36,22),DARK)
		draw_rect(Rect2(x-16,7,32,19),GOLD,false,1)
		draw_string(ThemeDB.fallback_font,Vector2(x-15,21),"%02d" % level,
			HORIZONTAL_ALIGNMENT_CENTER,30,13,LIGHT)
