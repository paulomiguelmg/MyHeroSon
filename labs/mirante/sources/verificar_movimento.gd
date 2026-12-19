extends SceneTree
## Valida o movimento em espaço de mundo, inclusive a troca de direção.
var game
var failures := 0
var previous := {}
var contacts := {"R":0,"L":0}
var worst_slide := 0.
var worst_level := 0.
var worst_stretch := 0.
var max_stride := 0.
var max_bend := 0.

func _initialize():
	call_deferred("exercise")

func key(code, down):
	var input := InputEventKey.new()
	input.keycode = code
	input.pressed = down
	Input.parse_input_event(input)
	Input.flush_buffered_events()

func check(pass_check:bool, message:String):
	print(("OK " if pass_check else "FALHA ")+message)
	if not pass_check: failures+=1

func inspect_pose():
	var a=game.animator
	var rest=a.rest
	var p=a.poses
	for side in ["R","L"]:
		var ankle:Vector3=p[side+"Foot"].origin+game.player.position
		if a.foot_planted[side]:
			worst_level=maxf(worst_level,absf(ankle.y-.159))
			if previous.has(side):
				worst_slide=maxf(worst_slide,absf(ankle.x-previous[side]))
				contacts[side]+=1
			previous[side]=ankle.x
		else:
			previous.erase(side)
	for link in a.link:
		var parent=a.skin.get_bone_parent(a.link[link])
		if parent<0: continue
		var name=a.skin.get_bone_name(parent)
		var length=rest[link].distance_to(rest[name])
		worst_stretch=maxf(worst_stretch,absf(length-p[link].origin.distance_to(p[name].origin)))
	max_stride=maxf(max_stride,absf(p.LFoot.origin.x-p.RFoot.origin.x))
	max_bend=maxf(max_bend,absf(p.LFoot.origin.y-p.RFoot.origin.y))

func advance(n):
	for i in n:
		await physics_frame
		inspect_pose()

# Com a velocidade estabilizada, separar o apoio da fase com as duas botas no ar.
# Medir em relação ao quadril evita confundir a inclinação com o avanço do jogador.
func inspect_run():
	var hips:Array[float]=[]
	var angles:Array[float]=[]
	var stance := 0.
	var flight := 0.
	var grounded := 0
	var opposed := 0
	var extended := 0
	var toe_up := {"R":0,"L":0}
	var lowest_pitch := 90.
	var last_shin := {}
	var max_rotation := {"L":0., "R":0.}
	var min_separation := INF
	var recovery := {"R":0,"L":0}
	# Dois ciclos completos a 60 Hz, incluindo os apoios breves da corrida.
	for i in 69:
		await advance(1)
		var a=game.animator
		var p=a.poses
		var spine:Vector3=p.Neck.origin-p.Hip.origin
		var angle=rad_to_deg(atan2(spine.x*game.facing,spine.y))
		hips.append(p.Hip.origin.x)
		angles.append(angle)
		if a.foot_planted.R or a.foot_planted.L:
			stance+=angle
			grounded+=1
		else:
			flight+=angle
		# As pernas trocam de profundidade apenas quando Miguel vira.
		var separation=(p.RShin.origin.z-p.LShin.origin.z)*game.facing
		min_separation=minf(min_separation,separation)
		# Na abertura da canela, medir o eixo da bota no espaço do jogador.
		for side in ["L","R"]:
			var shin:Quaternion=p[side+"Shin"].basis.get_rotation_quaternion()
			if last_shin.has(side):
				var rotation=rad_to_deg(shin.angle_to(last_shin[side]))
				max_rotation[side]=maxf(max_rotation[side],rotation)
			last_shin[side]=shin
			var cycle=fposmod(a.step+(.5 if side=="R" else 0.),1.)
			# O calcanhar de trás chega perto do quadril ainda em suspensão.
			if cycle>=.39 and cycle<=.45 and not a.foot_planted.R and not a.foot_planted.L:
				if p.Hip.origin.y-p[side+"Foot"].origin.y<.17:
					recovery[side]+=1
			if cycle>=.825 and cycle<=.91:
				var axis:Vector3=p[side+"Foot"].basis.z
				var pitch=rad_to_deg(atan2(axis.y,axis.x*game.facing))
				lowest_pitch=minf(lowest_pitch,pitch)
				toe_up[side]+=1
		var feet=p.LFoot.origin.x-p.RFoot.origin.x
		if absf(feet)>.45:
			extended+=1
			if feet*(p.LHand.origin.x-p.RHand.origin.x)<0.:
				opposed+=1
	check(min_separation>.06,"Joelhos mantêm a ordem em profundidade, mínimo %.3f"%min_separation)
	for side in ["L","R"]:
		check(max_rotation[side]<25.,"Giro máximo da canela %s a 60 Hz %.2f°"%[side,max_rotation[side]])
	check(recovery.R>=3 and recovery.L>=3,"Recolhimento dos calcanhares antes do contato")
	check(angles.size()-grounded>=28,"Suspensão em %d de %d quadros"%[angles.size()-grounded,angles.size()])
	check(toe_up.R>1 and toe_up.L>1 and lowest_pitch>26.,
		"Ponta das duas botas elevada antes do contato, mínimo %.1f°"%lowest_pitch)
	var tilt=angles.max()-angles.min()
	check(hips.max()-hips.min()>.02, "Quadril transfere o peso durante a passada")
	check(tilt>6. and tilt<15., "Variação da inclinação do tronco %.2f°"%tilt)
	check(grounded>0 and grounded<angles.size() and stance/grounded>flight/(angles.size()-grounded)+2.,
		"Peito inclina no apoio e abre no impulso")
	check(extended>10 and opposed>=extended*.9, "Braço oposto conduz a passada %d/%d"%[opposed,extended])

func exercise():
	game=load("res://mirante.tscn").instantiate()
	root.add_child(game)
	await advance(2)
	check(game.animator.skin.get_bone_count()==21,"Malha articulada em 21 ossos")
	for dir in [KEY_D,KEY_A]:
		contacts={"R":0,"L":0}
		key(dir,true)
		await advance(24)
		await inspect_run()
		key(dir,false)
		check(contacts.R>14 and contacts.L>14,"Apoio nos dois pés "+str(contacts))
		await advance(24)
		key(KEY_J,true)
		await advance(1)
		key(KEY_J,false)
		await advance(6)
		check(game.shot>0 and game.gear.gun.visible and abs(game.gear.gun.basis.x.normalized().x-game.facing)<.01,"Toque breve e eixo do canhão")
		await advance(26)
		for stage in [1,2,3]:
			key(KEY_K,true)
			await advance(1)
			key(KEY_K,false)
			await advance(12)
			var g=game.gear
			check(g.hilt.visible and g.blade.visible and not g.gun.visible and g.hilt.position.distance_to(game.animator.poses.RHand.origin)<.15,"Cabo na mão, golpe %d"%stage)
			# O tamanho da luva é a referência, independentemente da câmera.
			var bounds:AABB=g.hilt.get_child(0).get_aabb()
			for part in g.hilt.get_children():
				bounds=bounds.merge(part.transform*part.get_aabb())
			check(bounds.size.x<.52 and absf(bounds.get_center().x)<.025,"Cabo compacto e centrado na palma")
			check(absf(g.tip.distance_to(g.hilt.global_position)-1.884)<.002,"Alcance total da espada")
			var axis=g.tip-g.edge
			check(axis.normalized().dot(g.hilt.basis.x)>.999 and absf(g.edge.distance_to(g.hilt.global_position)-g.EMITTER)<.001,"Lâmina no emissor")
			await advance(7)
			if stage==3:
				axis=g.tip-g.edge
				check(axis.x*game.facing>.65 and axis.y<-.3,"Remate termina à frente e abaixo da mão")
		await advance(25)
		key(KEY_CTRL,true)
		key(dir,true)
		await advance(54)
		check(is_equal_approx(absf(game.speed_x),game.WALK_SPEED),"Caminhada controlada")
		key(KEY_CTRL,false)
		await advance(16)
		key(dir,false)
		await advance(20)
	check(max_stride>.56 and max_bend>.24,"Amplitude da passada e flexão dos joelhos")
	check(worst_slide<.001,"Deslizamento horizontal máximo %.8f"%worst_slide)
	check(worst_level<.001,"Variação vertical no apoio pleno %.8f"%worst_level)
	check(worst_stretch<.0001,"Variação máxima do comprimento entre articulações %.8f"%worst_stretch)
	print("Falhas ",failures)
	quit(1 if failures else 0)
