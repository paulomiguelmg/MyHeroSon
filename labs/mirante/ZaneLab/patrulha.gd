extends Node3D
## Sentinela da rua. A carcaça gira independentemente da raiz de colisão.
enum Phase { WALK, WINDUP, LUNGE, RECOVER }
const DARK = "101831"
const STEEL = "51668c"
const ICE = "c3d9ed"
const GLASS = "23ddee"
const RED = "ff2348"
var game
var frame_root := Node3D.new()
var torso := Node3D.new()
var arms := []
var legs := []
var direction := -1
var phase := Phase.WALK
var remaining := 0.
var cooldown := 0.
var stride := 0.
var speed_weight := 1.
var dealt := false
var warning := OmniLight3D.new()

func pivot(parent, pos):
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = pos
	return joint

func setup(world):
	game = world
	var shadow=MeshInstance3D.new()
	add_child(shadow)
	shadow.mesh=PlaneMesh.new()
	shadow.position=Vector3(0,-1.065,0)
	shadow.scale=Vector3(.81,1,.46)
	var material=ShaderMaterial.new()
	material.shader=preload("res://shadow.gdshader")
	shadow.material_override=material
	add_child(frame_root)
	frame_root.add_child(torso)
	frame_root.rotation.y = PI
	game.box(torso,0,-.17,0,.37,.23,.44,DARK)
	game.rod(torso,Vector3(0,-.13,0),Vector3(0,.21,0),.157,STEEL)
	game.orb(torso,Vector3(0,.16,0),.54,.47,.55,DARK,true)
	game.box(torso,.1,.19,0,.31,.24,.55,ICE).rotation.z = .23
	game.box(torso,.26,.2,0,.045,.1,.17,GLASS,false)
	# Casco azul arqueado e viseira horizontal sob o rebordo.
	var helm = pivot(torso,Vector3(.02,.62,0))
	helm.rotation.z = -.12
	game.orb(helm,Vector3(-.045,0,0),.71,.68,.72,STEEL,true)
	game.orb(helm,Vector3(-.09,.03,0),.675,.61,.732,"24516d",true)
	game.orb(helm,Vector3(.087,.078,0),.54,.598,.69,ICE,true)
	game.orb(helm,Vector3(.175,-.044,0),.489,.509,.654,DARK,true)
	game.orb(helm,Vector3(.362,-.028,0),.162,.099,.478,RED)
	game.box(helm,.439,-.026,0,.023,.038,.173,"fff6dd",false)
	for side in [-1,1]:
		var z = .32*side
		game.orb(helm,Vector3(.15,-.035,z),.21,.224,.068,STEEL,true)
		game.orb(helm,Vector3(.15,-.035,z*1.065),.156,.154,.062,DARK)
		game.orb(helm,Vector3(.15,-.035,z*1.138),.074,.076,.025,RED)
		var arm = pivot(torso,Vector3(0,.21,z))
		game.orb(arm,Vector3.ZERO,.317,.294,.266,ICE,true)
		game.rod(arm,Vector3.ZERO,Vector3(0,-.35,0),.092,DARK)
		var elbow = pivot(arm,Vector3(0,-.35,0))
		game.orb(elbow,Vector3.ZERO,.221,.221,.225,STEEL,true)
		game.rod(elbow,Vector3(0,-.05,0),Vector3(0,-.32,0),.122,ICE)
		game.box(elbow,0,-.174,side*.122,.115,.15,.03,STEEL)
		game.box(elbow,0,-.41,0,.242,.24,.234,DARK)
		game.box(elbow,0,-.508,0,.219,.066,.207,RED,false)
		var pulse = game.glow(elbow,Vector3(0,-.55,side*.154),1.06,RED)
		arms.append([arm,elbow,pulse])
		var thigh = pivot(frame_root,Vector3(0,-.203,side*.135))
		game.rod(thigh,Vector3.ZERO,Vector3(0,-.361,0),.095,STEEL)
		var knee = pivot(thigh,Vector3(0,-.361,0))
		game.orb(knee,Vector3.ZERO,.211,.214,.206,DARK,true)
		game.rod(knee,Vector3(0,-.064,0),Vector3(0,-.36,0),.111,ICE)
		game.box(knee,.075,-.195,0,.115,.21,.138,STEEL)
		var foot = pivot(knee,Vector3(0,-.361,0))
		game.box(foot,.062,-.051,0,.406,.16,.242,DARK)
		game.box(foot,.073,-.118,0,.41,.065,.25,STEEL)
		game.box(foot,.159,.008,0,.207,.102,.225,ICE).rotation.z = -.22
		legs.append([thigh,knee,foot])
	torso.add_child(warning)
	warning.position = Vector3(.56,.24,.19)
	warning.light_color = Color("ff1930")
	warning.omni_range = 2.
	_pose(0.)

func advance(dt:float):
	var gap = game.player.position.x-position.x
	if phase==Phase.WALK and absf(gap)<4.25 and absf(gap)>.01:
		direction=signf(gap)
	var delta_x = gap*direction
	var y = game.player.position.y
	cooldown = maxf(0.,cooldown-dt)
	remaining = maxf(0.,remaining-dt)
	match phase:
		Phase.WALK:
			if cooldown<=0. and delta_x>=0 and delta_x<1.47 and absf(y)<.8:
				phase = Phase.WINDUP
				remaining = .35
			else:
				position.x += direction*dt*1.33
				stride += dt*1.33*TAU/1.12
				if position.x<=5.22 and absf(gap)>=4.25: direction = 1
				if position.x>=8.75: direction = -1
		Phase.WINDUP:
			if remaining<=0.:
				phase = Phase.LUNGE
				dealt = false
				remaining = .15
		Phase.LUNGE:
			position.x += direction*dt*3.
			if not dealt and delta_x>=0 and delta_x<=1.35 and y<1.22 and y+2.1>.79:
				dealt = true
				game.hurt(2)
			if remaining<=0.:
				phase = Phase.RECOVER
				remaining = .45
		Phase.RECOVER:
			if remaining<=0.:
				phase = Phase.WALK
				cooldown = .8
	position.x = clampf(position.x,5.22,8.75)
	_pose(dt)

func _pose(dt):
	speed_weight = move_toward(speed_weight,float(phase==Phase.WALK),dt*8.)
	var wind = smoothstep(0.,.25,.35-remaining) if phase==Phase.WINDUP else 0.
	var strike = smoothstep(0.,.06,.15-remaining) if phase==Phase.LUNGE else 0.
	if phase==Phase.LUNGE: wind = 1.-strike
	if phase==Phase.RECOVER: strike = smoothstep(.16,.45,remaining)
	frame_root.rotation.y = move_toward(frame_root.rotation.y,PI if direction<0 else 0.,dt*18.)
	torso.position = Vector3(.212*strike-.11*wind,.03*cos(2.*stride)*speed_weight-.068*wind,0)
	torso.rotation.z = -.17*strike+.1*wind
	warning.light_energy = 2.4*wind
	for i in 2:
		var p = stride+i*PI
		var swing = cos(p)*speed_weight
		var hand = arms[i]
		var front = i==int(direction>0)
		hand[0].rotation.z = -.31-.51*swing+(-.75*wind+1.84*strike if front else .59*wind-.85*strike)
		hand[1].rotation.z = .78+.16*swing+(1.03*wind-.74*strike if front else 0.)
		hand[2].visible = front and wind>.01
		hand[2].scale = Vector3.ONE*wind
		var leg = legs[i]
		var bend = .16+.51*maxf(0.,-sin(p))*speed_weight
		var angle = .419*swing+(.285 if front else -.285)*(1.-speed_weight)
		leg[0].position.y = -.93+.722*cos(angle)*cos(.16)
		leg[0].rotation.z = angle+bend
		leg[1].rotation.z = -2.*bend
		leg[2].rotation.z = bend-angle
