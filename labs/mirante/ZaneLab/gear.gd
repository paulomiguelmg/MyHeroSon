extends Node3D
## O eixo X de cada acessório segue a direção do pulso.
var gun := Node3D.new()
var hilt := Node3D.new()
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
	# Origem no centro da palma. O emissor e o pomo ficam fora da luva.
	add_child(hilt)
	hilt.name="Empunhadura"
	_sleeve(hilt,[[-.32,.046],[.218,.052]],"673508")
	for j in 6:
		var x=-.32+j*.089
		_sleeve(hilt,[[x,.046],[x+.011,.057],[x+.078,.057],[x+.086,.047]],"ffb72c")
	# Quatro dedos da luva envolvem a seção central do cabo.
	for finger in 4:
		var x=.056-finger*.046
		var r=.094-finger*.003
		var knuckle=_sleeve(hilt,[[x-.023,r-.013],[x-.016,r],[x+.015,r],[x+.023,r-.013]],"202335",false,10)
		knuckle.position.y=.008
		var pad=_sleeve(hilt,[[x-.018,.015],[x-.012,.022],[x+.011,.022],[x+.017,.014]],"5c647b",false,8)
		pad.position=Vector3(0,.045,r-.019)
	_sleeve(hilt,[[-.49,.002],[-.388,.061]],"ba1837")
	_sleeve(hilt,[[-.398,.057],[-.38,.085],[-.32,.085],[-.30,.064]],"e2edff")
	_sleeve(hilt,[[.158,.062],[.185,.125],[.25,.13],[.272,.106]],"ffd45c")
	_sleeve(hilt,[[.264,.107],[.28,.107],[.294,.077]],"2e7699")
	_sleeve(hilt,[[.285,.094],[.306,.094]],"bcffff",true)
	# A lâmina e o halo nascem no topo da guarda.
	_sleeve(blade,[[0,.069],[.10,.079],[1.18,.046],[1.59,.001]],"62edff",true)
	_sleeve(blade,[[0,.078],[.135,.085],[1.12,.052],[1.55,.001]],"efffff",true)
	for i in 9:
		var ray=_sleeve(blade,[[0,.033],[.11+.05*(i%3),.001]],"b8ffff",true,6)
		ray.transform=Transform3D(Basis(Vector3.RIGHT,TAU*i/9.)*Basis(Vector3.BACK,.84),Vector3.ZERO)
	var halo=MeshInstance3D.new()
	halo.mesh=QuadMesh.new()
	halo.mesh.size=Vector2(2.18,.9)
	halo.position=Vector3(.76,0,.012)
	var aura=ShaderMaterial.new()
	aura.shader=preload("res://sabre.gdshader")
	halo.material_override=aura
	blade.add_child(halo)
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
	if parent==hilt and not neon:
		m.emission_enabled=true
		m.emission=Color(color)
		m.emission_energy_multiplier=.54
		m.metallic=.24
	if neon: m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	obj.material_override=m
	return obj

func place(wrist: Vector3, axis: Vector3, up: Vector3, deploy: float, reach: float,
		grip: Vector3, angle: float, facing: float, weight: float):
	var side=axis.cross(up).normalized()
	var frame=Basis(axis,side.cross(axis),side)
	gun.visible=deploy>.02
	gun.transform=Transform3D(frame.scaled_local(Vector3(maxf(.01,deploy),1.,1.)),wrist)
	muzzle=gun.to_global(Vector3(.26,0,0))
	var direction=Vector3(facing*cos(angle),sin(angle),0.)
	var sword=Basis(direction,Vector3(-facing*sin(angle),cos(angle),0.),Vector3.BACK*facing)
	hilt.visible=weight>.06
	hilt.transform=Transform3D(sword,grip)
	blade.visible=reach>.02
	blade.transform=Transform3D(sword.scaled_local(Vector3(maxf(.01,reach),1.,1.)),grip+direction*.294)
	edge=blade.global_position
	tip=blade.to_global(Vector3(1.59,0,0))
	_ribbon(reach)

func _ribbon(reach):
	var im: ImmediateMesh=_trail.mesh
	im.clear_surfaces()
	if reach<.69:
		_samples.clear()
		return
	_samples.push_front(tip)
	_samples.push_front(edge)
	if _samples.size()>14: _samples.resize(14)
	if _samples.size()<4: return
	# Dois gradientes e uma borda fina seguem o arco percorrido pelo gume.
	for band in 3:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in range(0,_samples.size(),2):
			var fade=1.-float(i)/_samples.size()
			var start=_samples[i]
			var end=_samples[i+1]
			var crescent=sin(PI*fade)
			var radii=[.28+.53*(1.-fade),.91-.32*crescent,.97,1.]
			var colors=[Color(0,.45,1,0),Color(.17,.84,1,.58*fade),Color(.72,1,1,.96*fade),Color(.1,.71,1,.13*fade)]
			for j in [band,band+1]:
				im.surface_set_color(colors[j])
				im.surface_add_vertex(start.lerp(end,radii[j]))
		im.surface_end()
