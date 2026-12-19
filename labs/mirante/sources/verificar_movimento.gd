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

func exercise():
	game=load("res://mirante.tscn").instantiate()
	root.add_child(game)
	await advance(2)
	check(game.animator.skin.get_bone_count()==21,"Malha articulada em 21 ossos")
	for dir in [KEY_D,KEY_A]:
		contacts={"R":0,"L":0}
		key(dir,true)
		await advance(74)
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
			var axis=g.tip-g.edge
			check(axis.normalized().dot(g.hilt.basis.x)>.999 and absf(g.edge.distance_to(g.hilt.global_position)-.294)<.001,"Lâmina no emissor")
			await advance(7)
			if stage==3:
				axis=g.tip-g.edge
				check(axis.x*game.facing>1.5 and abs(axis.y)<.04,"Estocada final horizontal")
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
