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
		m.jets.hide()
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
			if anim in ["slash_1","slash_2","slash_3"]:
				_stance(m.combo)
				# Medir antes da recuperação, inclusive no combo rápido.
				if i <= 12:
					shoulder_path.append(m.animator.poses.RArm.origin.x)
				if i == 12:
					shoulder_path.sort()
					assert((shoulder_path[-1]-shoulder_path[0])*27. > 20., "Pouco deslocamento do ombro: "+anim)
				_arc(m.combo.stage,i,support)
			_carry(anim,i)
			if anim in ["slash_1","slash_2","slash_3"] and m.gear.blade.visible:
				var tip=m.gear.blade.to_global(Vector3(1.59,0,0))
				assert(tip.y>0., "Ponta abaixo do chão em %s/%d" % [anim,i])
				if m.combo.reach>.999:
					assert(absf(tip.distance_to(m.gear.hilt.position)-1.884)<.001)
			if anim=="dash":
				_flight()
			elif anim=="slash_air":
				# Sem a fita do Mirante, o giro usa só o crescente em pixels.
				m.gear._trail.mesh.clear_surfaces()
				if i>=5 and i<=16:
					assert(is_equal_approx(m.gear.blade.basis.x.length()*1.59,m.gear.BLADE_LENGTH), "Lâmina curta no giro")
				_tuck(i)
			if not support_glove.is_empty():
				# Falanges da luva de apoio. O cabo mantém as medidas originais.
				for pad in support_glove:
					pad.visible = support>.74
			await RenderingServer.frame_post_draw
			var im=v.get_texture().get_image()
			if anim.begins_with("slash_"):
				_detail_grip(im)
			im.resize(192,192,Image.INTERPOLATE_LANCZOS)
			im.convert(Image.FORMAT_RGBA8)
			var box=im.get_used_rect().grow(1).intersection(Rect2i(1,1,190,190))
			for y in range(box.position.y,box.end.y):
				for x in range(box.position.x,box.end.x):
					var p=im.get_pixel(x,y)
					# Um rastro translúcido não recebe a borda escura da armadura.
					if anim.begins_with("slash_") and p.a>.04 and p.a<.99 and p.b>=p.a*.91 and p.g>=p.a*.60:
						# A captura tem RGB pré-multiplicado. PNG usa alfa direto.
						p=Color(p.r/p.a,p.g/p.a,p.b/p.a,p.a)
					elif p.a>.45:
						p.a=1.
						p.r=snappedf(p.r*1.09,.065)
						p.g=snappedf(p.g*1.08,.065)
						p.b=snappedf(p.b*1.08,.065)
					elif im.get_pixel(x+1,y).a>.62 or im.get_pixel(x-1,y).a>.62 or im.get_pixel(x,y+1).a>.62 or im.get_pixel(x,y-1).a>.62:
						p=Color("101026")
					elif p.a<.09: continue
					sheet.set_pixel(192*i+x,y,p)
			if anim.begins_with("slash_") and m.gear.blade.visible:
				_spill(sheet,i)
			if anim=="dash":
				_exhaust(sheet,i)
			elif anim=="slash_air":
				_spin_trail(sheet,i)
		print(anim," ",sheet.get_used_rect())
		sheet.save_png(output+anim+".png")
		m.queue_free()
		await process_frame
	quit()

# A projeção da ponta e a borda do rastro usam a mesma curva ortográfica.
const CENTER := Vector2(.414, 1.48)
const RADII := Vector2(2.35, 1.36)

func _phase(stage: int, f: float) -> float:
	match stage:
		1: return lerpf(1.36,-2.56,smoothstep(3.5,13.5,f))
		2: return lerpf(-2.56,1.36,smoothstep(-1.,10.,f))
		_: return lerpf(1.36,-2.56,smoothstep(.5,15.,f))

func _rim(angle: float) -> Vector2:
	return CENTER + RADII * Vector2.from_angle(angle) - Vector2(.21*sin(angle),0.)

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
		var direction := lerp_angle(line.angle()-.046,angle+.19,low)
		var span := lerpf(.554,.558,low)
		# Ao passar pela bota, a mão cruza por fora da perna.
		var cross_step := smoothstep(.62,1.45,-angle)*(1.-smoothstep(1.45,2.48,-angle))
		var reach := Vector3(cos(direction),sin(direction),.10+.30*low+.82*cross_step).normalized()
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
	opacity *= smoothstep(-2.44,-1.36,angle)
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
	var finish := smoothstep(1.5,2.56,-theta)
	c.upper = 1.46 + .66*theta - 1.00*guard - .52*finish
	c.bend = .21 + .47*guard + .74*finish
	c.angle = theta
	c.bank = 0.
	c.reach = 1.-smoothstep(poses["slash_"+str(c.stage)]-6.,poses["slash_"+str(c.stage)]-3.,f)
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

# A luz se mistura atrás do contorno, já na resolução da arte.
func _energy(sheet: Image, frame: int, at: Vector2i, color: Color):
	if at.x<0 or at.x>=192 or at.y<0 or at.y>=192 or color.a<.018: return
	var x := frame*192+at.x
	var old := sheet.get_pixel(x,at.y)
	sheet.set_pixel(x,at.y,color.blend(old))

func _exhaust(sheet: Image, frame: int):
	var power: float = smoothstep(2.,5.,frame)*(1.-smoothstep(19.,24.,frame))
	if power<=.01: return
	for side in ["L","R"]:
		var foot: Transform3D=m.animator.poses[side+"Foot"]
		var nozzle: Vector3=foot*m.jets.SOLE
		var start := Vector2i(round(96.+27.*nozzle.x),round(128.-27.*nozzle.y))
		var phase := frame*1.36+(PI if side=="L" else 0.)
		var span := (52. if side=="L" else 39.)*power*(1.+.075*sin(phase))
		for x in range(-6,64):
			var u := maxf(0.,x/span)
			var mid := foot.basis.y.y*minf(5.,x*.58)
			var wave := .55*sin(12.*u-phase)*u
			var width := (3.4+3.7*exp(-68.*pow(u-.19,2.))+.6*sin(20.*u-phase))*(1.-smoothstep(.14,1.,u))
			for y in range(-15,16):
				var v := absf(y-mid-wave)
				var halo := exp(-.023*v*v-.003*x*x)
				var hot := (1.-smoothstep(.12,.94,u))*(1.-smoothstep(width*.18,width*.75+.4,v))
				var shell := (1.-smoothstep(width*.72,width+1.,v))*(1.-smoothstep(.67,1.,u))
				var spark := maxf(0.,1.-absf(v-7.*(1.-u)))*smoothstep(.19,.35,u)*(1.-smoothstep(.47,.83,u))
				# Anel de compressão e clarão na saída da sola.
				var rim := 1.-smoothstep(.045,.27,absf(Vector2((x-6.)/3.5,v/8.2).length()-1.))
				var flash := maxf(0.,1.-absf(x-5.-.34*v)/1.7)*(1.-smoothstep(3.,12.,v))
				var crown := (rim*.76+flash)*power
				var c := Color("156dff").lerp(Color("27eaff"),shell).lerp(Color("f1ffff"),hot)
				c = c.lerp(Color("9effff"),minf(crown,1.))
				c.a = clampf((.75*halo+shell+spark*.84+crown)*power,0.,1.)*smoothstep(-6.,0.,x)
				_energy(sheet,frame,start+Vector2i(-x,y),c)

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

func _spin_trail(sheet: Image, frame: int):
	var strength := smoothstep(4.,7.,frame)*(1.-smoothstep(14.,17.,frame))
	if strength<=0.: return
	var tip: Vector3=m.gear.blade.to_global(Vector3(1.59,0,0))
	var center := Vector2(96,99)
	var edge := Vector2(96.+27.*tip.x,128.-27.*tip.y)-center
	# O crescente se abre durante a aceleração e afina nas duas pontas.
	var arc := 3.8*smoothstep(2.,9.,frame)
	var radius := edge.length()
	var limit := ceili(radius+4.5)
	assert(limit < 93, "Giro excede a célula")
	for x in range(-limit,limit+1):
		for y in range(-limit,limit+1):
			var p := Vector2(x,y)
			var t := fposmod(edge.angle_to(p)*-1.+.62,TAU)/arc
			if t>=1.: continue
			var radial := p.length()-radius-1.5*sin(t*PI)
			var width := 31.*sin(PI*pow(t,.70))
			var a := smoothstep(0.,.026,t)*(1.-smoothstep(.48,1.,t))
			var tint := Color("0cb3ff").lerp(Color("e5ffff"),1.-smoothstep(.2,.8,absf(radial+.43*width)/(width+.1)))
			tint.a = strength*a*smoothstep(-width-3.,-width,radial)*(1.-smoothstep(.0,3.,radial))
			_energy(sheet,frame,Vector2i(center+p),tint)

# Luz refletida na luva e nas placas próximas. Sem luzes dinâmicas no jogo.
func _spill(sheet: Image, frame: int):
	var blade: Node3D = m.gear.blade
	var a: Vector2 = m.cam.unproject_position(blade.global_position)*.5
	var b: Vector2 = m.cam.unproject_position(blade.to_global(Vector3(1.59,0,0)))*.5
	var power := smoothstep(2.,18.,a.distance_to(b))
	for y in range(maxi(0,int(minf(a.y,b.y))-20),mini(192,int(maxf(a.y,b.y))+21)):
		for x in range(maxi(0,int(minf(a.x,b.x))-20),mini(192,int(maxf(a.x,b.x))+21)):
			var point := Vector2(x,y)
			var near := Geometry2D.get_closest_point_to_segment(point,a,b)
			var d := point.distance_squared_to(near)
			var intensity := power*(.36*exp(-d/45.)+.16*exp(-d/165.))
			if intensity<.015: continue
			var px := x+frame*192
			var c := sheet.get_pixel(px,y)
			if c.a>.85:
				c.g+=intensity*.55
				c.b+=intensity*.84
				sheet.set_pixel(px,y,c)
			else:
				_energy(sheet,frame,Vector2i(x,y),Color(.03,.65,1.,intensity))
