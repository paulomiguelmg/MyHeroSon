extends Room
## Laboratório isolado. As formas e a sala da campanha permanecem intactas.
const SHEET := 192
const SECONDS := {
	"idle": 1.795, "run": .48, "shoot_run": .48,
	"jump": .31, "fall": .30, "dash": .45, "hurt": .21,
	"shoot": .14, "shoot_air": .14, "shoot_wall": .14,
	"slash_1": 20./60., "slash_2": .30, "slash_3": .40, "slash_air": .367,
	"wall_jump": .22, "wall_slide": .32,
}

func _enter_tree() -> void:
	$FarCity.scroll_scale = Vector2(.13, .08)
	var forms: FormComponent = $Player/FormComponent
	var base: FormData = forms.forms[0].duplicate()
	forms.forms = forms.forms.duplicate()
	forms.forms[0] = base
	base.trail_color = Color(.19,.73,1.,.66)
	# O arco já está nos quadros do sabre. Só a parte à frente da luva acerta.
	base.melee_combo = []
	for hit: MeleeAttackData in $Player/Melee.ground_combo:
		var local_hit: MeleeAttackData = hit.duplicate()
		local_hit.effect_scene = null
		var front := hit.hitbox_offset.x + hit.hitbox_size.x * .5
		local_hit.hitbox_size.x = front - 8.
		local_hit.hitbox_offset.x = (front + 8.) * .5
		local_hit.duration = SECONDS[hit.animation]
		# O retorno por baixo da perna não pode produzir um novo acerto.
		match hit.animation:
			&"slash_1":
				local_hit.startup_time = .042
				local_hit.active_time = .105
			&"slash_2":
				local_hit.startup_time = .05
				local_hit.active_time = .10
			&"slash_3":
				local_hit.startup_time = .05
				local_hit.active_time = .125
		base.melee_combo.append(local_hit)
	base.sprite_frames = SpriteFrames.new()
	base.sprite_frames.remove_animation(&"default")
	for anim: String in SECONDS:
		var atlas: Texture2D = load("res://tests/aurora/%s.png" % anim)
		var count := atlas.get_width() / SHEET
		base.sprite_frames.add_animation(anim)
		base.sprite_frames.set_animation_speed(anim, count / float(SECONDS[anim]))
		base.sprite_frames.set_animation_loop(anim, anim in ["idle", "run", "shoot_run"])
		for i in count:
			var frame := AtlasTexture.new()
			frame.atlas = atlas
			frame.region = Rect2(SHEET * i, 0, SHEET, SHEET)
			base.sprite_frames.add_frame(anim, frame)
	base.muzzle_offsets = base.muzzle_offsets.duplicate()
	base.muzzle_offsets[&"shoot"] = Vector2(21,-33)
	base.muzzle_offsets[&"shoot_run"] = Vector2(26,-31)
	base.muzzle_offsets[&"shoot_air"] = Vector2(22,-32)
	base.muzzle_offsets[&"shoot_wall"] = Vector2(25,-30)

func _ready() -> void:
	super()
	$FarCity.repeat_size.x = 848
	$FarCity/Sprite2D.texture = preload("cidade.png")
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
