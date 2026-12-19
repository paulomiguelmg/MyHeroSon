extends RefCounted
## Camadas da rua, com a faixa livre em Z = 0.
var g
var sign_light
var sign_glow
var lamps := []
const INK="0f1931"
const SLATE="344763"
const STEEL="657a98"
const GOLD="ffad43"
const ICE="63ebff"

func panel(x,y,z,w,h,d,c,lit=true):
	return g.box(g,x,y,z,w,h,d,c,lit)

func label(text,x,y,z,size,color):
	var obj=Label3D.new()
	obj.text=text
	obj.font_size=100
	obj.pixel_size=size/100.
	obj.modulate=Color(color)
	obj.outline_size=0
	obj.position=Vector3(x,y,z)
	g.add_child(obj)
	return obj

func light(x,y,z,r,c,intensity):
	var node=OmniLight3D.new()
	node.position=Vector3(x,y,z)
	node.light_color=Color(c)
	node.omni_range=r
	node.light_energy=intensity
	g.add_child(node)
	return node

func build(game):
	g=game
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-35,20,0)
	sun.light_color=Color("abc6f3")
	sun.light_energy=1.09
	sun.light_cull_mask=1
	g.add_child(sun)
	var floor_mesh=panel(0,-.06,0,32,.12,4.8,SLATE)
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://asfalto.gdshader")
	floor_mesh.material_override=paint
	for i in range(-10,11):
		var x=i*1.45
		panel(x,-.33,2.35,1.42,.65,.34,SLATE)
		panel(x,-.076,2.53,1.42,.134,.095,STEEL)
		panel(x,-.37,2.53,1.16,.27,.095,INK)
		panel(x,-.29,2.59,.72,.017,.006,"6495c6",false)
		panel(x,.055,-1.6,1.42,.126,.3,STEEL)
		panel(x,.036,-3.5,1.43,.086,3.44,SLATE)
		panel(x,.36,-4.8,1.42,.6,.42,INK)
		if i%2==0:
			panel(x,.86,-4.8,.067,1.15,.094,STEEL)
			panel(x,.94,-4.8,2.89,.05,.06,STEEL)
			panel(x,1.39,-4.8,2.89,.046,.067,STEEL)
	panel(0,-2.32,2.35,32,3.36,.22,INK)
	for i in 3:
		g.rod(g,Vector3(-15,-.93-.32*i,2.58),Vector3(15,-.93-.32*i,2.58),.091,SLATE)
	for x in [-11.2,-6.67,6.67,11.4]:
		_lamp(x)
	for i in 24:
		var a=i/24.
		var b=(i+1)/24.
		g.rod(g,Vector3(-6.67+13.34*a,5.21-sin(a*PI)*.91,-2.69),Vector3(-6.67+13.34*b,5.21-sin(b*PI)*.91,-2.69),.018,INK)
	_shop()
	_barrier()
	_car()
	# Sinalização de evacuação junto ao primeiro salto.
	panel(-4.,1.81,-2.3,.09,3.42,.1,SLATE)
	panel(-4.,2.8,-2.27,1.88,.73,.126,INK)
	label(">>",-4.,2.84,-2.18,.55,GOLD)
	for s in [-1,1]:
		var x=s*11.
		panel(x,4.,-6.,5.4,8.,2.,INK)
		for i in 4:
			for j in 5:
				panel(x+(j-2)*.94,1.+i*1.78,-4.98,.76,1.3,.08,SLATE)
				panel(x+(j-2)*.94,1.51+i*1.78,-4.89,.68,.044,.08,ICE if (j+i)%3==1 else STEEL,false)
	for i in 13:
		var x=-1.3+i*.105
		panel(x,.12+abs(sin(i))*.16,-2.36+cos(i)*.28,.32,.29,.33,STEEL if i%2 else SLATE).rotation.z=i*.52
	for i in 3:
		for s in [-1,1]:
			panel(9.36+i*.37,2.62+s*.109,-1.91,.313,.089,.06,GOLD,false).rotation.z=-s*.815
	for s in [-1,1]:
		for i in 4:
			var x=s*(8.86+i*1.2)
			panel(x,3.71,-4.73,.077,7.42,.138,SLATE)
			panel(x,1.64,-4.58,.21,3.28,.32,INK)
			if i%2==0:
				panel(x,3.46,-4.44,.11,.44,.14,GOLD,false)
				g.glow(g,Vector3(x,3.46,-4.24),1.,GOLD)
		for i in 4:
			panel(11.*s,.02+i*1.78,-4.74,5.42,.122,.22,SLATE)
	# Bandas de segurança, grelhas e caixas de serviço.
	for x in [-7.33,-2.75,8.1]:
		panel(x,.032,-1.06,1.14,.045,.26,INK)
		for i in 9:
			panel(x-.48+i*.124,.062,-1.06,.042,.013,.233,STEEL)
	for x in [-8.75,8.68]:
		panel(x,.77,-3.9,1.03,1.42,.72,SLATE)
		for i in 6:
			panel(x,.63+.084*i,-3.51,.79,.041,.08,INK)
		panel(x+.21,1.31,-3.48,.29,.06,.04,GOLD,false)


func _lamp(x):
	var p=Vector3(x,4.94,-2.74)
	g.rod(g,p,Vector3(x,0,-2.74),.079,SLATE)
	g.rod(g,Vector3(x,.8,-2.74),Vector3(x,.1,-2.74),.155,STEEL)
	g.rod(g,p,Vector3(x,5.42,-1.25),.055,STEEL)
	panel(x,5.37,-1.25,.76,.19,.57,INK)
	panel(x,5.254,-1.25,.65,.052,.46,"fffbd6",false)
	g.glow(g,Vector3(x,5.23,-1.),2.35,"ffb541")
	lamps.append(light(x,4.86,-.94,6.7,"ffca82",2.7))

func _shop():
	# Loja com veneziana metálica e marquise danificada.
	panel(1.2,1.97,-5.19,5.32,3.88,1.82,INK)
	for i in 20:
		panel(1.32,.2+i*.123,-4.21,3.32,.104,.075,SLATE)
	for x in [-1.18,-.52,3.32,3.68]:
		panel(x,1.48,-4.07,.18,2.92,.24,STEEL)
	panel(1.21,2.92,-4.04,5.58,.23,1.29,SLATE)
	panel(1.21,2.82,-3.37,5.48,.054,.04,ICE,false)
	panel(1.2,3.52,-4.07,5.22,.86,.21,INK)
	label("M E R C A D O",1.26,3.54,-3.93,.454,"afffff")
	sign_light=light(1.2,2.49,-3.1,4.6,ICE,1.6)
	sign_glow=g.glow(g,Vector3(1.21,2.8,-3.28),5.,ICE)
	sign_glow.scale.y=.3
	for i in 3:
		panel(i*.85-.53,4.015,-4.71,.81,.11,.49,SLATE).rotation.z=.038*i
		panel(2.16+i*.39,4.24,-4.67,.042,.71,.08,SLATE).rotation.z=-.29*i
	panel(-.87,1.74,-3.9,.51,.64,.08,INK)
	label("24h",-.87,1.74,-3.82,.19,GOLD)
	for x in [-1.31,3.76]:
		for i in 5:
			panel(x,.29+.18*i,-3.85,.22,.087,.042,GOLD,false).rotation.z=-.44
	for i in 6:
		panel(1.25,.29+.087*i,-4.133,1.6,.056,.061,INK).rotation.z=.16


func _barrier():
	var x=56./30.
	panel(x,.53,0.,1.6,1.06,1.21,INK)
	panel(x,.52,.61,1.52,.68,.074,SLATE)
	for i in 5:
		panel(x-.56+.278*i,.54,.66,.124,.55,.025,GOLD,false).rotation.z=-.41
	for side in [-1,1]:
		panel(x+side*.722,.495,0,.136,.92,1.33,STEEL)
	panel(x,1.,0.,1.6,.132,1.34,STEEL)
	panel(x,.96,.682,1.46,.063,.021,"ffdb7e",false)

func _car():
	var car=Node3D.new()
	g.add_child(car)
	car.position=Vector3(5.47,.51,-2.49)
	car.rotation.z=-.105
	g.box(car,0,0,0,3.31,.51,1.2,"732642")
	g.box(car,0,-.19,.64,3.42,.19,.14,INK)
	g.box(car,.08,.57,0,1.75,.63,1.1,"302746")
	for side in [-1,1]:
		g.box(car,.12+side*.414,.56,.56,.773,.48,.03,INK)
		g.box(car,.12+side*.977,.55,0,.1,.85,1.17,SLATE).rotation.z=.59*side
		g.rod(car,Vector3(side*1.12,-.15,.53),Vector3(side*1.12,-.15,.78),.324,INK)
		g.rod(car,Vector3(side*1.12,-.15,.77),Vector3(side*1.12,-.15,.79),.16,STEEL)
	for i in range(-1,2):
		g.box(car,i*.7,.112,.61,.051,.17,.025,INK).rotation.z=-.67
	g.box(car,.3,.087,.615,.21,.047,.025,STEEL)
	g.box(car,1.49,.09,.617,.25,.092,.031,"adbcce")
	g.box(car,.03,.06,.632,1.46,.022,.025,"944055")
	g.box(car,-1.48,.088,.63,.31,.13,.08,"ff6447",false)
	g.glow(car,Vector3(-1.48,.088,.75),1.28,"ff3221")
	g.box(car,-1.49,.443,0,.96,.082,1.2,"642743").rotation.z=-.31

func animate(t):
	var energy=.43 if sin(t*4.6)>.96 and sin(t*68.)>0. else 1.
	sign_light.light_energy=1.65*energy
	sign_glow.scale.y=.32*energy
