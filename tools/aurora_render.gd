extends SceneTree
var v=SubViewport.new()
var m
var poses={"idle":18,"run":16,"jump":7,"fall":7,"dash":12,"shoot":3,"shoot_run":16,"shoot_air":3,"slash_1":24,"slash_2":22,"slash_3":24,"slash_air":14,"hurt":4,"wall_slide":2,"wall_jump":5,"shoot_wall":3}
func _initialize(): call_deferred("run")
func run():
	# Executar no Mirante 4cc5333 com uma pasta de saída absoluta e vazia.
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]) or not DirAccess.get_files_at(args[0]).is_empty():
		push_error("Informe uma pasta absoluta vazia depois de --")
		quit(1)
		return
	var output=args[0].trim_suffix("/") + "/"
	var sky=load("res://horizonte.png").get_image()
	sky.resize(848,477,Image.INTERPOLATE_LANCZOS)
	for y in sky.get_height():
		for x in sky.get_width():
			var c=sky.get_pixel(x,y)
			sky.set_pixel(x,y,Color(snappedf(c.r,.048),snappedf(c.g,.048),snappedf(c.b,.048)))
	sky.save_png(output+"cidade.png")
	v.size=Vector2i(384,384)
	v.transparent_bg=true
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	for anim in poses:
		m=load("res://mirante.tscn").instantiate()
		v.add_child(m)
		m.set_physics_process(false)
		for child in m.get_children():
			if child!=m.player and child!=m.cam and child is Node3D: child.hide()
		m.hud.hide()
		for nozzle in m.jets.nozzles.values():
			var mat=nozzle.get_child(0).material_override
			var shader=mat.shader.duplicate()
			shader.code=shader.code.replace("blend_add","blend_mix").replace("sqrt(power);","sqrt(power)*smoothstep(.03,.46,c.b);")
			mat.shader=shader
		m.bg.hide()
		m.player.position=Vector3.ZERO
		m.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		m.cam.size=192./27.
		m.cam.position=Vector3(0,32./27.,8.)
		m.cam.rotation=Vector3.ZERO
		var support_glove := []
		if anim in ["slash_2","slash_3"]:
			for idx in range(6,14):
				var pad=m.gear.hilt.get_child(idx).duplicate()
				m.gear.hilt.add_child(pad)
				pad.position.x-=.166
				pad.position.z+=.024
				support_glove.append(pad)
		if anim in ["slash_1","slash_2","slash_3"]:
			var light := StandardMaterial3D.new()
			light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			light.vertex_color_use_as_albedo = true
			light.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.gear._trail.material_override = light
		var n=poses[anim]
		var sheet=Image.create(192*n,192,false,Image.FORMAT_RGBA8)
		var jog=anim.contains("run")
		var shoot=anim.begins_with("shoot")
		if shoot: m.armed=1.
		if jog: m.speed_x=4.18
		for i in 30: m.animator.advance(1./60.,.07 if jog else 0.)
		for i in n:
			var t=float(i)/n
			var dt=1./60.
			var support := 0.
			if anim=="idle": dt=TAU/3.5/n
			if jog: m.animator.step=t-.07/2.4
			if anim=="dash":
				m.dash=.3
				dt=.217/n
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
					c.reach=.50*sin(PI*t)*smoothstep(1.,3.,i)*(1.-smoothstep(9.,12.,i))
					c.upper=.76
					c.bend=.92
					c.angle=.53
					c.shift=0.
					c.lean=.28
					c.trailing=-.7
					m.player.rotation.z=-TAU*smoothstep(0.,.95,t)
					var center=Vector3(0,1.08,0)
					m.player.position=center-m.player.basis*center
			m.animator.advance(dt,.07 if jog else 0.)
			if anim in ["slash_1","slash_2","slash_3"]:
				_arc(m.combo.stage,i,support)
			_carry(anim,i)
			if anim in ["slash_1","slash_2","slash_3"] and m.gear.blade.visible:
				var tip=m.gear.blade.to_global(Vector3(1.59,0,0))
				assert(tip.y>0., "Ponta abaixo do chão em %s/%d" % [anim,i])
				if m.combo.reach>.999:
					assert(absf(tip.distance_to(m.gear.hilt.position)-1.884)<.001)
			m.jets.follow(m.animator)
			if not support_glove.is_empty():
				# Falanges da luva de apoio. O cabo mantém as medidas originais.
				for pad in support_glove:
					pad.visible = support>.74
			await RenderingServer.frame_post_draw
			var im=v.get_texture().get_image()
			if anim in ["slash_1","slash_2","slash_3"]:
				_detail_grip(im)
			im.resize(192,192,Image.INTERPOLATE_LANCZOS)
			im.convert(Image.FORMAT_RGBA8)
			var box=im.get_used_rect().grow(1).intersection(Rect2i(1,1,190,190))
			for y in range(box.position.y,box.end.y):
				for x in range(box.position.x,box.end.x):
					var p=im.get_pixel(x,y)
					if p.a>.45:
						p.a=1.
						p.r=snappedf(p.r*1.09,.065)
						p.g=snappedf(p.g*1.08,.065)
						p.b=snappedf(p.b*1.08,.065)
					elif im.get_pixel(x+1,y).a>.62 or im.get_pixel(x-1,y).a>.62 or im.get_pixel(x,y+1).a>.62 or im.get_pixel(x,y-1).a>.62:
						p=Color("101026")
					elif p.a<.09: continue
					sheet.set_pixel(192*i+x,y,p)
		print(anim," ",sheet.get_used_rect())
		sheet.save_png(output+anim+".png")
		m.queue_free()
		await process_frame
	quit()

# A projeção da ponta e a borda do rastro usam a mesma curva ortográfica.
const CENTER := Vector2(.26, 1.56)
const RADII := Vector2(2.06, 1.45)

func _phase(stage: int, f: float) -> float:
	match stage:
		1: return lerpf(1.36,-2.56,smoothstep(3.,15.,f))
		2: return lerpf(-2.56,1.36,smoothstep(-1.,10.,f))
		_: return lerpf(1.36,-2.56,smoothstep(0.,17.,f))

func _rim(angle: float) -> Vector2:
	return CENTER + RADII * Vector2.from_angle(angle)

func _edge_axis(grip: Vector3, angle: float) -> Vector3:
	var xy := (_rim(angle)-Vector2(grip.x,grip.y))/1.884
	xy = xy.limit_length(1.)
	return Vector3(xy.x,xy.y,sqrt(maxf(0.,1.-xy.length_squared()))).normalized()

func _arc(stage: int, f: float, support: float):
	var g=m.gear
	var angle := _phase(stage,f)
	var grip: Vector3=g.hilt.position
	# A mão conduz o corte. O pomo passa ao lado da manopla.
	var swing: float = (1.-smoothstep(.72,1.36,angle))*m.combo.weight
	if swing>0.:
		var shoulder: Vector3 = m.animator.poses.RArm.origin
		var low := smoothstep(.28,2.5,-angle)
		var line := _rim(angle)-Vector2(shoulder.x,shoulder.y)
		var direction := lerp_angle(line.angle()-.14,angle+.19,low)
		var span := lerpf(.554,.558,low)
		var reach := Vector3(cos(direction),sin(direction),.10+.30*low).normalized()
		grip = grip.lerp(shoulder+reach*span,swing)
		# O polo acompanha o giro e mantém o cotovelo atrás da linha do punho.
		var pole := Vector3(reach.y,-reach.x,.38+low*1.4)
		_grip_arm(m.animator,"R",grip,pole)
		g.hilt.position = grip
	var axis := _edge_axis(grip,angle)
	# Recalcular a posição do pomo depois de aproximar a segunda mão.
	if support>0.:
		g.hilt.basis=Basis(Quaternion(Vector3.RIGHT,axis))
		_support(support)
		grip=g.hilt.position
		axis=_edge_axis(grip,angle)
	_align_wrist("R",axis,swing)
	if support>0.:
		_align_wrist("L",axis,support)
	var basis := Basis(Vector3.BACK,angle)*Basis(Vector3.UP,-asin(axis.z))
	basis=Basis(Quaternion(basis.x,axis))*basis
	g.hilt.basis=basis
	g.blade.transform=Transform3D(basis.scaled_local(Vector3(g.blade.basis.x.length(),1.,1.)),grip+axis*g.EMITTER)
	var mesh: ImmediateMesh=g._trail.mesh
	mesh.clear_surfaces()
	if m.combo.reach<.995: return
	var tip: Vector3=g.blade.to_global(Vector3(1.59,0,0))
	assert(Vector2(tip.x,tip.y).distance_to(_rim(angle))<.001, "Arco %d, quadro %d, erro %f" % [stage,f,Vector2(tip.x,tip.y).distance_to(_rim(angle))])
	var old := _phase(stage,f-6.5)
	var speed := absf(_phase(stage,f+.5)-_phase(stage,f-.5))
	var opacity := smoothstep(.04,.25,speed)*smoothstep(.16,.96,absf(angle-old))
	opacity *= smoothstep(-1.8,-.9,angle)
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

func _cut(c, frame: int):
	var f := float(frame)
	var phase: float
	var follow: float
	var back: float
	match c.stage:
		1:
			phase = smoothstep(4., 9., f)
			follow = smoothstep(7., 14., f)
			back = smoothstep(17., 24., f)
			c.elapsed = .038 + .193*phase + .039*follow + .20*back
		2:
			phase = smoothstep(2., 9., f)
			follow = 1.-smoothstep(-.5, 5., f)
			back = smoothstep(15., 22., f)
			c.elapsed = .078*(1.-follow) + .21*phase + .202*back
		3:
			phase = smoothstep(2., 8., f)
			follow = smoothstep(6., 17., f)
			back = smoothstep(17., 24., f)
			c.elapsed = .10*smoothstep(0., 2., f) + .146*phase + .056*follow + .258*back
	c._sample()
	if c.stage==2:
		c.twist += .35*sin(phase*PI)
		c.shift += .093*sin(phase*PI)
	# Cotovelo suavemente flexionado ao cruzar a frente, livre na guarda.
	var theta := _phase(c.stage,f)
	var guard := smoothstep(.36,1.32,theta)
	var low := smoothstep(1.5,2.56,-theta)
	c.upper = 1.46 + .66*theta - .69*guard - .52*low
	c.bend = .21 + 1.07*guard + .74*low
	c.angle = theta
	c.bank = 0.
	c.trailing = lerpf(c.trailing, .24, follow*(1.-back))
	c.twist = lerpf(c.twist, -.12, follow*(1.-back))
	c.lean = lerpf(c.lean, .32, follow*(1.-back))
	if c.stage==1:
		var load_leg := smoothstep(9.,16.,f)*(1.-back)
		c.lean -= .095*load_leg
		c.depth -= .055*load_leg
		c.shift -= .065*load_leg
	if c.stage==2:
		c.lean -= .095*follow
		c.depth -= .055*follow
		c.shift -= .065*follow
	if c.stage==3:
		c.lean += .065*phase*(1.-back)
		c.depth += .045*phase*(1.-back)
	if c.stage==2:
		c.trailing = lerpf(c.trailing,.85,smoothstep(3.,9.,f))
	if c.stage==3:
		c.trailing = lerpf(.85,c.trailing,smoothstep(6.,11.,f))
	c.reach = 1.-smoothstep(poses["slash_"+str(c.stage)]-6.,poses["slash_"+str(c.stage)]-3.,f)
	if c.stage==1:
		c.reach *= smoothstep(3.8,5.5,f)
		c.weight = smoothstep(1.,5.,f)*(1.-back)
	else:
		c.weight = 1.-back
	# Substituímos o rastro do Mirante no renderizador 2D.
	c.elapsed = 0.
	return (smoothstep(6.,10.,f)*(1.-smoothstep(15.,17.,f)) if c.stage==2 else (1.-smoothstep(7.,10.,f) if c.stage==3 else 0.))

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

func _support(blend: float):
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
	_grip_arm(a,"R",grip,Vector3(-.6,-.14,1.))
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
	var angle := atan2(back.y,back.x)-.72
	var carried := not anim.begins_with("slash")
	var draw := (anim=="slash_1" or anim=="slash_air") and frame<4
	var dock := 1.
	var grasp := 0.
	if draw:
		dock = 1.-smoothstep(1.,4.,frame)
		grasp = smoothstep(-1.,1.,frame)
	elif not carried:
		var end: int=poses[anim]-1
		var start := end-3 if anim=="slash_air" else end-5
		if frame<start: return
		dock = smoothstep(start,end-1.,frame)
		grasp = 1.-smoothstep(end-1.,end+1.,frame)
	# As placas dos dedos acompanham a luva, não o cabo guardado.
	for index in range(6,14):
		g.hilt.get_child(index).visible=grasp>.65
	if carried:
		g.hilt.visible=true
		g.hilt.transform=Transform3D(Basis(Vector3.BACK,angle),socket)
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
	var rot := old.basis.slerp(Basis(Vector3.BACK,angle),dock)
	g.hilt.visible=true
	g.hilt.transform=Transform3D(rot,palm)
	g.blade.transform=g.hilt.transform*old.affine_inverse()*g.blade.transform

# Detalhe de pixel art no espaço do cabo, antes da redução de 2:1.
# A silhueta dos dedos precisa sobreviver ao brilho aditivo do emissor.
const GRASP := [
	"  ###      ## ",
	" #mss#    #yG#",
	"#shhm# ###gyG#",
	"#mm#sh#yy#GGg#",
	"#dd#ms#gG#ggb#",
	"#sms#d#bb#bg##",
	" #mdm# ###bb# ",
	"  ###     ##  ",
]
const INK := {
	"#":"101222","d":"23273c","m":"596884","s":"b0bed4","h":"e4f1ff",
	"b":"713415","g":"d68121","G":"ffb32f","y":"fff493"
}

func _detail_grip(im: Image):
	var hilt: Node3D = m.gear.hilt
	if not hilt.visible or not hilt.get_child(6).visible: return
	var palm: Vector2 = m.cam.unproject_position(hilt.global_position)
	var emitter: Vector2 = m.cam.unproject_position(hilt.to_global(Vector3.RIGHT*m.gear.EMITTER))
	var axis := palm.direction_to(emitter)
	var normal := Vector2(-axis.y,axis.x)
	var scale_x := clampf(palm.distance_to(emitter)/16.,.78,1.)
	var start := Vector2i(palm.floor())-Vector2i(24,24)
	for y in 48:
		for x in 48:
			var at := start+Vector2i(x,y)
			var offset := Vector2(at)+Vector2(.5,.5)-palm
			var u := floori(offset.dot(axis)/(2.*scale_x)+3.5)
			var v_row := floori(offset.dot(normal)*.5+4.)
			if v_row<0 or v_row>=GRASP.size() or u<0 or u>=GRASP[v_row].length(): continue
			var ink: String = GRASP[v_row][u]
			if ink!=" ": im.set_pixelv(at,Color(INK[ink]))
