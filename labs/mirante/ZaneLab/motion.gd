extends SkeletonModifier3D
## A malha tem eixos de repouso paralelos. Construímos as poses no espaço
## do esqueleto e convertemos para o espaço de cada articulação ao final.
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var stride_length := 2.34
var support := .31
var pace := 0.
var game
var gear
var skin: Skeleton3D
var link := {}
var rest := {}
var poses := {}
var locals: Array[Transform3D] = []
var step := 0.
var yaw := 1.
var look := 1.
var brake := 1.
var run := 0.
var fly := 0.
var rush := 0.
var aim := 0.
var pull := 0.
var reach := 0.
var drop := 0.
var jump := 0.
var recoil := 0.
var land_time := 1.
var dash_time := 1.
var recovering := 1.
var was_air := false
var was_dash := false
var sway := 0.
var gait := 0.
var time := 0.
var stride_active := false
var foot_planted := {}
var anchors := {}


func bind(skel,world,weapons):
	skin=skel
	game=world
	gear=weapons
	for i in skin.get_bone_count():
		var key:=String(skin.get_bone_name(i))
		link[key]=i
		rest[key]=skin.get_bone_global_rest(i).origin
		locals.append(skin.get_bone_rest(i))
		poses[key]=skin.get_bone_global_rest(i)
	skin.add_child(self)
	yaw=game.facing
	look=yaw
	advance(0.,0.)

func _process_modification():
	var s=get_skeleton()
	if s==null: return
	for i in locals.size(): s.set_bone_pose(i,locals[i])

func _pose(bone,rot):
	var i=link[bone]
	var par=skin.get_bone_parent(i)
	var parent=poses[skin.get_bone_name(par)]
	var at=parent*skin.get_bone_rest(i).origin
	poses[bone]=Transform3D(rot,at)
	locals[i]=parent.affine_inverse()*poses[bone]
	return at

func _ease(value,goal,speed,dt):
	return lerpf(value,goal,1.-exp(-speed*dt))

func _bell(x,a,b,c):
	return smoothstep(a,b,x)*(1.-smoothstep(b,c,x))

func advance(dt,dx):
	time+=dt
	var dash:bool=game.dash>0
	var airborne:bool=game.air>.0001
	if was_air and not airborne: land_time=0.
	if was_dash and not dash: recovering=0.
	if dash and not was_dash: dash_time=0.
	was_air=airborne
	was_dash=dash
	land_time+=dt
	dash_time+=dt
	recovering+=dt
	var turn=game.facing
	yaw=move_toward(yaw,turn,dt*12.5)
	look=move_toward(look,turn,dt*17.)
	if game.args.has("snap"):
		yaw=turn
		look=turn
	var active:bool=absf(dx)>.00001 and not dash and not game.combo.stage
	var distance=absf(dx)
	# Uma passada cobre a distância real, inclusive ao acelerar e frear.
	if active and not airborne:
		pace=smoothstep(game.WALK_SPEED,game.RUN_SPEED,absf(game.speed_x))
		stride_length=lerpf(1.32,2.34,pace)
		support=lerpf(.52,.31,pace)
		if not stride_active and run<.1: step=.005 if turn>0 else .505
		step=fposmod(step+distance/stride_length,1.)
	if stride_active and not active and not airborne and not dash: brake=0.
	brake+=dt
	stride_active=active
	run=_ease(run,float(active),21. if active else 16.,dt)
	fly=move_toward(fly,float(airborne),dt*(12. if airborne else 17.))
	rush=smoothstep(0.,.078,dash_time)*smoothstep(0.,.077,game.dash)
	var entering=_bell(dash_time,0.,.04,.114)
	drop=_bell(land_time,0.,.055,.235)+_bell(recovering,0.,.044,.187)*.54+.49*_bell(brake,0.,.066,.238)
	jump=clampf(game.speed_y/9.,-1.,1.)
	var combo=game.combo
	pull=combo.weight
	reach=combo.reach
	aim=move_toward(aim,1. if game.armed>.12 and not dash else 0.,dt*12.)
	var firing=smoothstep(0.,1.,aim) if not combo.stage else 0.
	if game.args.has("snap") and game.args.has("gun"): firing=1.
	recoil=_bell(.136-game.shot,0.,.034,.132)
	gait=run*(1.-fly)*(1.-rush)*(1.-pull)
	var breath=sin(time*3.5)
	var stride=cos(TAU*(step-.025))
	var bounce=cos(2.*TAU*(step-support*.5))
	var offset=cos(TAU*(step-support*.5))
	sway=-yaw*offset*lerpf(.039,.023,pace)*gait+.008*sin(time*1.83)
	var h=.741+breath*.012*(1.-run)-lerpf(.054+.014*bounce,.071+.044*bounce,pace)*gait
	h-=.102*drop+combo.depth*pull+.178*rush+.035*entering
	h+=.03*fly
	var shift=.046*_bell(brake,0.,.07,.24)+lerpf(.015,.045,pace)*gait+combo.shift*pull+.066*rush-.025*drop
	var base=Vector3(yaw*shift,h,sway)
	var hip_yaw=.87*yaw-lerpf(.15,.245,pace)*stride*gait+.12*pull*yaw
	var lean=.071+lerpf(.055,.216,pace)*gait+.168*fly+.574*rush+combo.lean*pull+.126*drop
	var hip=Basis(Z,-.32*lean*yaw)*Basis(Y,hip_yaw)*Basis(X,.074*offset*gait)
	poses.Hip=Transform3D(hip,base)
	locals[link.Hip]=poses.Hip
	var torso_yaw=.729*yaw+lerpf(.167,.31,pace)*gait*stride+.41*rush*yaw
	torso_yaw=lerpf(torso_yaw,1.22*yaw+.35,firing)
	torso_yaw=lerpf(torso_yaw,1.27*yaw+combo.twist,pull)
	var chest=Basis(Z,-lean*yaw)*Basis(Y,torso_yaw)*Basis(X,sway*.88+.021*breath)
	_pose("Chest",chest)
	var gaze=.887*look+.105*rush*look+.072*gait*look+.039*sin(time*1.71)*(1.-maxf(gait,maxf(firing,pull)))
	_pose("Neck",Basis(Z,-lean*.53*yaw)*Basis(Y,gaze))
	var head=Basis(Z,(-.026+.088*jump-.061*drop-.147*rush+.018*breath+.052*combo.angle*pull-.018*bounce*gait)*yaw)*Basis(Y,gaze)*Basis(X,-.049+.022*breath)
	_pose("Head",head)
	_pose("Hair",head*Basis(X,.036*sin(time*4.)+.052*sin(2.*TAU*step)*gait+.092*jump-.11*drop+.13*rush))
	for s in [-1,1]:
		var key="R" if s<0 else "L"
		_leg(key,s)
		_arm(key,s,firing)

func _leg(k,s):
	var cycle=fposmod(step+(.5 if s<0 else 0.),1.)
	var stroke=clampf((cycle-support)/(1.-support),0.,1.)
	var lift=sin(stroke*PI)
	var travel=stride_length*support
	var x=travel*(.5-cycle/support)
	# A sola fica no mesmo ponto do mundo durante o apoio.
	if cycle>support:
		# Continuidade de velocidade na saída do pé e no contato do calcanhar.
		x=travel*(smoothstep(0.,1.,stroke)-.5)-stride_length*(1.-support)*sin(TAU*stroke)/TAU
	var y=lift*(lerpf(.113,.291,pace)+lerpf(.046,.117,pace)*cos(stroke*PI))
	var toe=lift*(lerpf(-.18,-.54,pace)-lerpf(.41,.65,pace)*cos(stroke*PI))
	foot_planted[k]=cycle<support and gait>.96 and absf(yaw)>.99
	if foot_planted[k]:
		if not anchors.has(k):
			anchors[k]=game.player.position.x+yaw*x+lerpf(.011,.033,pace)*yaw
		x=(anchors[k]-game.player.position.x)*yaw-lerpf(.011,.033,pace)
	else:
		anchors.erase(k)
	var hip=poses.Hip*skin.get_bone_rest(link[k+"Thigh"]).origin
	var idle=Vector3(s*.224,.159,-s*.153*yaw)
	var running=Vector3(x*yaw+.091*s+lerpf(.011,.033,pace)*yaw,.159+y,-s*.148*yaw)
	var target=idle.lerp(running,smoothstep(.0,.957,gait)*smoothstep(.06,1.,absf(yaw)))
	var leading=s*game.facing<0
	var flight=Vector3(.32*yaw,.475+.136*jump,-s*.176*yaw) if leading else Vector3((-.365-.07*jump)*yaw,.244+.14*maxf(jump,0.),-s*.16*yaw)
	target=target.lerp(flight,fly)
	var glide=Vector3(-.441*yaw,.164+.093*fly,-s*.144*yaw) if leading else Vector3(.291*yaw,.16+.243*fly,-s*.16*yaw)
	target=target.lerp(glide,rush)
	var lunge=Vector3((.422 if not leading else -.281)*yaw,.16,-s*.149*yaw)
	if game.combo.stage and not game.combo.airborne:
		# Passo curto. Cada pé avança em seu próprio tempo, com a sola elevada.
		var c=game.combo
		var start=c.START[c.stage]-.037
		var end=c.END[c.stage]-.037
		var progress=smoothstep(start,end,c.elapsed)
		var plant=smoothstep(start-.05,end-.034,c.elapsed) if not leading else smoothstep(start+.057,end+.062,c.elapsed)
		lunge.x+=yaw*(plant-progress)*c.DISTANCE[c.stage]
		lunge.y+=.085*sin(PI*plant)
		if c.stage==3 and not leading: lunge.x+=.068*yaw*plant
	target=target.lerp(lunge,pull*(1.-fly))
	var pitch=toe*gait+(-.20+.162*jump if leading else -.542)*fly*(1.-rush)
	var dir=target-hip
	var a=rest[k+"Shin"]-rest[k+"Thigh"]
	var b=rest[k+"Foot"]-rest[k+"Shin"]
	var l=a.length()
	var r=b.length()
	var d=clampf(dir.length(),.094,l+r-.0001)
	dir=dir.normalized()
	var pole=Vector3(yaw,.02,1.-absf(yaw)+.17)
	var perp=(pole-dir*dir.dot(pole)).normalized()
	var proj=(d*d+l*l-r*r)/(2.*d)
	var upper=dir*proj+perp*sqrt(maxf(.0001,l*l-proj*proj))
	var lower=dir*d-upper
	var forward=Basis(Y,1.35*yaw+.184*s)
	_pose(k+"Thigh",Basis(Quaternion(forward*a.normalized(),upper.normalized()))*forward)
	_pose(k+"Shin",Basis(Quaternion(forward*b.normalized(),lower.normalized()))*forward)
	_pose(k+"Foot",Basis(Z,pitch*yaw)*Basis(Y,1.19*yaw+.073*s))

func _arm(k,s,firing):
	var near_side=-s*yaw
	var side=float(s)
	var swing=-s*cos(TAU*(step-.021))
	var a=lerpf(-.244+.22*side,lerpf(-.27,-.63,pace)+lerpf(.52,1.013,pace)*swing,gait)
	var elbow=lerpf(.64,1.36,pace)+.16*swing+.105*s*sin(TAU*(step-.017))
	var b=a+lerpf(.586+.064*sin(time*3.5-.44),elbow,gait)
	a=lerpf(a,-.18-.86*near_side+.29*jump,fly)
	b=lerpf(b,a+1.09-.31*jump,fly)
	a=lerpf(a,-.64-1.01*near_side,rush)
	b=lerpf(b,a+.32+.86*(1.-near_side),rush)
	var side_lift=.211+.165*drop+.14*fly+.162*rush
	var action=maxf(firing,pull)
	var combo=game.combo
	if s<0:
		a=lerpf(a,1.476-.23*recoil,firing)
		b=lerpf(b,PI/2+.072*recoil,firing)
		a=lerpf(a,combo.upper,pull)
		# O pulso conduz a guarda. O cabo cruza a palma em vez de seguir o braço.
		var grip_angle=.86 if combo.stage!=3 else lerpf(.86,.285,smoothstep(0.,.11,combo.elapsed))
		b=lerpf(b,PI/2+combo.angle-grip_angle,pull)
		side_lift=lerpf(side_lift,.0,action)
	else:
		a=lerpf(a,-1.153,firing)
		b=lerpf(b,-.595,firing)
		a=lerpf(a,combo.trailing,pull)
		b=lerpf(b,combo.trailing+.855,pull)
	var shoulder=poses.Chest.basis*Basis(Z,s*(.047+.09*sin(time*3.5)+.214*action-.138*drop))
	_pose(k+"Shoulder",shoulder)
	var direction=lerpf(1.22*yaw,PI*.5*look,action)
	var plane=Basis(Y,direction)
	var upper=rest[k+"Forearm"]-rest[k+"Arm"]
	var lower=rest[k+"Hand"]-rest[k+"Forearm"]
	var aim1=Basis(X,-a)*Basis(Z,side_lift*s)
	var aim2=Basis(X,-b)*Basis(Z,.24*side_lift*s)
	var rot1=plane*aim1*Basis(Quaternion(upper.normalized(),Vector3.DOWN))
	var rot2=plane*aim2*Basis(Quaternion(lower.normalized(),Vector3.DOWN))
	_pose(k+"Arm",rot1)
	_pose(k+"Forearm",rot2)
	var wrist=_pose(k+"Hand",rot2*Basis(X,-.126+.139*action))
	_pose(k+"Grip",rot2*Basis(Z,-s*(1.43+.11*sin(time*2.26)*(.99-action))))
	if s<0:
		# O punho se recolhe para dentro da camisa do canhão.
		var retract=1.-.88*smoothstep(.02,.64,firing)
		locals[link.RHand].basis=locals[link.RHand].basis.scaled_local(Vector3.ONE*retract)
		var axis=(rot2*lower).normalized()
		var grip=wrist+axis*.085
		var sword_angle=combo.angle if combo.stage else 0.
		gear.place(wrist,axis,plane*aim2*Z,firing,reach,grip,sword_angle,game.facing,pull)
