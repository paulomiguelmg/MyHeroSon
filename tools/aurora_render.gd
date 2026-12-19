extends SceneTree
var v=SubViewport.new()
var m
var poses={"idle":18,"run":16,"jump":7,"fall":7,"dash":12,"shoot":3,"shoot_run":16,"shoot_air":3,"slash_1":18,"slash_2":12,"slash_3":22,"slash_air":14,"hurt":4,"wall_slide":2,"wall_jump":5,"shoot_wall":3}
func _initialize(): call_deferred("run")
func run():
	# Executar no Mirante 4cc5333 com uma pasta de saída absoluta e vazia.
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]) or not DirAccess.get_files_at(args[0]).is_empty():
		push_error("Informe uma pasta absoluta vazia depois de --")
		quit(1)
		return
	var output=args[0].path_join("") + "/"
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
				var contact=[0.,.19,.156,.23][c.stage]
				var fraction=[0.,.33,.38,.30][c.stage]
				c.elapsed=lerpf(.02,contact,t/fraction) if t<fraction else lerpf(contact,c.DURATION[c.stage],(t-fraction)/(1.-fraction))
				c._sample()
				if c.airborne:
					m.animator.fly=1.
					c.elapsed=.20
					c._sample()
					c.reach=.50*sin(PI*t)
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
			m.jets.follow(m.animator)
			await RenderingServer.frame_post_draw
			var im=v.get_texture().get_image()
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
