extends SceneTree

# Recria o atlas a partir da malha local. Execute com a GPU e o renderizador
# Compatibility, passando o caminho absoluto de um PNG novo depois de --.
const SOURCE := "seguranca.glb"
const CELL := Vector2i(480, 288)
const CROP := Rect2i(16, 104, 480, 288)


func _initialize() -> void:
	_render.call_deferred()


func _studio() -> SubViewport:
	var v=SubViewport.new()
	v.size=Vector2i(1024,1024)
	v.transparent_bg=true
	v.msaa_3d=Viewport.MSAA_4X
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=3.72
	cam.position=Vector3(.005,0,5)
	v.add_child(cam)
	var env=Environment.new()
	var sky=Sky.new()
	var sky_material=ProceduralSkyMaterial.new()
	sky_material.sky_top_color=Color("428ec4")
	sky_material.sky_horizon_color=Color("ffe6ad")
	sky_material.ground_horizon_color=Color("b6ddd9")
	sky_material.ground_bottom_color=Color("203749")
	sky_material.sky_curve=0.46
	sky_material.ground_curve=0.36
	sky_material.energy_multiplier=.36
	sky.sky_material=sky_material
	env.sky=sky
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e4effe")
	env.ambient_light_energy=.58
	cam.environment=env
	for p in [[-44,-32,"ffdfaf",1.84],[-14,55,"b6e6ff",.85],[-27,150,"7afff0",2.48],[21,-131,"ffad60",1.1]]:
		var l=DirectionalLight3D.new()
		l.light_color=Color(p[2])
		l.light_energy=p[3]
		if p[0]==-44:
			l.shadow_enabled=true
			l.shadow_opacity=.60
			l.directional_shadow_max_distance=8.5
			l.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			l.shadow_bias=.04
			l.shadow_normal_bias=1.1
		v.add_child(l)
		l.rotation_degrees=Vector3(p[0],p[1],0)
	return v


func _finish() -> SubViewport:
	var v=SubViewport.new()
	v.size=Vector2i(512,512)
	v.transparent_bg=true
	v.disable_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var spr=Sprite2D.new()
	spr.centered=false
	spr.scale=Vector2(.5,.5)
	spr.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.material=_material("acabamento.gdshader")
	v.add_child(spr)
	return v


func _material(file: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join(file))
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _poses() -> Array:
	var steps=[]
	for i in 24:
		var phase=i/12.0
		var t=fmod(phase,1.0)
		var lift=sin(t*PI)
		var a=1. if i<12 else -1.
		var sw=a*cos(t*PI)
		var step=a*(1.-2.*t)
		var heel=.083*pow(lift,1.5)
		steps.append([-6+sw*35, -49-12*sw, -25-5*sw,.037*lift-.02*sin(t*TAU),-.08-.40*sw,-.11+.15*sw,.26*sw,-.055+.045*sin(t*TAU), .175*step+.239*sin(deg_to_rad(6-sw*35)),heel if i>=12 else 0.,heel if i<12 else 0.,.016*lift])
	# Quadro, quadril, peito, cabeça, altura, ombro, cotovelo, escudo,
	# inclinação, passo, elevação dos dois pés e avanço do tronco.
	var keys=[
		[24, -50,-62,-31,0., 0.,0.,0.,0.,0.,0.,0.,0.],
		[28, -54,-78,-28,-.035,-.38,.05,.31,-.03,0.,0.,0.,-.02],
		[34, -62,-112,-50,-.087,-.62,.04,.42,.15,0.,0.,0.,-.075],
		[37, -62,-118,-58,-.089,-.55,.02,.4,.16,0.,0.,0.,-.075],
		[39, -85,-140,-105,-.070,-.25,-.11,.18,.05,0.,.016,0.,-.055],
		[42,-180,-220,-248,-.034,.48,-.54,-.29,0.,0.,.085,0.,0.],
		[44,-270,-279,-307,.01,.86,-1.10,-.27,-.08,0.,.04,0.,.013],
		[46,-346,-330,-358,-.039,1.13,-1.56,-.43,-.13,0.,0.,.015,.069],
		[48,-378,-351,-368,-.059,1.17,-1.58,-.56,-.24,0.,0.,.02,.091],
		[51,-402,-395,-387,-.083,.96,-1.19,-.51,-.31,0.,0.,0.,.085],
		[54,-410,-443,-410,-.073,.28,-.45,-.43,-.32,0.,0.,0.,.058],
		[57,-410,-439,-414,-.06,-.24,-.11,-.26,-.32,0.,0.,0.,.046],
		[60,-410,-428,-397,-.042,-.38,-.15,-.18,-.22,0.,0.,0.,.025],
		[63,-410,-422,-391,0.,0.,0.,0.,0.,0.,0.,0.,0.]
	]
	for i in range(24,64):
		var k=1
		while keys[k][0]<i:k+=1
		var a=keys[k-1]
		var b=keys[k]
		var row=[]
		for j in range(1,13):row.append(lerpf(a[j],b[j],float(i-a[0])/(b[0]-a[0])))
		steps.append(row)
	return steps


func _render() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or args[0].get_extension()!="png" or FileAccess.file_exists(args[0]):
		push_error("Informe o caminho absoluto de um novo arquivo .png depois de --")
		quit(1)
		return
	var path = get_script().resource_path.get_base_dir().path_join(SOURCE)
	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	if doc.append_from_file(path, state)!=OK:
		push_error("Falha ao abrir " + path)
		quit(1)
		return
	var studio := _studio()
	var model := doc.generate_scene(state) as Node3D
	studio.add_child(model)
	var mesh := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var box := mesh.global_transform * mesh.get_aabb()
	model.scale = Vector3.ONE * (2.0 / box.size[box.size.max_axis_index()])
	model.position = -box.get_center() * model.scale
	var rig := _material("seguranca.gdshader")
	rig.set_shader_parameter("tex", mesh.get_active_material(0).albedo_texture)
	mesh.material_override = rig

	var finish := _finish()
	var sprite := finish.get_child(0) as Sprite2D
	var sheet := Image.create(CELL.x*8,CELL.y*8,false,Image.FORMAT_RGBA8)
	var steps := _poses()
	for i in steps.size():
		var f = steps[i]
		rig.set_shader_parameter("stance",Vector4(deg_to_rad(f[0]),deg_to_rad(f[1]),deg_to_rad(f[2]),f[3]))
		rig.set_shader_parameter("arms",Vector4(f[4],f[5],f[6],f[7]))
		rig.set_shader_parameter("feet",Vector4(f[8],f[9],f[10],f[11]))
		await process_frame
		await RenderingServer.frame_post_draw
		var raw := studio.get_texture().get_image()
		raw.convert(Image.FORMAT_RGBA8)
		raw.fix_alpha_edges()
		raw.generate_mipmaps()
		sprite.texture = ImageTexture.create_from_image(raw)
		await process_frame
		await RenderingServer.frame_post_draw
		var im := finish.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		var bounds := im.get_used_rect()
		if not bounds.has_area() or not CROP.grow(-1).encloses(bounds):
			push_error("Quadro vazio ou cortado em %d" % i)
			quit(1)
			return
		sheet.blit_rect(im, CROP, Vector2i(i%8, floori(i/8.0))*CELL)
	var result := sheet.save_png(args[0])
	if result != OK:
		push_error(error_string(result))
	else:
		print("Atlas gerado com %d poses em %s" % [steps.size(), args[0]])
	quit(result)
