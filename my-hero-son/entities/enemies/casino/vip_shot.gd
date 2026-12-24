extends HitboxComponent

var velocity: Vector2
var laser := false
var heart := false
var distance := 0.0

func _ready() -> void:
	super._ready()
	collision_layer = 16
	collision_mask = 32
	z_index = 2
	var area := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	area.shape = shape
	add_child(area)
	hit_landed.connect(func(_target: HurtboxComponent): queue_free())

func _physics_process(delta: float) -> void:
	var motion := velocity * delta
	distance += motion.length()
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + motion, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if distance > 370 or (not hit.is_empty() and not _passes_shelf(hit)):
		queue_free()
		return
	super._physics_process(delta)
	position += motion
	queue_redraw()

func _passes_shelf(hit: Dictionary) -> bool:
	# Só as cartas de copas atravessam os apoios finos da varanda.
	if not heart or not hit.collider is TileMapLayer:
		return false
	var layer := hit.collider as TileMapLayer
	# O Godot agrupa colisões de vários tiles no mesmo corpo.
	var inside: Vector2 = hit.position - hit.normal * 0.5
	var tile := layer.get_cell_tile_data(layer.local_to_map(layer.to_local(inside)))
	return tile != null and tile.get_collision_polygons_count(0) > 0 and tile.is_collision_polygon_one_way(0, 0)

func _draw() -> void:
	draw_line(-velocity.normalized()*18, Vector2.ZERO, Color("ef425ca8"), 3)
	if laser:
		draw_circle(Vector2.ZERO, 6, Color("ff425c"))
		draw_circle(Vector2.ZERO, 3.5, Color("fff2ae"))
	else:
		draw_set_transform(Vector2.ZERO, distance * 0.055)
		draw_rect(Rect2(-8,-6,16,12), Color("421126"))
		draw_rect(Rect2(-7,-5,14,10), Color("fff4d7"))
		if heart:
			for side in [-1,1]:
				draw_circle(Vector2(side*1.6,-1),2.2,Color("cb163a"))
			draw_colored_polygon([Vector2(-3.8,-1),Vector2(3.8,-1),Vector2(0,3.8)],Color("cb163a"))
			return
		draw_colored_polygon([Vector2(-4,0),Vector2(0,-4),Vector2(4,0),Vector2(0,4)],Color("ce163a"))
