extends Node3D

const UP = Vector3.UP
const RIGHT = Vector3.RIGHT
const FRONT = Vector3.BACK
const MODEL = preload("res://miguel.glb")
const METAL = preload("res://metal.gdshader")
var cam = Camera3D.new()
var player = Node3D.new()
var rig = MODEL.instantiate()
var animator = preload("res://motion.gd").new()
var gear = preload("res://gear.gd").new()
var blade = gear.blade
var flash = OmniLight3D.new()
var bg = Sprite3D.new()
var clock = 0.0
var facing = 1
var air = 0.0
var speed_y = 0.0
var dash = 0.0
var attack = 0.0
var shot = 0.0
var tap = false
var queued_shot = false
var armed = 0.0
var close = false
var wide = false
var zoom_distance = 14.5
var target_x = 0.0
var frame = 0
var args = OS.get_cmdline_user_args()

func _ready():
	cam.add_child(bg)
	bg.texture=preload("res://horizonte.png")
	bg.transparent=false
	bg.position.z=-52
	bg.pixel_size=.0315
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_canvas_max_layer=-2
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a6bdef")
	env.ambient_light_energy=.53
	cam.environment=env
	cam.fov=29
	add_child(cam)
	add_child(player)
	player.add_child(rig)
	var mat=ShaderMaterial.new()
	mat.shader=METAL
	var skin=rig.get_node("Skeleton3D")
	var body=skin.get_node("Corpo")
	var source=body.get_active_material(0)
	mat.set_shader_parameter("pigment", source.albedo_texture)
	mat.set_shader_parameter("orm", source.metallic_texture)
	body.material_override=mat
	body.layers=2
	player.add_child(gear)
	add_child(flash)
	flash.light_color=Color("ff2145")
	flash.omni_range=2.4
	flash.light_energy=0
	player.position.x=-3.3
	close=args.has("close")
	wide=args.has("wide")
	setup_stage()
	animator.bind(skin,self,gear)
	camera(0)

func camera(dt):
	bg.position.x=-target_x*.18
	var dest=clampf(player.position.x+facing*2.35,-4.6,4.6)
	if close: dest=player.position.x+.45*facing
	target_x=lerpf(target_x,dest,1-exp(-dt*5.)) if dt>0 else dest
	var distance=6.45 if close else (25.6 if wide else 15.65)
	zoom_distance=lerpf(zoom_distance,distance,1.-exp(-dt*8.)) if dt>0 else distance
	var center=Vector3(target_x,.58+zoom_distance*.098+air*(.9 if close else .24),0)
	cam.position=center+Vector3(0,zoom_distance*.106,zoom_distance)
	cam.look_at(center)

var barrel = Vector3.ZERO
var shadow = MeshInstance3D.new()
var drone = Node3D.new()
var engine = Node3D.new()
var drone_hp = 3
var cooldown = 0.
var dash_cd = 0.
var dash_air = true
var rounds = []
var sparks = []
var hit = 0.
var hits = 0
var attack_done = false
var hud = preload("res://hud.gd").new()
var materials = {}
var counts = {"turn":0,"ground":0,"air":0,"jump":0,"shot":0,"blade":0}

func material(color,lit):
	var id=color+str(lit)
	if not materials.has(id):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(color)
		m.roughness=.48
		m.metallic=.24
		if not lit: m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[id]=m
	return materials[id]

func mesh(parent,shape,xyz,col,lit=true):
	var m=MeshInstance3D.new()
	m.mesh=shape
	parent.add_child(m)
	m.position=xyz
	m.material_override=material(col,lit)
	return m

func box(parent,x,y,z,w,h,d,col,lit=true):
	var cube=BoxMesh.new()
	cube.size=Vector3(w,h,d)
	return mesh(parent,cube,Vector3(x,y,z),col,lit)

func orb(parent,xyz,w,h,d,col,lit=false):
	var sphere=SphereMesh.new()
	sphere.radial_segments=16
	sphere.rings=8
	var obj=mesh(parent,sphere,xyz,col,lit)
	obj.scale=Vector3(w,h,d)
	return obj

func rod(parent,a,b,r,color,lit=true):
	var cyl=CylinderMesh.new()
	cyl.height=a.distance_to(b)
	cyl.top_radius=r
	cyl.bottom_radius=r
	cyl.radial_segments=12
	var obj=mesh(parent,cyl,(a+b)*.5,color,lit)
	obj.quaternion=Quaternion(UP,(b-a).normalized())
	return obj

func glow(parent,xyz,sz,col):
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE*sz
	var obj=mesh(parent,quad,xyz,col,false)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://glow.gdshader")
	mat.set_shader_parameter("tint",Color(col))
	obj.material_override=mat
	return obj

func setup_stage():
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-49,25,0)
	sun.light_color=Color("cae8ff")
	sun.light_energy=1.26
	sun.light_cull_mask=1
	flash.light_cull_mask=3
	var stage=Node3D.new()
	add_child(stage)
	# Deck and bridge structure
	box(stage,0,-1.54,0,47,2.9,3.05,"1d2e49")
	for x in [-7.,0.,7.]:
		var edge=OmniLight3D.new()
		stage.add_child(edge)
		edge.position=Vector3(x,1.5,-.8)
		edge.omni_range=4.15
		edge.light_energy=1.64
		edge.light_color=Color("55caff")
	for i in range(-9,10):
		var x=i*2.4
		var panel=box(stage,x,-.069,0,2.38,.138,3.16,"758baa")
		var deck=ShaderMaterial.new()
		deck.shader=preload("res://deck.gdshader")
		panel.material_override=deck
		box(stage,x,-.098,1.58,2.374,.148,.075,"99bfd2")
		box(stage,x,-.22,1.57,2.32,.085,.055,"142843")
		box(stage,x,-.47,1.57,2.35,.346,.095,"374a70")
		box(stage,x,-.462,1.63,1.74,.24,.065,"1c2b49")
		box(stage,x,-.469,1.67,1.42,.055,.03,"6194b9")
		box(stage,x,-.86,1.59,2.39,.36,.14,"182338")
		for s in [-1,1]:
			box(stage,x+.941*s,-.45,1.688,.093,.28,.054,"567094").rotation.z=-.56*s
			box(stage,x+.87*s,-.07,1.63,.23,.046,.021,"defaff",false)
			box(stage,x+.87*s,-.215,1.61,.26,.037,.036,"65cafe",false)
			box(stage,x,-.002,s*1.24,2.33,.012,.042,"365982")
			box(stage,x,.001,s*1.39,2.31,.013,.032,"d2faff",false)
			box(stage,x+.93*s,.003,.77,.19,.013,.053,"3f5476")
		for j in range(6):
			box(stage,x-.55+j*.218,-.468,1.709,.078,.171,.023,"0e1c33").rotation.z=-.54
		if i%2==0:
			box(stage,x,-.216,1.645,.93,.042,.06,"89eeff",false)
			var strip=glow(stage,Vector3(x,-.216,1.72),1.53,"289aff")
			strip.scale.y=.32
		else:
			for j in range(6):
				box(stage,x-.5+j*.2,-.068,1.623,.114,.12,.013,"253552").rotation.z=-.48
	# Foreground support beams and suspended conduits
	for j in range(3):
		rod(stage,Vector3(-23,-.735-j*.143,1.82),Vector3(23,-.735-j*.143,1.82),.062,["517797","2a4267","425689"][j])
	for i in range(-5,6):
		var x=i*4.8+1.2
		box(stage,x,-1.05,1.9,.28,1.87,.26,"273451")
		box(stage,x,-.55,2.,.46,.76,.14,"46587b")
		box(stage,x,-.56,2.08,.32,.64,.057,"172235")
		box(stage,x,-.49,2.12,.109,.34,.038,"ff8946",false)
		for s in [-1,1]:
			box(stage,x+.75*s,-1.42,1.95,.19,2.1,.21,"394d6f").rotation.z=-s*.83
	# Rear barrier along the roof
	for i in range(-10,11):
		var x=i*1.98
		box(stage,x,.234,-1.44,.088,.55,.09,"263556")
		box(stage,x,.502,-1.44,.146,.071,.135,"7694bc")
		if i%3==1:
			box(stage,x,.587,-1.44,.079,.1,.084,"ffc370",false)
			glow(stage,Vector3(x,.61,-1.34),.82,"ff7633")
	for h in [.184,.432]:
		rod(stage,Vector3(-22,h,-1.44),Vector3(22,h,-1.44),.031,"415c84")
	# Industrial silhouettes on a separate plane
	for s in [-1,1]:
		var x=s*9.65
		for u in [-1,1]:
			box(stage,x+u*.51,2.,-4,.164,11.,.4,"1b284a")
			for j in range(5):
				box(stage,x,j*1.54+.23,-4,.082,1.83,.157,"25375e").rotation.z=.601*u
		box(stage,x,5.17,-4,1.83,.21,.67,"344967")
		for i in range(3):
			box(stage,x-.53+i*.526,5.04,-3.72,.32,.08,.25,"fff3b1",false)
		glow(stage,Vector3(x,4.98,-3.42),2.2,"ffab58")
		for j in range(27):
			var v=j/27.
			var p=Vector3(x*(1-v)+s*16*v,6.-v*2.-sin(v*PI)*1.4,-4.)
			var w=(j+1)/27.
			rod(stage,p,Vector3(x*(1-w)+s*16*w,6.-w*2.-sin(w*PI)*1.4,-4.),.033,"172442")
	add_child(shadow)
	shadow.mesh=PlaneMesh.new()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shadow.gdshader")
	shadow.material_override=mat
	add_child(drone)
	drone.add_child(engine)
	for s in [-1,1]:
		var wing=box(engine,.46*s,.028,0,.28,.46,.36,"233558")
		wing.rotation.z=-s*.44
		box(engine,.456*s,.116,0,.304,.245,.382,"bdcfd6").rotation.z=-s*.44
		box(engine,.468*s,.128,.20,.185,.062,.028,"ffad47",false).rotation.z=-s*.44
		orb(engine,Vector3(.398*s,-.209,0),.194,.196,.201,"ff8a23")
		glow(engine,Vector3(.398*s,-.22,.061),.86,"ff6112")
	orb(drone,Vector3.ZERO,.898,.76,.77,"617698",true)
	orb(drone,Vector3(0,.012,.135),.792,.59,.66,"18233d",true)
	orb(drone,Vector3(0,.01,.337),.421,.42,.32,"ff8119")
	orb(drone,Vector3(0,.01,.433),.294,.298,.2,"fff2c0")
	glow(drone,Vector3(0,0,.58),1.15,"ff7712")
	drone.position=Vector3(3.25,1.35,0)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.game=self
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_V:
				var was_close=close
				close=not (close or wide)
				wide=was_close
			KEY_R: get_tree().reload_current_scene()
			KEY_ESCAPE: get_tree().quit()
			KEY_Z,KEY_SPACE,KEY_UP: jump()
			KEY_X,KEY_SHIFT: boost()
			KEY_K: strike()
			KEY_J: tap = true
			KEY_H: hud.visible=not hud.visible

func jump():
	if air<=0 and dash<=0:
		speed_y=9.8
		counts.jump+=1

func boost():
	if dash_cd>0 or (air>0 and not dash_air): return
	if air>0:
		counts.air+=1
		dash_air=false
	else: counts.ground+=1
	dash=.217
	dash_cd=.54
	speed_y=0
	burst(player.position+UP*.24,Color("89e3ff"),9)

func strike():
	if attack>0 or dash>0: return
	armed=0
	attack=.45
	counts.blade+=1
	attack_done=false

func burst(p,color,num):
	for i in range(num):
		var obj=orb(self,p,.048,.052,.047,color.to_html(false))
		var v=Vector3(randf_range(-1,1),randf_range(-.8,1),randf_range(-.3,.3)).normalized()*randf_range(1.,6.)
		sparks.append([obj,v,randf_range(.1,.39)])

func fire():
	shot=.135
	counts.shot+=1
	var bullet=Node3D.new()
	add_child(bullet)
	bullet.position=barrel
	orb(bullet,Vector3.ZERO,.52,.181,.18,"ff143b")
	orb(bullet,Vector3(0,0,.045),.399,.116,.122,"fff7d3")
	glow(bullet,Vector3(0,0,.19),1.33,"ff172a")
	var gap=(drone.position.x-player.position.x)*facing
	if drone.visible and gap>=0 and gap<1.15 and abs(drone.position.y-barrel.y)<.56:
		contact(1)
		bullet.queue_free()
	else:
		rounds.append([bullet,facing])
	burst(barrel,Color("ffdd85"),5)

func contact(damage):
	if args.has("demo"): print("CONTACT ",frame," damage ",damage)
	drone_hp-=damage
	hits+=1
	hit=.15
	burst(drone.position,Color("ffc857"),16)
	if drone_hp<=0:
		cooldown=1.4
		drone.hide()
		burst(drone.position,Color("fff7d3"),27)

func landing():
	for s in [-1,1]:
		var dust=glow(self,player.position+Vector3(.12*s,.082,0),.94,"728eb5")
		dust.scale=Vector3(1.,.23,1.)
		var tween=dust.create_tween()
		tween.tween_property(dust,"position:x",player.position.x+.86*s,.235).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(dust,"scale",Vector3(.25,.01,1.),.24)
		tween.tween_callback(dust.queue_free)

func update_fx(dt):
	if cooldown>0:
		cooldown-=dt
		if cooldown<=0:
			drone_hp=3
			drone.position.x=clamp(player.position.x+4.5*facing,-7.,7.)
			if abs(player.position.x-drone.position.x)<2: drone.position.x=player.position.x-4*facing
			drone.show()
	drone.position.y=1.37+.167*sin(clock*2.85)
	drone.rotation.y=sin(clock*1.85)*.23
	engine.rotation.z=sin(clock*3.4)*.12
	drone.rotation.z=hit*1.55
	drone.scale=Vector3.ONE*clampf(1+(hit-.15)*1.1 if hit>0 else 1.,.87,1.)
	for obj in rounds.duplicate():
		var node=obj[0]
		node.position.x+=dt*obj[1]*15
		var touched=drone.visible and Vector2(node.position.x-drone.position.x,node.position.y-drone.position.y).length()<.615
		if touched: contact(1)
		if touched or abs(node.position.x)>14:
			node.queue_free()
			rounds.erase(obj)
	var gap=(drone.position.x-player.position.x)*facing
	if not attack_done and attack>.16 and attack<.33 and drone.visible and gap>-.14 and gap<2.99 and abs(drone.position.y-air-1.2)<.7:
		attack_done=true
		contact(3)
	for row in sparks.duplicate():
		row[0].position+=row[1]*dt
		row[1].y-=dt*5
		row[2]-=dt
		row[0].scale=Vector3.ONE*maxf(.001,row[2]*.25)
		if row[2]<0:
			row[0].queue_free()
			sparks.erase(row)
	flash.position=(gear.edge if blade.visible else barrel)+Vector3(0,0,.39)
	flash.light_energy=max(shot*19.,2.3 if blade.visible else 0.)
	shadow.position=Vector3(player.position.x,.015,0)
	shadow.scale=Vector3(.85+air*.16,1,.51+air*.09)
	if dash>.02 and frame%2==0:
		var obj=glow(self,player.position+Vector3(-.48*facing,.72,-.2),2.5,"ff2540")
		obj.scale.y=.47
		var tween=obj.create_tween()
		tween.tween_property(obj,"scale",Vector3(.1,.01,.1),.17)
		tween.tween_callback(obj.queue_free)

func _physics_process(dt):
	clock+=dt
	frame+=1
	var direction=int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var shoot=tap or Input.is_key_pressed(KEY_J)
	tap=false
	if args.has("demo"):
		direction=int(frame>=35 and frame<61)-int((frame>=203 and frame<244) or (frame>=299 and frame<327))
		if frame==59: jump()
		if frame==79 or frame==225: boost()
		if frame==157 or frame==341: strike()
		shoot=(frame>=121 and frame<137) or (frame>=272 and frame<=286)
		if frame==250: close=true
		if frame==380:
			close=false
			wide=true
		if frame==442:
			print("QA ",counts," hits ",hits)
			get_tree().quit()
	if args.has("snap"):
		shoot=args.has("gun")
		if args.has("sword"): attack=.29
		if args.has("left"): facing=-1
	dash_cd=maxf(0,dash_cd-dt)
	dash=maxf(0,dash-dt)
	attack=maxf(0,attack-dt)
	shot=maxf(0,shot-dt)
	hit=maxf(0,hit-dt)
	if dash<=0 and attack<=0 and direction!=0 and direction!=facing:
		facing=direction
		counts.turn+=1
	if dash>0: direction=facing
	if attack>0: direction=0
	var vel=direction*(12.9 if dash>0 else 4.18)
	var previous_x = player.position.x
	var previous_air = air
	player.position.x=clampf(player.position.x+dt*vel,-8.8,8.8)
	if dash<=0:
		speed_y-=dt*23.
		air=maxf(0,air+speed_y*dt)
		if air==0:
			speed_y=0
			dash_air=true
	player.position.y=air
	armed=maxf(0.,armed-dt)
	var trigger=shoot and attack<=0 and dash<=0 and shot==0
	if trigger:
		armed=.38
		queued_shot=true
	if attack>0 or dash>0: queued_shot=false
	animator.advance(dt,player.position.x-previous_x)
	barrel=gear.muzzle
	if queued_shot and animator.aim>.99 and absf(animator.look-facing)<.01:
		queued_shot=false
		fire()
	if previous_air>0 and air==0: landing()
	update_fx(dt)
	camera(dt)
	if args.has("study") and frame in [20,42,50,72,84,112,126,167,219,232,269,275,280,320,352,434]:
		capture(frame)
	if args.has("snap") and frame==6:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://mirante.png")
		get_tree().quit()

func capture(index):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://mirante_%03d.png"%index)
