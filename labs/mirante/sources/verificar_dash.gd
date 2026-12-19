extends SceneTree
## Entrada, impulso, postura e recuperação a 60 Hz.
var errors := 0
var room

func _initialize():
	call_deferred("run")

func key(code, down):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func verify(ok,label):
	print(("OK " if ok else "FALHA ")+label)
	if not ok: errors+=1

func steps(n):
	for i in n: await physics_frame

func trial(direction,airborne):
	if room: room.queue_free()
	room=load("res://mirante.tscn").instantiate()
	root.add_child(room)
	var label=("ar" if airborne else "solo")+(" à direita" if direction>0 else " à esquerda")
	var code=KEY_D if direction>0 else KEY_A
	room.player.position.x=-4.5*direction
	key(code,true)
	await steps(25)
	if airborne:
		tap(KEY_Z)
		await steps(16)
	var start=room.player.position
	tap(KEY_X)
	var steady=true
	var straight=true
	var anchored=true
	var balanced=true
	var frames=0
	var peak=0.
	var last=start
	var first=0.
	for i in 13:
		await physics_frame
		var now=room.player.position
		var delta_x=(now.x-last.x)*direction
		if i==0: first=delta_x
		peak=maxf(peak,delta_x)
		last=now
		steady=steady and absf(now.y-start.y)<.0001 and delta_x>0.
		if not room.jets.visible: continue
		var a=room.animator
		for side in ["L","R"]:
			var foot=a.poses[side+"Foot"]
			var nozzle=room.jets.nozzles[side]
			var sole=room.player.to_global(foot*Vector3(0,-.157,.064))
			anchored=anchored and nozzle.global_position.distance_to(sole)<.0001
			anchored=anchored and nozzle.global_basis.x.dot(-foot.basis.y)>.999
			if a.rush>.95:
				straight=straight and nozzle.global_basis.x.x*direction<-.85
				straight=straight and (foot.origin.x-a.poses.Hip.origin.x)*direction<-.19
		if a.rush>.95:
			frames+=1
			var p=a.poses
			balanced=balanced and (p.Head.origin.x-p.Hip.origin.x)*direction>.42
			balanced=balanced and p.Head.basis.z.x*direction>.68
			balanced=balanced and absf(p.LFoot.origin.y-p.RFoot.origin.y)>.1
	verify(steady and absf((last.x-start.x)*direction-2.795)<.001,"Alcance e altura física "+label)
	verify(peak>first*1.5 and peak>.25,"Pico de impulso "+label)
	verify(anchored and frames>=5,"Dois emissores nas solas "+label)
	verify(straight and balanced,"Postura de voo, olhar e exaustão "+label)
	await steps(1)
	verify(absf(room.speed_x-direction*room.RUN_SPEED)<.001,"Saída em velocidade "+label)
	await steps(4)
	verify(not room.jets.visible and room.animator.rush<.001,"Desligamento "+label)
	tap(KEY_X)
	verify(room.dash==0.,"Recarga "+label)
	key(code,false)
	if airborne:
		await steps(16)
		tap(KEY_X)
		verify(room.air>0. and room.dash==0.,"Bloqueio de segundo impulso aéreo "+label)
		await steps(39)
		verify(room.air==0. and room.dash_air,"Pouso rearma o dash "+label)

func run():
	for direction in [1,-1]:
		await trial(direction,false)
		await trial(direction,true)
	key(KEY_D,true)
	tap(KEY_X)
	await steps(5)
	verify(room.facing==1 and room.animator.look==1. and room.dash>0.,"Inversão no quadro do impulso")
	key(KEY_D,false)
	await steps(22)
	verify(not room.jets.visible and room.speed_x==0.,"Parada após soltar a direção")
	print("Falhas ",errors)
	quit(1 if errors else 0)
