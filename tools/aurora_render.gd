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
		var support_glove := []
		var ground_cut: bool = anim in ["slash_1","slash_2","slash_3"]
		if ground_cut:
			# Marcar os nós dos dedos no lado da luva voltado para a câmera.
			for idx in range(7,14,2):
				var plate = m.gear.hilt.get_child(idx)
				plate.position += Vector3(.0,-.016,.024)
				plate.material_override.emission_energy_multiplier = 1.2
		if anim in ["slash_2","slash_3"]:
			for idx in range(6,14):
				var pad=m.gear.hilt.get_child(idx).duplicate()
				m.gear.hilt.add_child(pad)
				pad.position.x-=.166
				pad.position.z+=.024
				support_glove.append(pad)
		if ground_cut:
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
				_stance(m.combo)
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
			_carry(anim,i)
			if ground_cut and m.gear.blade.visible:
				var tip=m.gear.blade.to_global(Vector3(EDGE_END,0,0))
				assert(tip.y>0., "Ponta abaixo do chão em %s/%d" % [anim,i])
				_check_grip(anim,i)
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
			if not support_glove.is_empty():
				# Falanges da luva de apoio. O cabo mantém as medidas originais.
				for pad in support_glove:
					pad.visible = support>.74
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

# Medir como o jogador vê. Em 3D o comprimento se mantém mesmo quando
# a ponta vira para a câmera e o cabo parece dobrar em relação à manopla.
func _check_grip(anim: String, frame: int):
	var bones = m.animator.poses
	var fore: Vector3 = bones.RHand.origin - bones.RForearm.origin
	var axis: Vector3 = m.gear.hilt.basis.x
	var projected := Vector2(axis.x,axis.y)
	var angle := Vector2(fore.x,fore.y).angle_to(projected)
	var label := "%s/%d" % [anim,frame]
	assert(projected.x>0., "Lâmina invertida em "+label)
	assert(absf(angle)<deg_to_rad(27.), "Quebra no punho em "+label)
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
	var bow := BOW * exposed
	var width := lerpf(.74, 1., exposed)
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
const RADII := Vector2(2.32, 1.46)

# As duas guardas são compartilhadas pelos três cortes. O crescente pode
# ultrapassar a mão, mas a ponta para à frente do pé, sem inverter a pegada.
const HIGH := 1.27
const LOW := -.99

func _phase(stage: int, f: float) -> float:
	match stage:
		1: return lerpf(HIGH,LOW,smoothstep(3.8,11.4,f))
		2: return lerpf(LOW,HIGH,smoothstep(1.,9.5,f))
		_: return lerpf(HIGH,LOW,smoothstep(.9,11.8,f))

func _rim(angle: float) -> Vector2:
	return CENTER + RADII * Vector2.from_angle(angle) - Vector2(.21*sin(angle),0.)

func _edge_axis(grip: Vector3, angle: float) -> Vector3:
	var xy := (_rim(angle)-Vector2(grip.x,grip.y))/1.884
	xy = xy.limit_length(1.)
	return Vector3(xy.x,xy.y,sqrt(maxf(0.,1.-xy.length_squared()))).normalized()

func _arc(stage: int, f: float, support: float):
	var g=m.gear
	var angle := _phase(stage,f)
	var shoulder: Vector3 = m.animator.poses.RArm.origin
	var high := smoothstep(.48,HIGH,angle)
	var low := smoothstep(.10,-LOW,-angle)
	# O cotovelo desce na guarda alta. No impacto o braço abre e na
	# saída cede um pouco, mantendo a mão à frente do joelho.
	var line := _rim(angle)-Vector2(shoulder.x,shoulder.y)
	var direction := lerp_angle(line.angle()-.285,.40,high)
	direction = lerp_angle(direction,-.52,low)
	var span := .548-.066*high-.050*low
	var reach := Vector3(cos(direction),sin(direction),.25+.32*low).normalized()
	var grip := shoulder+reach*span
	if stage==1 and f<4.:
		grip = g.hilt.position.lerp(grip,smoothstep(1.,4.,f))
	var pole := Vector3(reach.y,-reach.x,.54).lerp(Vector3(.0,.13,1.),low)
	_grip_arm(m.animator,"R",grip,pole)
	g.hilt.position = grip
	var axis := _edge_axis(grip,angle)
	# Recalcular a posição do pomo depois de aproximar a segunda mão.
	if support>0.:
		g.hilt.basis=Basis(Quaternion(Vector3.RIGHT,axis))
		_support(support,pole)
		grip=g.hilt.position
		axis=_edge_axis(grip,angle)
	_align_wrist("R",axis,1.)
	if support>0.:
		_align_wrist("L",axis,support)
	var normal := Vector3.BACK.cross(axis).normalized()
	var basis := Basis(axis,normal,axis.cross(normal))
	g.hilt.basis=basis
	g.blade.transform=Transform3D(basis.scaled_local(Vector3(g.blade.basis.x.length(),1.,1.)),grip+axis*g.EMITTER)
	var mesh: ImmediateMesh=g._trail.mesh
	mesh.clear_surfaces()
	if m.combo.reach<.995: return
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
				mesh.surface_add_vertex(Vector3(point.x,point.y,-.8))
		mesh.surface_end()

# A pronação gira em torno do antebraço sem deslocar o centro da palma.
func _align_wrist(side: String, blade: Vector3, weight: float):
	var a=m.animator
	var hand: Transform3D=a.poses[side+"Hand"]
	var fore: Vector3=(hand.origin-a.poses[side+"Forearm"].origin).normalized()
	var across: Vector3=(a.poses[side+"Grip"].origin-hand.origin).slide(fore)
	var target := blade.slide(fore)
	if across.is_zero_approx() or target.is_zero_approx(): return
	var roll := across.normalized().cross(target).dot(fore)
	var twist := clampf(roll,-.55,.55)*weight
	var rot := Basis(fore,twist)*hand.basis
	a._pose(side+"Hand",rot)
	a._pose(side+"Grip",rot*Basis(Vector3.BACK,1.43 if side=="R" else -1.43))

# A perna da frente recebe a massa, a de trás impulsiona o golpe.
func _stance(c):
	var a = m.animator
	var drive := smoothstep(-.08,.28,c.shift)
	var step := Vector3(.413+.303*drive,.16+.054*sin(PI*drive),-.149)
	_knee("L",step-a.poses.LThigh.origin,0.,c.weight)
	var tilt := Basis(Vector3.BACK,-.137*drive*c.weight)
	a._pose("Head",tilt*a.poses.Head.basis)
	a._pose("Hair",tilt*a.poses.Hair.basis)

func _cut(c, frame: int):
	var f := float(frame)
	# Componentes da pose: avanço da bacia, flexão das pernas, inclinação
	# e rotação do peito. A base começa a mudar antes de o punho acelerar.
	# As guardas alta e baixa também são as entradas do próximo golpe.
	var high := Vector4(-.087,.096,-.165,-.34)
	var low := Vector4(.168,.185,.575,.34)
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
			pose = low.lerp(Vector4(.215,.14,.49,.66),smoothstep(0.,4.,f))
			pose = pose.lerp(high,smoothstep(5.,10.,f))
			c.trailing = lerpf(-1.71,.85,smoothstep(4.,10.,f))
			back = smoothstep(16.,21.,f)
		_:
			var drive := smoothstep(2.,7.,f)
			pose = high.lerp(Vector4(.282,.255,.895,.79),drive)
			pose = pose.lerp(Vector4(.223,.224,.71,.39),smoothstep(9.,16.,f))
			c.trailing = lerpf(.85,-1.84,smoothstep(5.,10.,f))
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
	return (smoothstep(6.,10.,f)*(1.-smoothstep(15.,17.,f)) if c.stage==2 else (1.-smoothstep(5.,8.,f) if c.stage==3 else 0.))

# Solução de dois segmentos. O polo fixa o lado para onde o cotovelo dobra.
func _grip_arm(a, side: String, palm: Vector3, pole: Vector3):
	var root_pos: Vector3 = a.poses[side+"Arm"].origin
	var delta := palm-root_pos
	var length := delta.length()
	var axis := delta.normalized()
	var up: Vector3 = a.rest[side+"Forearm"]-a.rest[side+"Arm"]
	var fore: Vector3 = a.rest[side+"Hand"]-a.rest[side+"Forearm"]
	var lower := fore.length()+.085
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

func _support(blend: float, pole: Vector3):
	if blend<=0.: return
	var a=m.animator
	var g=m.gear
	var axis: Vector3 = g.hilt.basis.x
	var original: Vector3 = g.hilt.position
	var grip := original
	grip.z = .11
	var right: Vector3 = a.poses.RArm.origin
	var left: Vector3 = a.poses.LArm.origin
	var span := .166
	# A direita guia junto à guarda, a esquerda envolve a base do cabo.
	for i in 5:
		grip = right+(grip-right).limit_length(.536)
		grip = left+axis*span+(grip-left-axis*span).limit_length(.536)
	grip = original.lerp(grip,blend)
	var old_left: Vector3 = a.poses.LHand.origin + (a.poses.LHand.origin-a.poses.LForearm.origin).normalized()*.085
	var target := old_left.lerp(grip-axis*span,blend)
	_grip_arm(a,"R",grip,pole)
	_grip_arm(a,"L",target,Vector3(-.55,-1.,-.12))
	if blend >= .999:
		for side in ["R","L"]:
			var hand: Vector3 = a.poses[side+"Hand"].origin
			var forearm: Vector3 = a.poses[side+"Forearm"].origin
			var center := hand+(hand-forearm).normalized()*.085
			var anchor := grip if side=="R" else grip-axis*span
			assert(center.distance_to(anchor)<.01,"Palma fora do cabo: "+side)
	g.hilt.position = grip
	g.blade.position += grip-original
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
	# As placas dos dedos acompanham a luva, não o cabo guardado.
	for index in range(6,14):
		g.hilt.get_child(index).visible=grasp>.65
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
	_grip_arm(a,"R",start.lerp(palm,grasp),pole)
	var old: Transform3D=g.hilt.transform
	var rot := old.basis.slerp(dock_basis,dock)
	g.hilt.visible=true
	g.hilt.transform=Transform3D(rot,palm)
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
