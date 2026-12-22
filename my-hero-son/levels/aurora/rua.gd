extends Room

func get_start_camera_limits() -> Rect2i:
	var limits := super.get_start_camera_limits()
	if TABLET.enabled():
		# O apoio mais baixo da cratera termina em y = 416, 64 px abaixo da rua.
		limits.end.y = 416
	return limits


func _ready() -> void:
	super()
	$FarCity.repeat_size.x = 848
	$FarCity/Sprite2D.texture = preload("res://assets/backgrounds/aurora.png")
	$FarCity/Sprite2D.position = Vector2(-84, -15)
	var sky: Sprite2D = $FarCity/Sprite2D
	var top: Sprite2D = sky.duplicate()
	top.flip_v = true
	top.position.y -= sky.texture.get_height()
	$FarCity.add_child(top)
	$MidRuins.modulate = Color(.63,.80,1.,.95)
	$MidRuins/Sprite2D.position.y = 190
	$NearBuildings.modulate = Color(.75,.87,1.)
	$Decor.modulate = Color(.87,.95,1.)
	$Ground.modulate = Color(.69,.81,1.)
	$GroundShade.modulate.a = .55
	for obj in $Decor.get_children():
		if obj.name.begins_with("StreetLamp"):
			_light(obj,Vector2(10,-68),Color("88edff"),89.)
			_light(obj,Vector2(11,-67),Color("dcffff"),9.)
	for shop in $NearBuildings.get_children():
		_light(shop,Vector2(0,-86),Color("ff8635"),114.)
	_build_route()
	_surface()
	var rain := Node2D.new()
	rain.set_script(preload("chuva.gd"))
	rain.z_index = 6
	add_child(rain)

func _light(parent_node: Node, at: Vector2, tint: Color, diameter: float) -> Sprite2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.,.13,.46,1.])
	grad.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.47),Color(1,1,1,.105),Color.TRANSPARENT])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5,.5)
	tex.fill_to = Vector2(1.,.5)
	var halo := Sprite2D.new()
	halo.texture = tex
	halo.modulate = tint
	halo.position = at
	halo.scale = Vector2.ONE * diameter/tex.width
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = add
	parent_node.add_child(halo)
	return halo

func _surface() -> void:
	var road := ColorRect.new()
	road.position = Vector2(0,354)
	road.size = Vector2(3200,94)
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	road.z_index = 2
	var mat := ShaderMaterial.new()
	mat.shader = preload("asfalto.gdshader")
	road.material = mat
	add_child(road)

const BURN := preload("incendio.gd")
const BARRELS := preload("res://assets/sprites/props/airbase_barrels.png")
const CARGO := preload("res://assets/sprites/props/airbase_container.png")

# Pés dos tambores. O terceiro fogo fica sobre o patamar de concreto.
const FIRES := [Vector2(240,352), Vector2(888,352), Vector2(1744,320),
		Vector2(1968,352), Vector2(2640,352)]

func _build_route() -> void:
	for foot in FIRES:
		var drums := Sprite2D.new()
		drums.texture = BARRELS
		drums.position = foot - Vector2(0,11)
		drums.z_index = -1
		drums.modulate = Color(1.8,.58,.42)
		add_child(drums)
		_burn(foot - Vector2(0,21),false)
	for car in [$Decor/Car1,$Decor/Car3]:
		car.z_index = -3
		car.modulate = Color(.64,.72,.87)
		_burn(car.position+Vector2(-32,-24),true)
	# Um apoio no fundo da cratera e degraus para alcançar as vigas.
	for foot in [Vector2(616,352), Vector2(720,416),
			Vector2(1632,352), Vector2(2224,352), Vector2(2496,352)]:
		_cargo(foot)
	for barrier in [$Decor/Barricade1,$Decor/Barricade2,$Decor/Barricade3]:
		var size: Vector2 = barrier.texture.get_size()
		_solid(barrier.name,barrier.position,size)
		_mark_landing(barrier, barrier.offset, size.x)

	_mark_wall($Ground/Viaduct)
	# Os cabos ficam atrás dos prédios mais próximos.
	var lines := Node2D.new()
	lines.z_index = -7
	lines.draw.connect(_cables.bind(lines))
	add_child(lines)
	# A largura marcada acompanha a parte transitável de cada viga.
	for bridge in [Vector3(1120,224,192), Vector3(1472,272,80),
			Vector3(1616,208,80), Vector3(1744,176,80), Vector3(1888,176,80),
			Vector3(2032,256,64), Vector3(2144,208,128), Vector3(2944,272,64)]:
		_mark_landing($Ground, Vector2(bridge.x,bridge.y), bridge.z)

# Setas sobem em sequência nas duas faces. A borda contínua indica o pouso.
func _mark_wall(deck: Sprite2D) -> void:
	const RAIL_WIDTH := 17
	for x: int in [RAIL_WIDTH, deck.texture.get_width() - RAIL_WIDTH]:
		_light(deck, Vector2(x, 92), Color("147fba"), 74.)
		for i in 3:
			var arrow := Line2D.new()
			arrow.position = Vector2(x, 107 - 15*i)
			arrow.points = PackedVector2Array([Vector2(-8,4), Vector2(0,-3), Vector2(8,4)])
			arrow.width = 4.
			arrow.default_color = Color("80faff")
			arrow.modulate.a = .5
			deck.add_child(arrow)
			var pulse := arrow.create_tween().set_loops()
			pulse.tween_property(arrow, "modulate:a", 1., .14).set_delay(i*.14)
			pulse.tween_property(arrow, "modulate:a", .5, .4)
			pulse.tween_interval(.72 - i*.14)
	_light(deck, Vector2(96, 56), Color("ff8645"), 65.)


func _burn(at: Vector2, background: bool) -> void:
	var fire := BURN.new()
	fire.position = at
	fire.hero = player
	fire.charge = background
	fire.name = ("Wreck" if background else "Fire")+str(int(at.x))
	fire.z_index = -2 if background else -1
	fire.glow = _light(fire,Vector2(0,-14),Color("ff6818"),156.)
	if background:
		fire.modulate = Color(.82,.82,.94,.68)
	add_child(fire)

func _solid(id: StringName, foot: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = id
	body.position = foot - Vector2(0,size.y*.5)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)
	return body


func _cargo(foot: Vector2) -> void:
	var size := Vector2(96 if foot.x == 720 else 64,32 if foot.x == 1632 else 34)
	var body := _solid("Cargo"+str(int(foot.x)),foot,size)
	var box := Sprite2D.new()
	box.texture = CARGO
	box.scale = size / Vector2(CARGO.get_size())
	body.add_child(box)
	_mark_landing(body, -size*.5, size.x)


# Pontas frias e filete contínuo nos pousos. As chamas usam traços diagonais.
func _mark_landing(surface: Node2D, edge: Vector2, width: float) -> void:
	var rim := Line2D.new()
	rim.width = 2.0
	rim.default_color = Color("53cef6")
	rim.points = PackedVector2Array([edge+Vector2(2,5), edge+Vector2(5,2),
			edge+Vector2(width-5,2), edge+Vector2(width-2,5)])
	surface.add_child(rim)
	for dx in [5., width-5.]:
		_light(surface, edge+Vector2(dx,2), Color("6feeff"), 23.)
		_light(surface, edge+Vector2(dx,2), Color.WHITE, 7.)

func _cables(layer: Node2D) -> void:
	for span in [Vector3(-50,323,158),Vector3(826,1230,154),Vector3(1708,2056,163),Vector3(2450,2890,136)]:
		for end in [Vector2(span.x,span.z),Vector2(span.y,span.z+59)]:
			layer.draw_rect(Rect2(end-Vector2(3,9),Vector2(7,361-end.y)),Color("101530"))
			layer.draw_rect(Rect2(end-Vector2(1,9),Vector2(2,361-end.y)),Color("283157"))
			layer.draw_rect(Rect2(end-Vector2(9,4),Vector2(18,4)),Color("161835"))
			layer.draw_rect(Rect2(end-Vector2(2,11),Vector2(4,2)),Color("ff8145"))
		for wire in 3:
			var path := PackedVector2Array()
			for k in 65:
				var u := k/64.
				path.append(Vector2(lerpf(span.x,span.y,u),span.z+u*59.+u*(1.-u)*(116+wire*34)).round())
			layer.draw_polyline(path,Color("101531"),2. if wire==0 else 1.)
			if wire==2:
				for j in [18,19,47]:
					var top := path[j]
					layer.draw_line(top,top+Vector2(0,9),Color("191534"),2.)
					layer.draw_rect(Rect2(top+Vector2(-2,8),Vector2(5,3)),Color("fe6945"))
