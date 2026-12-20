extends SceneTree
var v=SubViewport.new()
var m
var poses={"idle":18,"run":16,"jump":7,"fall":7,"dash":27,"shoot":3,"shoot_run":16,"shoot_air":3,"slash_1":24,"slash_2":22,"slash_3":24,"slash_air":22,"hurt":4,"wall_slide":2,"wall_jump":5,"shoot_wall":3}
func _initialize(): call_deferred("run")
func run():
	# Executar no Mirante 4cc5333 com uma pasta de saída absoluta e vazia.
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]) or not DirAccess.get_files_at(args[0]).is_empty():
		push_error("Informe uma pasta absoluta vazia depois de --")
		quit(1)
		return
	var output=args[0].trim_suffix("/") + "/"
	# Seis amostras por unidade da campanha. O acabamento gera quatro texels por unidade.
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("aurora_cel.gdshader"))
	var metadata := FileAccess.open(output+"poses.jsonl",FileAccess.WRITE)
	v.size=Vector2i(1152,1152)
	v.transparent_bg=true
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	for anim in poses:
		m=load("res://mirante.tscn").instantiate()
		v.add_child(m)
		m.set_physics_process(false)
		var body = m.rig.get_node("Skeleton3D/Corpo")
		var cel := ShaderMaterial.new()
		cel.shader = shader
		for uniform in ["pigment", "orm"]:
			cel.set_shader_parameter(uniform, body.material_override.get_shader_parameter(uniform))
		body.material_override = cel
		for child in m.get_children():
			if child!=m.player and child!=m.cam and child is Node3D: child.hide()
		m.hud.hide()
		m.jets.hide()
		m.bg.hide()
		m.player.position=Vector3.ZERO
		m.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		m.cam.size=192./27.
		m.cam.position=Vector3(0,32./27.,8.)
		m.cam.rotation=Vector3.ZERO
		var katana := _katana(m.gear.blade) if anim.begins_with("slash") else null
		var ground_cut: bool = anim in ["slash_1","slash_2","slash_3"]
		var opened: Mesh = body.mesh
		var closed: Mesh
		var closing: Mesh
		if ground_cut:
			closed = _glove(opened,1.)
			closing = _glove(opened,.66)
			# Tampar a cavidade do emissor visível ao virar o fio de lado.
			var gear = m.gear
			gear._sleeve(gear.hilt,[[gear.EMITTER-.006,.076],[gear.EMITTER-.005,0.]],"63d6fe",true)
			# Mirante 4cc5333. O miolo e o revestimento coincidiam na
			# borda dos anéis. Separar as superfícies para evitar cintilação.
			var core: Node3D = gear.hilt.get_child(0)
			core.scale = Vector3(1.,.94,.94)
			var rim: Node3D = gear.hilt.get_child(18)
			rim.position.x += .003
			rim.scale = Vector3(1.,1.03,1.03)
			# Os dedos pertencem à luva. Desativar os adornos do cabo.
			for idx in range(6,14):
				gear.hilt.get_child(idx).hide()
			var light := StandardMaterial3D.new()
			light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			light.vertex_color_use_as_albedo = true
			light.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.gear._trail.material_override = light
		var n=poses[anim]
		var jog=anim.contains("run")
		var shoot=anim.begins_with("shoot")
		if shoot: m.armed=1.
		if jog: m.speed_x=4.18
		for i in 30: m.animator.advance(1./60.,.07 if jog else 0.)
		var shoulder_path := PackedFloat32Array()
		var cut_path := PackedVector3Array()
		for i in n:
			var t=float(i)/n
			var dt=1./60.
			var support := 0.
			if anim=="idle": dt=TAU/3.5/n
			if jog: m.animator.step=t-.07/2.4
			if anim=="dash":
				m.dash=.3
				# Acelera a entrada e reserva seis poses para frear.
				var phase: float = float(i) / (n-1)
				m.animator.was_dash=true
				m.animator.dash_time=.217*(phase+.22*phase*phase)-dt
			if anim in ["jump","wall_jump","fall","shoot_air","wall_slide","shoot_wall"]:
				m.air=1.
				m.speed_y=9.*(1.-t) if anim.contains("jump") else -9.*(.25+.75*t)
				dt=.32/n
				if i==0 and not anim.contains("jump"):
					for j in 8: m.animator.advance(dt,0.)
			if anim=="hurt":
				m.speed_y=-4.
				m.air=.3
				m.animator.fly=.85
				m.rig.rotation.z=.25*(1.-t)
			if anim in ["wall_slide","shoot_wall"]: m.player.rotation.z=-.11
			if shoot and i==0: print(anim," muzzle ",m.gear.muzzle*27.)
			if anim.begins_with("slash"):
				var c=m.combo
				c.stage=3 if anim=="slash_air" else int(anim.right(1))
				c.airborne=anim=="slash_air"
				if c.airborne: m.air=1.
				if not c.airborne:
					support = _cut(c,i)
				else:
					m.animator.fly=1.
					c.elapsed=.20
					c._sample()
					_spin(c,i)
			m.animator.advance(dt,.07 if jog else 0.)
			if ground_cut:
				_stance(m.combo,i)
				# Medir antes da recuperação, inclusive no combo rápido.
				if i <= 12:
					shoulder_path.append(m.animator.poses.RArm.origin.x)
				if i == 12:
					shoulder_path.sort()
					assert((shoulder_path[-1]-shoulder_path[0])*27. > 20., "Pouco deslocamento do ombro: "+anim)
				# No último quadro a mão já soltou o cabo e volta ao repouso.
				if i<n-1:
					_arc(m.combo.stage,i,support)
				else:
					m.gear._trail.mesh.clear_surfaces()
				if _open_hand(anim,i):
					body.mesh = opened
				elif (anim=="slash_1" and i==1) or i==n-2:
					body.mesh = closing
				else:
					body.mesh = closed
			_carry(anim,i)
			if ground_cut and not _open_hand(anim,i):
				_check_grip(anim,i)
			if ground_cut and m.gear.blade.visible:
				var tip=m.gear.blade.to_global(Vector3(EDGE_END,0,0))
				assert(tip.y>0., "Ponta abaixo do chão em %s/%d" % [anim,i])
				if i>=(6 if m.combo.stage==1 else 3) and i<=9:
					cut_path.append(tip)
				if i==9:
					_check_cut(m.combo.stage,cut_path)
				if m.combo.reach>.999:
					assert(absf(tip.distance_to(m.gear.hilt.position)-1.884)<.001)
			if anim=="dash":
				_flight()
			elif anim=="slash_air":
				# Sem a fita do Mirante, o giro usa só o crescente em pixels.
				m.gear._trail.mesh.clear_surfaces()
				if i>=5 and i<=16:
					assert(is_equal_approx(m.gear.blade.basis.x.length()*EDGE_END,m.gear.BLADE_LENGTH), "Lâmina curta no giro")
				_tuck(i)
			var bow := 0.
			if katana and m.gear.blade.visible:
				bow = _present_edge(katana)
			await RenderingServer.frame_post_draw
			var im = v.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			var frame = anim+"_%02d"%i
			var box = im.get_used_rect().grow(8).intersection(Rect2i(Vector2i.ZERO, v.size))
			var info = {"name":frame, "x":box.position.x, "y":box.position.y}
			if anim=="dash":
				info.jets = []
				for side in ["L","R"]:
					var foot: Transform3D = m.animator.poses[side+"Foot"]
					var pos: Vector3 = foot*m.jets.SOLE
					info.jets.append([96.+27.*pos.x,128.-27.*pos.y,m.animator.rush])
			if anim.begins_with("slash") and m.gear.blade.visible:
				info.bow = bow
				info.blade = []
				for pos in [m.gear.blade.global_position,m.gear.blade.to_global(Vector3(EDGE_END,0,0))]:
					info.blade.append([96.+27.*pos.x,128.-27.*pos.y])
			if im.get_region(box).save_png(output+frame+".png") != OK:
				push_error("Falha ao gravar "+frame)
				quit(1)
				return
			metadata.store_line(JSON.stringify(info))
		print(anim, " ", n)
		m.queue_free()
		await process_frame
	metadata.close()
	quit()

# Validar a direção durante o contato. Ter três animações e dano correto
# não impede que o segundo golpe seja o primeiro reproduzido ao contrário.
func _check_cut(stage: int, path: PackedVector3Array):
	if stage==2:
		var bounds := AABB(path[0],Vector3.ZERO)
		for point in path:
			bounds = bounds.expand(point)
		assert(bounds.size.y*27.<6., "Corte horizontal saiu da linha da cintura")
		assert(bounds.size.x*27.>38., "Varredura curta")
		assert((path[0].z-path[-1].z)>3., "Faltou cruzar o corpo no segundo corte")
	else:
		# A lâmina do primeiro golpe termina de acender no quadro 6.
		assert((path[0].y-path[-1].y)*27.>31., "Faltou descer o corte")
		for i in range(1,path.size()):
			assert(path[i].y<path[i-1].y, "Inversão durante o corte")

# Medir como o jogador vê. Em 3D o comprimento se mantém mesmo quando
# a ponta vira para a câmera e o cabo parece dobrar em relação à manopla.
func _check_grip(anim: String, frame: int):
	var bones = m.animator.poses
	var fore: Vector3 = bones.RHand.origin - bones.RForearm.origin
	var axis: Vector3 = m.gear.hilt.basis.x
	var projected := Vector2(axis.x,axis.y)
	var label := "%s/%d" % [anim,frame]
	var mount: Transform3D = bones.RHand.affine_inverse()*m.gear.hilt.transform
	assert(mount.is_equal_approx(_hand_socket()),"Deslocamento do cabo na palma em "+label)
	var rest=m.animator.rest
	var neutral: Vector3 = bones.RHand.basis*(rest.RHand-rest.RForearm)
	assert(neutral.angle_to(fore)<deg_to_rad(32.),"Flexão excessiva do punho em "+label)
	for index in range(6,14):
		assert(not m.gear.hilt.get_child(index).visible,"Dedos duplicados sobre o cabo em "+label)
	assert(projected.x>0., "Lâmina invertida em "+label)
	var bend := Vector2(fore.x,fore.y).angle_to(Vector2(neutral.x,neutral.y))
	assert(absf(bend)<deg_to_rad(32.), "Quebra no punho em "+label)
	if m.combo.reach>.999:
		assert(projected.length()*m.gear.BLADE_LENGTH*27.>21., "Lâmina de perfil curto em "+label)

# Malha usada só na renderização da campanha. O eixo X continua ligando
# o emissor à ponta medida pelo combo. As cotas transversais são em px lógicos.
const EDGE_END := 1.59
const KISSAKI := .84
const BOW := 1.65
const TIP_HALF := 1.82

func _katana(blade: Node3D) -> MeshInstance3D:
	for child in blade.get_children():
		child.hide()
	var blade_face := MeshInstance3D.new()
	blade.add_child(blade_face)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade_face.material_override = mat
	return blade_face

func _present_edge(face: MeshInstance3D) -> float:
	# Girar apenas a face em torno da lâmina evita que o perfil desapareça
	# quando o punho gira em profundidade. O cabo e o alcance não se movem.
	var blade: Node3D = face.get_parent()
	var axis := blade.global_basis.x.normalized()
	var side := Vector3.BACK.cross(axis).normalized()
	var along := blade.global_basis.x
	face.global_basis = Basis(along, side, axis.cross(side))
	# Recolher a curvatura junto com a extensão, inclusive de frente para a câmera.
	var projected := Vector2(along.x, along.y).length() * EDGE_END * 27.
	var exposed := smoothstep(3., 36., projected)
	# Com a lâmina deitada, o arco do fio é visto de perfil.
	var profile := 1.
	if not m.combo.airborne:
		profile = absf(side.dot(blade.global_basis.y.normalized()))
	var bow := BOW * exposed * lerpf(.21,1.,profile)
	var width := lerpf(.74, 1., exposed)*lerpf(.85,1.,profile)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fio, núcleo, canal de luz e dorso escuro contra o branco do rastro.
	var bands := [0., .095, .21, .65, .80, .88, 1.]
	var colors := ["059be7","8affff","f4ffff","66faff","1bc9fb","114585"]
	for i in 50:
		var t := i / 50.
		for j in colors.size():
			surface.set_color(Color(colors[j]))
			for v: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),
					Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var u := t + v.x / 50.
				var half_width := lerpf(2.28, TIP_HALF, u)
				var spine := half_width - TIP_HALF*u - 4.*bow*u*(1.-u)
				var bevel := clampf((u-KISSAKI)/(1.-KISSAKI),0.,1.)
				var edge := spine - 2.*half_width*(1.-bevel)
				var y := lerpf(edge, spine, bands[j+v.y])
				surface.add_vertex(Vector3(u*EDGE_END, y*width/27., 0.))
	face.mesh = surface.commit()
	assert(face.global_position.distance_to(blade.global_position) < .001)
	assert(face.to_global(Vector3.RIGHT*EDGE_END).distance_to(blade.to_global(Vector3.RIGHT*EDGE_END)) < .001)
	return bow * width

# A projeção da ponta e a borda do rastro usam a mesma curva ortográfica.
const CENTER := Vector2(.414, 1.45)
const RADII := Vector2(2.248, 1.46)

# As duas guardas são compartilhadas pelos três cortes. O crescente pode
# ultrapassar a mão, mas a ponta para à frente do pé, sem inverter a pegada.
const HIGH := 1.31
const LOW := -.99

func _phase(stage: int, f: float) -> float:
	match stage:
		1: return lerpf(HIGH,LOW,smoothstep(3.7,10.7,f))
		2: return lerpf(LOW,0.,smoothstep(0.,3.,f))
		_: return lerpf(HIGH,LOW,smoothstep(2.75,11.4,f))

func _rim(angle: float) -> Vector2:
	return CENTER + RADII * Vector2.from_angle(angle) - Vector2(.21*sin(angle),.20*smoothstep(.42,HIGH,angle))

func _edge_axis(grip: Vector3, angle: float) -> Vector3:
	var xy := (_rim(angle)-Vector2(grip.x,grip.y))/1.884
	xy = xy.limit_length(1.)
	return Vector3(xy.x,xy.y,sqrt(maxf(0.,1.-xy.length_squared()))).normalized()

# O segundo corte atravessa o plano horizontal. A mão começa do lado
# da câmera e passa para o lado oposto. O ombro inicia o giro antes da ponta.
func _sweep_pose(f: float, shoulder: Vector3) -> Array[Vector3]:
	var cross_body := smoothstep(3.,9.,f)
	var yaw := lerpf(1.067,-.46,cross_body)
	var roll := lerpf(.025,-.018,cross_body)
	var edge := Vector3(cos(yaw)*cos(roll),sin(roll),sin(yaw)*cos(roll))
	var hand_yaw := yaw-.72
	var fore := Vector3(cos(hand_yaw),-.30-.052*sin(cross_body*PI)+.03*cross_body,sin(hand_yaw)).normalized()
	var a=m.animator
	var upper: float = a.rest.RArm.distance_to(a.rest.RForearm)
	var lower: float = a.rest.RForearm.distance_to(a.rest.RHand)
	var socket := _hand_socket()
	var lateral := edge.cross(Vector3.UP).normalized()
	var offset := Basis(edge,lateral,edge.cross(lateral))*socket.affine_inverse().origin
	var height := .942-.022*cross_body+offset.y
	var drop := clampf((height-shoulder.y-fore.y*lower)/upper,-.96,.96)
	var elbow_yaw := lerpf(2.42,-.72,smoothstep(2.,8.6,f))
	var elbow := Vector3(cos(elbow_yaw)*sqrt(1.-drop*drop),drop,sin(elbow_yaw)*sqrt(1.-drop*drop))
	return [shoulder+upper*elbow+lower*fore-offset,elbow,edge,fore]

func _arc(stage: int, f: float, support: float):
	var g=m.gear
	var angle := _phase(stage,f)
	var shoulder: Vector3 = m.animator.poses.RArm.origin
	var high := smoothstep(.42,HIGH,angle)
	var low := smoothstep(.10,-LOW,-angle)
	# O cotovelo desce na guarda alta. No impacto o braço abre e na
	# saída cede um pouco, mantendo a mão à frente do joelho.
	var line := _rim(angle)-Vector2(shoulder.x,shoulder.y)
	var direction := lerp_angle(line.angle()-.73,-.023,high)
	direction = lerp_angle(direction,-.88,low)
	var span := .533-.082*high-.063*low
	var reach := Vector3(cos(direction),sin(direction),.25+.32*low).normalized()
	var grip := shoulder+reach*span
	if stage==1 and f<4.:
		grip = g.hilt.position.lerp(grip,smoothstep(1.,4.,f))
	var pole := Vector3(reach.y,-reach.x,.54).lerp(Vector3(.0,.13,1.),low)
	var axis := _edge_axis(grip,angle)
	# A retomada acima do ombro pertence à preparação do terceiro corte.
	# O fio volta a apontar para baixo antes de acelerar. Sem ataque na subida.
	var sweep: Array[Vector3]
	var chamber := smoothstep(0.,3.,f) if stage==3 else 1.
	if stage==2 or chamber<1.:
		sweep = _sweep_pose(f if stage==2 else 12.,shoulder)
		var mix := smoothstep(0.,3.,f) if stage==2 else 1.-chamber
		grip = grip.lerp(sweep[0],mix)
		pole = pole.lerp(sweep[1],mix)
		axis = axis.slerp(sweep[2],mix)
		if mix<1.: sweep.clear()
	# Aproximar a guarda do corpo só quando as duas mãos dividem o cabo.
	if stage==3 and f>=3. and f<9.:
		grip=_support_position(grip,axis,1.-smoothstep(6.,9.,f))
		axis=_edge_axis(grip,angle)
	_grip_arm(m.animator,"R",grip,pole)
	g.hilt.position = grip
	# O eixo local -Y é o fio. A mão gira o cabo no preparo, mantém o
	# fio na direção da varredura e desfaz a rotação ao armar o terceiro.
	var normal := Vector3.BACK.cross(axis).normalized()
	var bank := smoothstep(0.,3.,f) if stage==2 else 1.-chamber
	if bank>0.:
		normal = normal.slerp(axis.cross(Vector3.UP).normalized(),bank)
	if stage==2 and f>=3. and f<=9.:
		assert((-normal).dot(Vector3.UP.cross(axis).normalized())>.999)
	var basis := Basis(axis,normal,axis.cross(normal))
	var transfer: bool = (stage==1 and f<4.) or f>poses["slash_"+str(stage)]-5
	if not transfer:
		_hold_sword(basis,grip,support,sweep)
	else:
		g.hilt.basis = basis
	g.blade.transform = g.hilt.transform * Transform3D(
		Basis.from_scale(Vector3(g.blade.basis.x.length(),1.,1.)), Vector3.RIGHT*g.EMITTER)
	var mesh: ImmediateMesh=g._trail.mesh
	mesh.clear_surfaces()
	if m.combo.reach<.995: return
	if stage==2:
		_sweep_trail(mesh,f,grip,g.blade.to_global(Vector3(EDGE_END,0,0)))
		return
	if chamber<1.: return
	var tip: Vector3=g.blade.to_global(Vector3(EDGE_END,0,0))
	assert(Vector2(tip.x,tip.y).distance_to(_rim(angle))<.001, "Arco %d, quadro %d, erro %f" % [stage,f,Vector2(tip.x,tip.y).distance_to(_rim(angle))])
	var old := _phase(stage,f-6.5)
	var speed := absf(_phase(stage,f+.5)-_phase(stage,f-.5))
	var opacity := smoothstep(.04,.25,speed)*smoothstep(.16,.96,absf(angle-old))
	if opacity<=0.: return
	# A ponta penetra no crescente. A borda externa continua um pouco
	# além da lâmina, sem uma emenda reta entre a ponta e o rastro.
	var lead := angle+signf(angle-old)*minf(.83,absf(angle-old)*.5)*opacity
	var band := [.0,.08,.24,.55,.82,.94,1.]
	var colors := [Color(.0,.54,1.,0.),Color(.0,.73,1.,.64),
		Color(.24,.93,1.),Color(.95,1.,1.),Color(1.,1.,1.),
		Color(.26,.90,1.,.82),Color(.03,.48,1.,.0)]
	for k in band.size()-1:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 65:
			var t := j/64.
			var theta := lerpf(lead,old,t)
			var radial := _rim(theta)-CENTER
			var taper := pow(maxf(0.,sin(PI*t)),.86)*(.98-.37*t)
			for side in [k,k+1]:
				var radius: float = 1.065 - (1.-band[side])*.57*taper
				# Afinar o crescente perto do piso sem cortar a curva.
				radius *= 1. - .085*smoothstep(.95,1.46,-radial.y)
				var point := CENTER + radial*radius
				var tint: Color = colors[side]
				tint.a *= opacity*(1.-smoothstep(.51,1.,t))
				mesh.surface_set_color(tint)
				mesh.surface_add_vertex(Vector3(point.x,point.y,-3.0))
		mesh.surface_end()

# Um crescente em perspectiva, visto quase de perfil. A ponta próxima
# da câmera abre a fita, que se estreita ao cruzar o outro lado do corpo.
func _sweep_trail(mesh: ImmediateMesh, f: float, grip: Vector3, tip: Vector3):
	var power := smoothstep(2.,5.,f)*(1.-smoothstep(7.,10.,f))
	if power<=0.: return
	var phase := smoothstep(2.,9.,f)
	var head := lerpf(-.12,-2.02,phase)
	var tail := 2.42
	var extent := tip.x-grip.x+.18
	var center := Vector2(grip.x,tip.y-.016)
	var stops := [0.,.12,.38,.72,.92,1.]
	var colors := [Color(.0,.49,1.,0.),Color(.0,.87,1.,.87),Color(.85,1.,1.),
		Color(.99,1.,1.),Color(.24,.94,1.),Color(.02,.52,1.,0.)]
	for k in stops.size()-1:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 65:
			var u := j/64.
			var theta := lerpf(head,tail,u)
			var fade := pow(maxf(0.,sin(u*PI)),.73)
			for side in [k,k+1]:
				var r: float = 1.-(1.-stops[side])*.77*fade
				var tint: Color = colors[side]
				tint.a *= power*(1.-smoothstep(.66,1.,u))
				mesh.surface_set_color(tint)
				var point := center+Vector2(extent*cos(theta),-.238*sin(theta))*r
				# A cauda passa diante da cintura e some à medida que o fio
				# cruza para o lado oposto. Preservar a silhueta da guarda.
				var z := lerpf(-3.,1.1,smoothstep(.95,1.45,theta))
				mesh.surface_add_vertex(Vector3(point.x,point.y,z))
		mesh.surface_end()

func _open_hand(anim: String, frame: int) -> bool:
	return (anim=="slash_1" and frame==0) or frame==poses[anim]-1

# O GLB tem uma articulação para os quatro dedos. Curvar a malha da
# luva em torno da seção do cabo somente na cópia usada no gerador.
func _glove(source: Mesh, closure: float) -> ArrayMesh:
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var palm := _palm_frame("R")
	var rest: Vector3 = m.animator.rest.RHand
	var finger: int = m.animator.link.RGrip
	var count := 0
	for i in vertices.size():
		var weight := 0.
		for j in range(4*i,4*i+4):
			if bones[j]==finger: weight+=weights[j]
		if weight<=.01: continue
		var p := palm.transposed()*(vertices[i]-rest)
		var t := clampf((p.x-.107)/.156,0.,1.)
		if t<=0.: continue
		var theta := 2.79*t*closure
		var radius := .085-clampf(p.y,-.045,.045)
		var curl := Vector3(.092+.39*(p.z-.01)+radius*sin(theta),.09-radius*cos(theta),p.z)
		var blend := smoothstep(.0,.36,t)*smoothstep(.0,.6,weight)
		vertices[i] = rest+palm*p.lerp(curl,blend)
		normals[i] = Basis(palm.z,theta*blend)*normals[i]
		count+=1
	assert(count>300,"Verifique a malha dos dedos do Miguel")
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	var closed := ArrayMesh.new()
	closed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return closed

# Referencial local da manopla. X acompanha os metacarpos até o início
# dos dedos e Y aponta para o interior da pegada quando eles se fecham.
func _palm_frame(side: String) -> Basis:
	var rest=m.animator.rest
	var x: Vector3 = (rest[side+"Grip"]-rest[side+"Hand"]).normalized()
	var z := Vector3.BACK.slide(x).normalized()
	return Basis(x,z.cross(x),z)

# Encaixe rígido na mão direita. A origem do cabo fica dentro dos dedos,
# entre o polegar e o indicador. Não depende da pose nem do estágio.
func _hand_socket() -> Transform3D:
	var palm := _palm_frame("R")
	var local := Basis(Vector3.RIGHT,PI/2.)*Basis(Vector3.BACK,1.05)
	return Transform3D(palm*local,palm*Vector3(.097,.087,.010))

func _hold_sword(frame: Basis, grip: Vector3, support: float, sweep: Array[Vector3]):
	var a=m.animator
	var socket := _hand_socket()
	var target := Transform3D(frame,grip)*socket.affine_inverse()
	var shoulder: Vector3=a.poses.RArm.origin
	var old_elbow: Vector3=a.poses.RForearm.origin
	var old_hand: Vector3=a.poses.RHand.origin
	var fore := (old_hand-old_elbow).normalized()
	var rest_arm: Vector3 = a.rest.RForearm-a.rest.RArm
	var rest_fore: Vector3 = a.rest.RHand-a.rest.RForearm
	var upper := rest_arm.length()
	var lower := rest_fore.length()
	# Vista de perfil. O cotovelo guia a flexão e o punho acompanha
	# a palma. Resolver a profundidade preserva os comprimentos dos ossos.
	var wrist := target.origin-shoulder
	var neutral := target.basis*rest_fore.normalized()
	var guide := neutral.slerp(fore,.25)
	var xy := Vector2(wrist.x,wrist.y)
	var elbow := (xy-lower*Vector2(guide.x,guide.y)).limit_length(upper*.978)
	var depth := sqrt(maxf(0.,upper*upper-elbow.length_squared()))
	# Recolher o cotovelo no eixo da câmera durante a pega com as duas mãos.
	if support>.5: depth = -depth
	var arm := Vector3(elbow.x,elbow.y,depth)
	var delta := xy-elbow
	var z := sqrt(maxf(0.,lower*lower-delta.length_squared()))
	var direction := Vector3(delta.x,delta.y,-z if guide.z<0. else z).normalized()
	if not sweep.is_empty():
		arm = sweep[1]*upper
		direction = sweep[3]
	var old: Basis = a.poses.RArm.basis
	a._pose("RArm",Basis(Quaternion((old*rest_arm).normalized(),arm.normalized()))*old)
	# O antebraço acompanha a rotação da palma em torno do próprio eixo.
	var twist := target.basis
	var offset := Basis(Quaternion((twist*rest_fore).normalized(),direction))
	a._pose("RForearm",offset*twist)
	a._pose("RHand",twist)
	a._pose("RGrip",twist)
	m.gear.hilt.transform = a.poses.RHand*socket

	if support>0.:
		var anchor: Vector3 = m.gear.hilt.position-frame.x*.166
		var left: Vector3 = a.poses.LHand.origin
		var lower_left: Vector3 = a.poses.LForearm.origin
		var center := left+(left-lower_left).normalized()*.085
		_grip_arm(a,"L",center.lerp(anchor,support),Vector3(-.55,-1.,-.12))
		var left_arm: Vector3 = (a.poses.LHand.origin-a.poses.LForearm.origin).normalized()
		var hold: Basis = a.poses.LHand.basis
		var curl: Vector3 = hold * Basis(Vector3.BACK,-1.43)*(a.rest.LGrip-a.rest.LHand)
		var away := Vector3.FORWARD.slide(left_arm)
		var roll := curl.slide(left_arm).signed_angle_to(away,left_arm)
		hold=Basis(left_arm,roll*support)*hold
		a._pose("LHand",hold)
		a._pose("LGrip",hold*Basis(Vector3.BACK,-1.82))
		if support>=.999:
			var hand: Vector3 = a.poses.LHand.origin
			var forearm: Vector3 = a.poses.LForearm.origin
			var palm := hand+(hand-forearm).normalized()*.085
			assert(palm.distance_to(anchor)<.001,"A mão de apoio não alcançou o cabo")

# A perna da frente recebe a massa, a de trás impulsiona o golpe.
func _stance(c, frame: int):
	var a = m.animator
	var drive := smoothstep(-.08,.28,c.shift)
	var step := Vector3(.413+.303*drive,.16+.054*sin(PI*drive),-.149)
	if c.stage==2:
		step = Vector3(.647,.16,-.149)
	elif c.stage==3:
		step = Vector3(.647,.16,-.149).lerp(step,smoothstep(0.,4.,frame))
	_knee("L",step-a.poses.LThigh.origin,0.,c.weight)
	# Recolher o queixo durante a guarda alta sem cruzar a luva com o rosto.
	var guard := 0.
	if c.stage==3:
		guard = smoothstep(0.,2.,frame)*(1.-smoothstep(5.,8.,frame))
	if c.stage==1:
		guard = smoothstep(1.,4.,frame)*(1.-smoothstep(5.,8.,frame))
	a._pose("Neck",Basis(Vector3.BACK,.29*guard)*a.poses.Neck.basis)
	var tilt := Basis(Vector3.BACK,-.137*drive*c.weight+.064*guard)*Basis(Vector3.UP,-.10*guard)
	a._pose("Head",tilt*a.poses.Head.basis)
	a._pose("Hair",tilt*a.poses.Hair.basis)

func _cut(c, frame: int):
	var f := float(frame)
	# Componentes da pose: avanço da bacia, flexão das pernas, inclinação
	# e rotação do peito. A base começa a mudar antes de o punho acelerar.
	# As guardas alta e baixa também são as entradas do próximo golpe.
	var high := Vector4(-.124,.096,-.165,.09)
	var low := Vector4(.168,.185,.575,.34)
	var across := Vector4(.09,.17,.34,-.18)
	var pose: Vector4
	var back: float
	match c.stage:
		1:
			var drive := smoothstep(3.,8.,f)
			pose = high.lerp(Vector4(.25,.217,.785,.73),drive)
			pose = pose.lerp(low,smoothstep(8.,13.,f))
			c.trailing = lerpf(.16,-1.71,drive)
			back = smoothstep(16.,23.,f)
		2:
			var coil := smoothstep(0.,3.,f)
			pose = low.lerp(Vector4(-.179,.168,.056,-.79),coil)
			pose = pose.lerp(Vector4(.076,.218,.62,.89),smoothstep(2.5,7.8,f))
			pose = pose.lerp(across,smoothstep(7.5,11.,f))
			c.trailing = lerpf(-1.71,.48,coil)-2.15*smoothstep(3.,7.,f)+1.60*smoothstep(7.,11.,f)
			back = smoothstep(16.,21.,f)
		_:
			var drive := smoothstep(3.,8.,f)
			pose = across.lerp(Vector4(-.133,.125,-.067,.07),smoothstep(0.,3.,f))
			pose = pose.lerp(Vector4(.282,.255,.895,.79),drive)
			pose = pose.lerp(Vector4(.223,.224,.71,.39),smoothstep(9.,16.,f))
			c.trailing = lerpf(-.07,.85,smoothstep(0.,3.,f))-2.69*smoothstep(5.,10.,f)
			back = smoothstep(16.,23.,f)
	c.shift = pose.x
	c.depth = pose.y
	c.lean = pose.z
	c.twist = pose.w
	var theta := _phase(c.stage,f)
	var guard := smoothstep(.36,1.32,theta)
	var finish := smoothstep(.35,-LOW,-theta)
	c.upper = 1.46 + .66*theta - 1.00*guard - .52*finish
	c.bend = .21 + .47*guard + .74*finish
	c.angle = theta
	c.bank = 0.
	# Apagar a energia antes de virar o cabo na direção da presilha.
	var release: int = poses["slash_"+str(c.stage)]-4
	c.reach = 1.-smoothstep(release-2.,release,f)
	if c.stage==1:
		c.reach *= smoothstep(3.8,5.5,f)
		c.weight = smoothstep(1.,5.,f)*(1.-back)
	else:
		c.weight = 1.-back
	# Substituímos o rastro do Mirante no renderizador 2D.
	c.elapsed = 0.
	# Fechar a mão à altura do ombro. Soltar antes de estender o braço,
	# enquanto o pomo ainda está ao alcance da mão de apoio.
	return smoothstep(0.,3.,f)*(1.-smoothstep(4.,7.,f)) if c.stage==3 else 0.

# Solução de dois segmentos. O polo fixa o lado para onde o cotovelo dobra.
func _grip_arm(a, side: String, palm: Vector3, pole: Vector3, reach := .085):
	var root_pos: Vector3 = a.poses[side+"Arm"].origin
	var delta := palm-root_pos
	var length := delta.length()
	var axis := delta.normalized()
	var up: Vector3 = a.rest[side+"Forearm"]-a.rest[side+"Arm"]
	var fore: Vector3 = a.rest[side+"Hand"]-a.rest[side+"Forearm"]
	var lower := fore.length()+reach
	var foot := (length*length + up.length_squared() - lower*lower)/(2.*length)
	var elbow := axis*foot + pole.slide(axis).normalized()*sqrt(maxf(0.,up.length_squared()-foot*foot))
	var old: Basis = a.poses[side+"Arm"].basis
	var rot := Basis(Quaternion((old*up).normalized(),elbow.normalized()))*old
	a._pose(side+"Arm",rot)
	old = a.poses[side+"Forearm"].basis
	rot = Basis(Quaternion((old*fore).normalized(),(delta-elbow).normalized()))*old
	a._pose(side+"Forearm",rot)
	a._pose(side+"Hand",rot)
	a._pose(side+"Grip",rot*Basis(Vector3.BACK,1.43 if side=="R" else -1.43))

func _support_position(original: Vector3, axis: Vector3, blend: float) -> Vector3:
	var a=m.animator
	var grip := original
	grip.z = .11
	var right: Vector3 = a.poses.RArm.origin
	var left: Vector3 = a.poses.LArm.origin
	var span := .166
	# A direita guia junto à guarda, a esquerda envolve a base do cabo.
	for i in 5:
		grip = right+(grip-right).limit_length(.536)
		grip = left+axis*span+(grip-left-axis*span).limit_length(.536)
	return original.lerp(grip,blend)

# Presilha junto à escápula. O cabo é o mesmo usado na mão.
func _carry(anim: String, frame: int):
	var g=m.gear
	var a=m.animator
	var hip: Vector3=a.poses.Hip.origin
	var spine: Vector3=a.poses.Chest.origin
	var up := (spine-hip).normalized()
	var back := Vector3(-up.y,up.x,0.)
	var socket := spine+back*.435+up*.343
	socket.z=.12
	# +X é o emissor. Ele encaixa para baixo, deixando o pomo acima do ombro.
	var angle := atan2(back.y,back.x)-.72+PI
	var dock_basis := Basis(Vector3.BACK,angle)
	assert(dock_basis.x.dot(up) < -.5 and dock_basis.x.dot(back) < -.5)
	var carried := not anim.begins_with("slash")
	var draw := (anim=="slash_1" or anim=="slash_air") and frame<4
	var dock := 1.
	var grasp := 0.
	if draw:
		dock = 1.-smoothstep(1.,4.,frame)
		grasp = smoothstep(-1.,1.,frame)
	elif not carried:
		var end: int=poses[anim]-1
		var start := end-3 if anim=="slash_air" else end-4
		if frame<start or (frame==start and anim!="slash_air"): return
		dock = smoothstep(start,end-1.,frame)
		grasp = 1.-smoothstep(end-1.,end+1.,frame)
	# Manter os adornos antigos apenas no giro aéreo do Mirante.
	for index in range(6,14):
		g.hilt.get_child(index).visible=anim=="slash_air" and grasp>.65
	if carried:
		g.hilt.visible=true
		g.hilt.transform=Transform3D(dock_basis,socket)
		return
	var palm: Vector3=g.hilt.position.lerp(socket,dock)
	palm.z+=.18*sin(dock*PI)
	var shoulder: Vector3=a.poses.RArm.origin
	var returning := anim in ["slash_1","slash_3"] and not draw
	var limit := lerpf(.558,.54,dock) if returning else .54
	palm=shoulder+(palm-shoulder).limit_length(limit)
	var hand: Vector3=a.poses.RHand.origin
	var start: Vector3=hand+(hand-a.poses.RForearm.origin).normalized()*.085
	var pole := Vector3(-.6,-1.,.52)
	if returning:
		var arm := (palm-shoulder).normalized()
		pole = Vector3(arm.y,-arm.x,1.78).lerp(pole,dock)
	var old: Transform3D=g.hilt.transform
	var rot := old.basis.slerp(dock_basis,dock)
	g.hilt.visible=true
	if anim=="slash_air" or _open_hand(anim,frame):
		if anim=="slash_air":
			_grip_arm(a,"R",start.lerp(palm,grasp),pole)
		else:
			# Aproximar a palma aberta pelo lado visível da presilha.
			_grip_arm(a,"R",palm+Vector3(-.025,-.10,.235),Vector3(.23,-1.,.3))
		g.hilt.transform=Transform3D(rot,palm)
		if anim!="slash_air":
			a._pose("RGrip",a.poses.RHand.basis*Basis(Vector3.BACK,.18))
	else:
		# Desencaixar o cabo para fora da presilha antes de avançar.
		# O cotovelo acompanha o punho mesmo com o emissor apagado.
		palm += Vector3(.046,-.050,lerpf(.14,.26,dock))
		var roll := -.96*dock - .82*sin(PI*dock)
		if returning: roll -= .38*sin(PI*dock)*(1.-smoothstep(.26,.72,dock))
		rot = rot * Basis(Vector3.RIGHT,roll)
		var target: Transform3D = Transform3D(rot,palm)*_hand_socket().affine_inverse()
		var lower: Vector3 = a.rest.RHand-a.rest.RForearm
		var elbow := target.origin-target.basis*lower
		_grip_arm(a,"R",target.origin,elbow-shoulder,0.)
		var fore: Vector3 = a.poses.RHand.origin-a.poses.RForearm.origin
		var offset := Basis(Quaternion((target.basis*lower).normalized(),fore.normalized()))
		a._pose("RForearm",offset*target.basis)
		a._pose("RHand",target.basis)
		a._pose("RGrip",target.basis)
		g.hilt.transform = a.poses.RHand*_hand_socket()
		assert(target.origin.distance_to(a.poses.RHand.origin)<.001,"O punho perdeu contato com a presilha")
	g.blade.transform=g.hilt.transform*old.affine_inverse()*g.blade.transform

# Cinemática de dois ossos. Mantém os comprimentos do GLB durante a flexão.
func _knee(side: String, ankle: Vector3, pitch: float, mix: float):
	var a = m.animator
	var hip: Vector3 = a.poses[side+"Thigh"].origin
	var foot: Transform3D = a.poses[side+"Foot"]
	var delta := foot.origin.lerp(hip+ankle,mix)-hip
	var thigh: Vector3 = a.rest[side+"Shin"]-a.rest[side+"Thigh"]
	var shin: Vector3 = a.rest[side+"Foot"]-a.rest[side+"Shin"]
	var d := clampf(delta.length(),.1,thigh.length()+shin.length()-.0001)
	var axis := delta.normalized()
	var along := (d*d+thigh.length_squared()-shin.length_squared())/(2.*d)
	var bend := Vector3.BACK.cross(axis).normalized()
	var knee := axis*along+bend*sqrt(maxf(0.,thigh.length_squared()-along*along))
	var forward := Basis(Vector3.UP,1.42)
	for bone in ["Thigh","Shin"]:
		var rest := thigh if bone=="Thigh" else shin
		var goal := knee if bone=="Thigh" else axis*d-knee
		var rot := Basis(Quaternion(forward*rest.normalized(),goal.normalized()))*forward
		a._pose(side+bone,rot)
	a._pose(side+"Foot",foot.basis.slerp(Basis(Vector3.BACK,pitch)*forward,mix))

func _flight():
	var a=m.animator
	var power: float = smoothstep(.05,.9,a.rush)
	if power<=0.: return
	_knee("L",Vector3(-.612,.11+.05*a.banking,-.04),-1.56,power)
	_knee("R",Vector3(.27,-.432-.03*a.banking,.14),-1.09,power)

func _spin(c, i: int):
	var coil := smoothstep(0.,6.,i)*(1.-smoothstep(13.,21.,i))
	c.reach=smoothstep(3.,5.,i)*(1.-smoothstep(16.,19.,i))
	c.upper=.52+.76*coil
	c.bend=1.19-.82*coil
	c.angle=lerpf(.94,.12,smoothstep(1.,6.,i))+.42*smoothstep(14.,19.,i)
	c.twist=.07*coil
	c.shift=-.088*coil
	c.lean=.09+.31*coil
	c.trailing=-.76
	var t := clampf((i-1.)/19.,0.,1.)
	m.player.rotation.z=.105*sin(PI*i/3.)*(1.-smoothstep(1.,4.,i))-TAU*(.35*t+.65*smoothstep(0.,1.,t))
	var center=Vector3(0,1.08,0)
	m.player.position=center-m.player.basis*center

func _tuck(i: int):
	var w := smoothstep(0.,6.,i)*(1.-smoothstep(13.,21.,i))
	if w<=0.: return
	_knee("R",Vector3(.086,-.25,.09),-.75,w)
	_knee("L",Vector3(-.30,-.31,-.09),-1.04,w)
