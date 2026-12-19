extends Room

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
	_surface()
	var rain := Node2D.new()
	rain.set_script(preload("chuva.gd"))
	rain.z_index = 6
	add_child(rain)

func _light(parent_node: Node, at: Vector2, tint: Color, diameter: float) -> void:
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
