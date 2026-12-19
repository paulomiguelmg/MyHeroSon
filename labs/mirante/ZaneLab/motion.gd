extends SkeletonModifier3D
## A malha tem eixos de repouso paralelos. Construímos as poses no espaço
## do esqueleto e convertemos para o espaço de cada articulação ao final.
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var stride_length := 2.40
var support := .308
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
var ignition := 0.
var banking := 0.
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
var sprint := 0.
var walk := 0.
var arm_phase := 0.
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
	var continuing=was_dash and not dash and not airborne and absf(dx)>.00001
	if was_dash and not dash: recovering=0.
	if dash and not was_dash: dash_time=0.
	was_air=airborne
	was_dash=dash
	land_time+=dt
	dash_time+=dt
	recovering+=dt
	var turn=game.facing
	yaw=move_toward(yaw,turn,dt*(42. if dash else 12.5))
	look=move_toward(look,turn,dt*(49. if dash else 17.))
	if game.args.has("snap"):
		yaw=turn
		look=turn
	var active:bool=absf(dx)>.00001 and not dash and not game.combo.stage
	var distance=absf(dx)
	# Uma passada cobre a distância real, inclusive ao acelerar e frear.
	if continuing:
		# Estender a perna da frente antes do contato, sem uma parada intermediária.
		step=.929 if turn>0 else .429
		run=.88
	if active and not airborne:
		pace=smoothstep(game.WALK_SPEED,game.RUN_SPEED,absf(game.speed_x))
		stride_length=lerpf(1.32,2.4,pace)
		support=lerpf(.52,.275,pace)
		if not stride_active and run<.1: step=.005 if turn>0 else .505
		step=fposmod(step+distance/stride_length,1.)
	if stride_active and not active and not airborne and not dash: brake=0.
	brake+=dt
	stride_active=active
	run=_ease(run,float(active),21. if active else 16.,dt)
	fly=move_toward(fly,float(airborne),dt*(12. if airborne else 17.))
	# Pré-carga curta, extensão em voo e retorno progressivo ao apoio.
	var phase=minf(dash_time/game.DASH_TIME,1.26)
	rush=smoothstep(.025,.29,phase)*(1.-smoothstep(.71,1.22,phase))
	ignition=smoothstep(.115,.28,phase)*(1.-smoothstep(.635,.975,phase))
	banking=sin((phase-.16)*TAU)*rush
	var entering=_bell(phase,0.,.103,.295)
	drop=_bell(land_time,0.,.055,.235)+_bell(recovering,0.,.044,.187)*.54+.49*_bell(brake,0.,.066,.238)
	jump=clampf(game.speed_y/9.,-1.,1.)
	var combo=game.combo
	pull=combo.weight
	reach=combo.reach
	aim=0. if dash else move_toward(aim,1. if game.armed>.12 else 0.,dt*12.)
	var firing=smoothstep(0.,1.,aim) if not combo.stage else 0.
	if game.args.has("snap") and game.args.has("gun"): firing=1.
	recoil=_bell(.136-game.shot,0.,.034,.132)
	gait=run*(1.-fly)*(1.-rush)*(1.-pull)
	var breath=sin(time*3.5)
	# O pé esquerdo toca em 0 e o direito em 0,5. Quadril, caixa torácica e
	# braço chegam ao extremo em momentos diferentes do mesmo ciclo.
	sprint=gait*pace*smoothstep(.25,.98,absf(yaw))
	walk=gait-sprint
	var hip_drive=cos(TAU*(step+.105))
	var shoulder_drive=cos(TAU*(step+.088))
	arm_phase=TAU*(step+.073)
	var stride=cos(TAU*(step-.012))
	var bounce=cos(2.*TAU*(step-support*.5))
	var offset=cos(TAU*(step-support*.5))
	# Cada apoio tem uma fase de absorção e outra de impulsão. O peito
	# continua descendo por uma fração de passo depois da flexão do quadril.
	var load_phase=2.*TAU*(step-.131)
	var load=cos(load_phase)
	var chest_load=cos(load_phase-.45)
	var weight=cos(TAU*(step-.132))
	sway=-yaw*(.039*offset*walk+.041*weight*sprint)+.008*sin(time*1.83)
	var h=.741+breath*.012*(1.-run)-(.054+.014*bounce)*walk-(.079+.046*load)*sprint
	h-=.102*drop+combo.depth*pull+.09*entering
	h+=.03*fly
	h=lerpf(h,.788+.069*banking+.028*fly,rush)
	var shift=.046*_bell(brake,0.,.07,.24)+combo.shift*pull+.109*rush-.025*drop
	shift+=.015*walk+(.055+.029*cos(load_phase+1.44))*sprint
	var base=Vector3(yaw*shift,h,sway)
	var hip_yaw=.87*yaw-.15*stride*walk-.291*hip_drive*sprint+.12*pull*yaw
	var lean=.071+.055*walk+(.35+(.095+.079*chest_load)*(1.-firing))*sprint
	lean+=.168*fly+combo.lean*pull+.126*drop
	lean=lerpf(lean,1.31-.098*banking,rush)
	hip_yaw=lerpf(hip_yaw,1.28*yaw,rush)
	var hip_pitch=lerpf(.32*lean+sprint*(.073*load+.018),1.153-.105*banking,rush)
	var hip=Basis(Z,-hip_pitch*yaw)*Basis(Y,hip_yaw)*Basis(X,.074*offset*gait)
	hip*=Basis(Z,.093*weight*sprint)
	poses.Hip=Transform3D(hip,base)
	locals[link.Hip]=poses.Hip
	var torso_yaw=.729*yaw+.167*walk*stride+(.424+.112*banking)*rush*yaw
	torso_yaw+=sprint*(.166*yaw+.425*shoulder_drive)
	torso_yaw=lerpf(torso_yaw,1.22*yaw+.35,firing)
	torso_yaw=lerpf(torso_yaw,1.27*yaw+combo.twist,pull)
	var chest=Basis(Z,-lean*yaw)*Basis(Y,torso_yaw)*Basis(X,sway*.88+.021*breath)
	var roll=-.114*weight*sprint*(1.-firing)
	chest*=Basis(Z,roll)
	_pose("Chest",chest)
	var gaze=.887*look+.105*rush*look+.072*gait*look+.039*sin(time*1.71)*(1.-maxf(gait,maxf(firing,pull)))
	# O pescoço compensa parte da inclinação para manter o olhar na trajetória.
	gaze+=.025*sprint*shoulder_drive*(1.-firing)
	_pose("Neck",Basis(Z,(-lean*.53+.036*chest_load*sprint*(1.-firing))*yaw)*Basis(Y,gaze))
	var nod=-.022*bounce*walk-.025*cos(load_phase-1.04)*sprint
	var pitch=-.026+.088*jump-.061*drop-(.26-.043*banking)*rush+.018*breath+.052*combo.angle*pull
	var head=Basis(Z,(pitch+nod)*yaw)*Basis(Y,gaze)*Basis(X,-.049+.022*breath)
	_pose("Head",head)
	_pose("Hair",head*Basis(X,.036*sin(time*4.)+.052*sin(2.*TAU*step)*gait-.045*load*sprint+.092*jump-.11*drop+.187*rush))
	for s in [-1,1]:
		var key="R" if s<0 else "L"
		_leg(key,s)
		_arm(key,s,firing)

# Trajetória do tornozelo no balanço, relativa ao centro da passada.
# As tangentes coincidem nas junções e acompanham a velocidade do chão
# nas duas extremidades. A bota desce antes de passar sob a bacia.
func _swing(t:float, span:float, speed:float) -> Vector2:
	var start=Vector2(-span,0.)
	var end=Vector2(span,0.)
	var heel=Vector2(-.462,.408)
	var under=Vector2(.012,.128)
	var reach=Vector2(.455,.122)
	if t<.205:
		return start.bezier_interpolate(start+Vector2(-speed,2.12)*(.205/3.),heel+Vector2(-.042,0.),heel,t/.205)
	if t<.55:
		return heel.bezier_interpolate(heel+Vector2(.071,0.),under-Vector2(.19,-.022),under,(t-.205)/.345)
	if t<.815:
		return under.bezier_interpolate(under+Vector2(.146,-.017),reach+Vector2(0.,.046),reach,(t-.55)/.265)
	return reach.bezier_interpolate(reach-Vector2(0.,.032),end+Vector2(speed,.48)*(.185/3.),end,(t-.815)/.185)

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
	var y=lift*(.113+.046*cos(stroke*PI))
	if cycle>support and pace>0.:
		var swing=_swing(stroke,travel*.5,stride_length*(1.-support))
		x=lerpf(x,swing.x,pace)
		y=lerpf(y,swing.y,pace)
	# Flexão dorsal antes de estender a perna. A sola nivela no contato.
	var walk_pitch=lift*(-.18-.41*cos(stroke*PI))
	var run_pitch=-1.17*_bell(stroke,0.,.215,.606)+.612*_bell(stroke,.515,.823,1.)
	var toe=lerpf(walk_pitch,run_pitch,pace)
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
	# Uma bota mais estendida, a outra ligeiramente recolhida. O alvo
	# acompanha o quadril e a solução de dois ossos mantém os comprimentos.
	var glide=hip+Vector3(-.592*yaw,-.112+.033*banking,-s*.04*yaw)
	if not leading:
		glide=hip+Vector3(-.337*yaw,-.347-.036*banking,-s*.083*yaw)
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
	pitch=lerpf(pitch,(-1.452 if leading else -1.317)+.066*banking,rush)
	var dir=target-hip
	var a=rest[k+"Shin"]-rest[k+"Thigh"]
	var b=rest[k+"Foot"]-rest[k+"Shin"]
	var l=a.length()
	var r=b.length()
	var d=clampf(dir.length(),.094,l+r-.0001)
	dir=dir.normalized()
	var pole=Vector3(yaw,lerpf(.02,-.75,rush),1.-absf(yaw)+.17)
	var perp=(pole-dir*dir.dot(pole)).normalized()
	# A projeção do polo pode inverter quando a canela recolhe.
	# O plano lateral mantém o joelho à frente e na sua própria pista.
	var plane_normal=Z*yaw
	var bend_axis=plane_normal.cross(dir).normalized()
	perp=perp.lerp(bend_axis,sprint).normalized()
	var proj=(d*d+l*l-r*r)/(2.*d)
	var upper=dir*proj+perp*sqrt(maxf(.0001,l*l-proj*proj))
	var lower=dir*d-upper
	var forward=Basis(Y,lerpf(1.35,1.54,sprint)*yaw+lerpf(.184,.04,sprint)*s)
	_pose(k+"Thigh",Basis(Quaternion(forward*a.normalized(),upper.normalized()))*forward)
	_pose(k+"Shin",Basis(Quaternion(forward*b.normalized(),lower.normalized()))*forward)
	_pose(k+"Foot",Basis(Z,pitch*yaw)*Basis(Y,lerpf(1.19,1.46,sprint)*yaw+.073*s))

func _arm(k,s,firing):
	var near_side=-s*yaw
	var side=float(s)
	var swing=-s*cos(TAU*(step-.048))
	var elbow=.64+.215*swing+.22*s*sin(TAU*(step-.048))
	# O cotovelo abre atrás e dobra na volta. A mão passa pela cintura
	# antes de subir ao peito, sem cruzar o rosto.
	var pump=-s*cos(arm_phase)
	var returning=s*sin(arm_phase)
	var drive=-.58+1.23*pump
	var bend=1.27+.172*pump+.159*returning
	var a=(-.244+.22*side)*(1.-gait)+(-.27+.52*swing)*walk+drive*sprint
	var b=a+(.586+.064*sin(time*3.5-.44))*(1.-gait)+elbow*walk+bend*sprint
	a=lerpf(a,-.18-.86*near_side+.29*jump,fly)
	b=lerpf(b,a+1.09-.31*jump,fly)
	var trailing=near_side>0.
	a=lerpf(a,-1.67+.18*banking if trailing else .755,rush)
	b=lerpf(b,-1.19 if trailing else 1.64-.17*banking,rush)
	var side_lift=.211+.165*drop+.14*fly-.067*rush
	var action=maxf(firing,pull)
	var combo=game.combo
	if s<0:
		a=lerpf(a,1.476-.23*recoil,firing)
		b=lerpf(b,PI/2+.072*recoil,firing)
		# O gume gira no punho. O cotovelo dobra para dentro, sem inverter
		# a articulação quando a ponta desce. Na estocada o braço se alinha.
		var thrust=smoothstep(.106,.197,combo.elapsed) if combo.stage==3 else 0.
		var guard=lerpf(.86,.285,smoothstep(0.,.11,combo.elapsed)) if combo.stage==3 else .86
		var forearm=PI*.5+combo.angle-guard
		var center=lerpf((combo.upper+forearm)*.5,PI*.5,thrust)
		var flex=lerpf(clampf(forearm-combo.upper,.24,1.56),.07,thrust)
		a=lerpf(a,center-flex*.5,pull)
		b=lerpf(b,center+flex*.5,pull)
		side_lift=lerpf(side_lift,.0,action)
	else:
		a=lerpf(a,-1.153,firing)
		b=lerpf(b,-.595,firing)
		a=lerpf(a,combo.trailing,pull)
		b=lerpf(b,combo.trailing+.855,pull)
	var lift=.047+.09*sin(time*3.5)+.214*action-.138*drop
	lift=lerpf(lift,.086+.114*pump+.043*returning,sprint*(1.-action))
	var shoulder=poses.Chest.basis*Basis(Z,s*lift)
	_pose(k+"Shoulder",shoulder)
	var direction=lerpf(1.22*yaw,PI*.5*look,action)
	direction=lerpf(direction,1.47*yaw+.118*s*returning,sprint*(1.-action))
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
		gear.place(wrist,axis,plane*aim2*Z,firing,reach,grip,sword_angle,game.facing,pull,combo.stage,combo.elapsed)
