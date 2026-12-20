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

func _build_route() -> void:
	# O salto da Base cobre cerca de 94 px no plano. Deixe pista nas duas pontas.
	for x in [264,892,1412,1944,2592]:
		var drums := Sprite2D.new()
		drums.texture = BARRELS
		drums.position = Vector2(x,341)
		drums.z_index = -1
		drums.modulate = Color(1.8,.58,.42)
		add_child(drums)
		_burn(Vector2(x,331),false)
	$Decor/Car3.position.x = 2570
	for car in [$Decor/Car1,$Decor/Car2,$Decor/Car3]:
		car.z_index = -3
		_burn(car.position+Vector2(-32,-24),true)
	# Passagem sobre a cratera e uma rota alta até a primeira torre.
	for foot in [Vector2(616,352),Vector2(720,416),Vector2(992,320),Vector2(2496,352)]:
		_cargo(foot)
	$Decor/Barricade1.position.x = 788
	$Decor/SignDanger1.position = Vector2(560,352)

	$Decor/StreetLamp2.position.x = 546
	# Os cabos ficam atrás dos prédios mais próximos.
	var lines := Node2D.new()
	lines.z_index = -7
	lines.draw.connect(_cables.bind(lines))
	add_child(lines)
	for bridge in [Vector2(352,320), Vector2(1088,304), Vector2(1264,256),
			Vector2(1520,272),Vector2(1664,320),Vector2(1728,240),Vector2(2032,288),
			Vector2(2144,224),Vector2(2752,320),Vector2(2944,272)]:
		_mark_edge($Ground,bridge)

func _burn(at: Vector2, background: bool) -> void:
	var fire := BURN.new()
	fire.position = at
	fire.hero = player
	fire.charge = background
	fire.name = ("Wreck" if background else "Fire")+str(int(at.x))
	fire.z_index = -2 if background else -1
	fire.glow = _light(fire,Vector2(0,-14),Color("ff6818"),156.)
	add_child(fire)

func _cargo(foot: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "Cargo"+str(int(foot.x))
	body.position = foot-Vector2(0,17)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(96 if foot.x == 720 else 64,34)
	shape.shape = rect
	body.add_child(shape)
	var box := Sprite2D.new()
	box.texture = CARGO
	box.scale.x = rect.size.x/64.
	body.add_child(box)
	_mark_edge(box,Vector2(-32,-17))
	add_child(body)


func _mark_edge(surface: Node2D, edge: Vector2) -> void:
	var strip := Sprite2D.new()
	strip.texture = preload("res://assets/sprites/props/airbase_hazard.png")
	strip.position = edge + Vector2(10,6)
	surface.add_child(strip)
	_light(surface,edge+Vector2(4,1),Color("65edff"),21.)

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
