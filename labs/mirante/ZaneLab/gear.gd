extends Node3D
## O eixo X de cada acessório segue a direção do pulso.
var gun := Node3D.new()
var hilt := Node3D.new()
var blade := Node3D.new()
var muzzle := Vector3.ZERO
var edge := Vector3.ZERO
var tip := Vector3.ZERO
var _trail: MeshInstance3D
const EMITTER := .224
const BLADE_LENGTH := 1.884-EMITTER # Mantém o alcance total a partir da palma.
const TRAIL_TIME := .122
var _path: Array[Vector3] = []
var _times: Array[float] = []
var _stage := 0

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
	# A luva ocupa 0,184. Deixar uma faixa de ouro de cada lado dos dedos.
	_sleeve(hilt,[[-.156,.038],[.156,.038]],"673508")
	for j in 5:
		var x=-.155+j*.062
		_sleeve(hilt,[[x,.038],[x+.007,.046],[x+.052,.046],[x+.06,.038]],"ffb72c")
	# Quatro dedos da luva envolvem a seção central do cabo.
	for finger in 4:
		var x=.069-finger*.046
		var r=.094-finger*.003
		var knuckle=_sleeve(hilt,[[x-.023,r-.013],[x-.016,r],[x+.015,r],[x+.023,r-.013]],"202335",false,10)
		knuckle.position.y=.008
		var pad=_sleeve(hilt,[[x-.018,.015],[x-.012,.022],[x+.011,.022],[x+.017,.014]],"5c647b",false,8)
		pad.position=Vector3(0,.045,r-.019)
	_sleeve(hilt,[[-.249,.004],[-.196,.045]],"ba1837")
	_sleeve(hilt,[[-.203,.045],[-.192,.063],[-.155,.063],[-.144,.048]],"e2edff")
	_sleeve(hilt,[[.142,.048],[.161,.097],[.197,.102],[.207,.088]],"ffd45c")
	_sleeve(hilt,[[.204,.09],[.214,.09],[EMITTER,.074]],"2e7699")
	_sleeve(hilt,[[EMITTER-.008,.081],[EMITTER+.006,.081]],"bcffff",true)
	# A lâmina e o halo nascem no topo da guarda.
	_sleeve(blade,[[0,.072],[.10,.078],[1.18,.037],[1.59,.001]],"62edff",true)
	_sleeve(blade,[[0,.078],[.135,.085],[1.12,.051],[1.47,.018],[1.59,.001]],"efffff",true)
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
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://rastro.gdshader")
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
		grip: Vector3, angle: float, facing: float, weight: float, stage: int, elapsed: float, bank: float, airborne: bool):
	var side=axis.cross(up).normalized()
	var frame=Basis(axis,side.cross(axis),side)
	gun.visible=deploy>.02
	gun.transform=Transform3D(frame.scaled_local(Vector3(maxf(.01,deploy),1.,1.)),wrist)
	muzzle=gun.to_global(Vector3(.26,0,0))
	var direction=Vector3(facing*cos(angle),sin(angle),0.)
	var sword=Basis(direction,Vector3(-facing*sin(angle),cos(angle),0.),Vector3.BACK*facing)
	sword=Basis(Vector3.RIGHT,-bank)*sword
	direction=sword.x
	hilt.visible=weight>.06
	hilt.transform=Transform3D(sword,grip)
	blade.visible=reach>.02
	blade.transform=Transform3D(sword.scaled_local(Vector3(maxf(.01,reach)*BLADE_LENGTH/1.59,1.,1.)),grip+direction*EMITTER)
	edge=blade.global_position
	tip=blade.to_global(Vector3(1.59,0,0))
	_ribbon(reach, stage, elapsed, airborne)

func _ribbon(reach:float, stage:int, elapsed:float, airborne:bool):
	var im: ImmediateMesh=_trail.mesh
	im.clear_surfaces()
	if stage!=_stage or reach<.65:
		_path.clear()
		_times.clear()
		_stage=stage
	if stage==0 or reach<.65: return
	if airborne:
		# O avanço retilíneo não varre área. Duas linhas convergem na ponta.
		var energy=smoothstep(.115,.183,elapsed)*(1.-smoothstep(.208,.338,elapsed))
		if energy<=0.: return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var normal=Vector3.BACK.cross(tip-edge).normalized()
		for i in 2:
			for side in [-1,1]:
				im.surface_set_color(Color(1,1,1,energy))
				im.surface_set_uv(Vector2(i,.5+.5*side))
				im.surface_add_vertex(tip.lerp(edge,i)+normal*side*.48)
		im.surface_end()
		return
	# Amostras em coordenadas de mundo. Parar de emitir na recuperação.
	if elapsed>=[0.,.091,.046,.118][stage] and elapsed<[0.,.264,.288,.302][stage]:
		_path.push_front(tip)
		_path.push_front(edge)
		_times.push_front(elapsed)
	while not _times.is_empty() and elapsed-_times.back()>TRAIL_TIME:
		_times.pop_back()
		_path.pop_back()
		_path.pop_back()
	if _times.size()<2: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for n in range((_times.size()-1)*4+1):
		var i=mini(n/4,_times.size()-2)
		var t=n*.25-i
		var age=(elapsed-lerpf(_times[i],_times[i+1],t))/TRAIL_TIME
		var start=_curve(i,t,0)
		var end=_curve(i,t,1)
		var taper=smoothstep(0.,.044,lerpf(_times[i],_times[i+1],t)-_times.back())
		for radius in [.14,1.10]:
			im.surface_set_color(Color(0,0,0,taper))
			im.surface_set_uv(Vector2(age,radius))
			im.surface_add_vertex(start.lerp(end,radius))
	im.surface_end()

func _curve(i:int,t:float,side:int) -> Vector3:
	var j=i*2+side
	return _path[j].cubic_interpolate(_path[j+2],_path[maxi(j-2,side)],
		_path[mini(j+4,_path.size()-2+side)],t)
