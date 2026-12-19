extends Node3D
## O eixo X de cada acessório segue a direção do pulso.
var gun := Node3D.new()
var blade := Node3D.new()
var muzzle := Vector3.ZERO
var edge := Vector3.ZERO
var tip := Vector3.ZERO
var _trail: MeshInstance3D
var _samples: Array[Vector3] = []

func _ready():
	add_child(gun)
	add_child(blade)
	gun.name = "Canhao"
	blade.name = "Lamina"
	# Camisa do punho, anéis de contenção, trilhos e lente, em camadas.
	_sleeve(gun, [[-.11,.08],[-.074,.134],[.09,.144],[.21,.113]],"192038")
	_sleeve(gun, [[-.081,.124],[-.05,.149],[-.02,.15],[.006,.134]],"9aaac3")
	_sleeve(gun, [[-.022,.148],[-.008,.149]],"fa1936",true)
	_sleeve(gun, [[.026,.136],[.055,.16],[.15,.159],[.193,.131]],"8293ae")
	_sleeve(gun, [[.146,.161],[.157,.157],[.164,.152]],"c5d5ed")
	_sleeve(gun, [[.186,.131],[.222,.133],[.227,.12]],"273044")
	_sleeve(gun, [[.225,.123],[.245,.115],[.245,.067]],"c2cddd")
	_sleeve(gun, [[.245,.093],[.257,.091],[.257,.075]],"ff2643",true)
	_sleeve(gun, [[.253,.076],[.256,.074],[.256,.001]],"321627",true)
	_sleeve(gun, [[.257,.051],[.26,.043],[.26,.001]],"fffadd",true)
	for i in 6:
		var rail := _sleeve(gun, [[-.034,.013],[.043,.024],[.171,.015]],"39415a")
		rail.position = Vector3(0,.146,0).rotated(Vector3.RIGHT, i*TAU/6)
	# Nervura clara e dois gumes luminosos, com ponta afilada.
	_sleeve(blade, [[0,.049],[.075,.08],[.18,.072],[1.31,.054],[1.56,.002]],"ff0f32",true,4)
	for side in [-1,1]:
		var core := _sleeve(blade, [[0,.051],[.085,.09],[1.30,.060],[1.52,.002]],"fff6db",true,8)
		core.scale.y = .403
		core.position.z = .004*side
		for ring in range(3):
			var r = .072 + ring*.018
			var glow = _sleeve(blade, [[0,r*.66],[.09,r],[1.35,r*.75],[1.59,.001]],"ff2640",true,8)
			var mat = glow.material_override
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
			mat.albedo_color=Color(1,.012,.08,.13)
	# Rastro curto entre as últimas posições da espada.
	_trail=MeshInstance3D.new()
	add_child(_trail)
	_trail.top_level=true
	_trail.global_transform=Transform3D.IDENTITY
	var paint=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	paint.vertex_color_use_as_albedo=true
	_trail.material_override=paint
	_trail.mesh=ImmediateMesh.new()

func _sleeve(parent, profile, color, neon=false, sides=12) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(1,profile.size()):
		for i in sides:
			for delta in [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(0,0), Vector2i(1,1), Vector2i(0,1)]:
				var p=profile[j-1+delta.x]
				var a=(i+delta.y)*TAU/sides
				st.add_vertex(Vector3(p[0],cos(a)*p[1],sin(a)*p[1]))
	st.generate_normals()
	var obj=MeshInstance3D.new()
	obj.mesh=st.commit()
	parent.add_child(obj)
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.metallic=.43
	m.roughness=.41
	if neon: m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	obj.material_override=m
	return obj

func place(wrist: Vector3, axis: Vector3, up: Vector3, deploy: float, reach: float):
	var side=axis.cross(up).normalized()
	var frame=Basis(axis,side.cross(axis),side)
	gun.visible=deploy>.02
	gun.transform=Transform3D(frame.scaled_local(Vector3(maxf(.01,deploy),1.,1.)),wrist)
	blade.visible=reach>.02
	blade.transform=Transform3D(frame.scaled_local(Vector3(maxf(.01,reach),1.,1.)),wrist+frame.y*.105-axis*.083)
	muzzle=gun.to_global(Vector3(.26,0,0))
	edge=blade.global_position
	tip=blade.to_global(Vector3(1.56,0,0))
	_ribbon(reach)

func _ribbon(reach):
	var im: ImmediateMesh=_trail.mesh
	im.clear_surfaces()
	if reach<.12:
		_samples.clear()
		return
	_samples.push_front(tip)
	_samples.push_front(edge)
	if _samples.size()>12: _samples.resize(12)
	if _samples.size()<4: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(0,_samples.size(),2):
		var alpha=1.-float(i)/_samples.size()
		im.surface_set_color(Color(1,0,0,0))
		im.surface_add_vertex(_samples[i])
		im.surface_set_color(Color(1,.1,.16,alpha*.41))
		im.surface_add_vertex(_samples[i+1])
	im.surface_end()
