extends SceneTree
## Execute com --fixed-fps 60. Exercita a entrada e a colisão reais da cena.
var room
var errors := 0

func _initialize():
	call_deferred("check")

func key(code, down, echo = false):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code):
	key(code, true)
	key(code, false)

func steps(total):
	for i in total:
		await physics_frame

func verify(ok, label):
	print(("OK " if ok else "FALHA ")+label)
	if not ok: errors += 1

func setup_target(direction, distance):
	if room: room.queue_free()
	room = load("res://mirante.tscn").instantiate()
	root.add_child(room)
	room.facing = direction
	room.drone.position.x = room.player.position.x + direction*distance
	# O drone deve sobreviver ao remate para detectar dano duplicado.
	room.drone_hp = 6
	await steps(12)

func chain(direction):
	await setup_target(direction, 1.7)
	var label := "direita" if direction > 0 else "esquerda"
	var stages := []
	var trails := {}
	var min_bend := 180.
	var arc := 0
	var lowest := INF
	var damage := []
	var last_hp := 6
	var start_x = room.player.position.x
	for i in 96:
		# Um quarto toque durante o remate não deve iniciar outro combo.
		if i in [0, 12, 32, 55]: tap(KEY_K)
		await physics_frame
		if room.gear._trail.mesh.get_surface_count()>0:
			trails[room.combo.stage]=true
		if room.combo.weight>.98:
			var p=room.animator.poses
			var upper:Vector3=p.RForearm.origin-p.RArm.origin
			var lower:Vector3=p.RHand.origin-p.RForearm.origin
			var bend=rad_to_deg(atan2(upper.cross(lower).z*direction,upper.dot(lower)))
			min_bend=minf(min_bend,bend)
			lowest=minf(lowest,room.gear.tip.y)
			if room.combo.stage==3:
				var axis:Vector3=room.gear.tip-room.gear.edge
				if arc==0 and axis.x*direction<-.5 and axis.y>.5: arc=1
				if arc==1 and axis.x*direction>1.35: arc=2
				if arc==2 and axis.y<-.3: arc=3
		if room.drone_hp != last_hp:
			stages.append(room.combo.stage)
			damage.append(last_hp - room.drone_hp)
			last_hp = room.drone_hp
	verify(min_bend>10.,"Cotovelo sem inversão, %s (%.1f°)"%[label,min_bend])
	verify(arc==3 and lowest>0.,"Remate de trás para baixo sem atravessar o piso, "+label)
	verify(trails.has(1) and trails.has(2) and trails.has(3),"Rastro nos três golpes, "+label)
	verify(room.gear._trail.mesh.get_surface_count()==0,"Rastro dissipado, "+label)
	verify(stages == [1, 2, 3] and room.hits == 3, "Impacto único por golpe, %s %s" % [label, stages])
	verify(damage == [1, 1, 3], "Dano por golpe, %s %s" % [label, damage])
	verify(room.counts.blade == 3 and room.combo.stage == 0 and not room.blade.visible,
		"Fim após três golpes, "+label)
	verify((room.player.position.x - start_x)*direction > .5, "Avanço, "+label)

func check():
	await chain(1)
	await chain(-1)
	await setup_target(1, 4.)
	tap(KEY_K)
	await steps(12)
	tap(KEY_K)
	await steps(18)
	tap(KEY_K)
	await steps(60)
	verify(room.counts.blade == 3 and room.hits == 0, "Combo fora de alcance")
	await setup_target(1, 1.7)
	key(KEY_K, true)
	for i in 8:
		await steps(9)
		key(KEY_K, true, true)
	key(KEY_K, false)
	verify(room.counts.blade == 1 and room.hits == 1 and room.combo.stage == 0, "Segurar K não repete")
	tap(KEY_K)
	await steps(4)
	verify(room.combo.stage == 1 and not room.combo.pending, "Janela expirada reinicia o primeiro corte")
	tap(KEY_K)
	verify(room.combo.pending, "Segundo toque enfileirado")
	var hits = room.hits
	tap(KEY_X)
	await steps(3)
	verify(room.dash > 0. and room.combo.stage == 0 and not room.combo.pending and not room.blade.visible,
		"Dash cancela a espada e a fila")
	await steps(35)
	verify(room.hits == hits and room.counts.blade == 2, "Golpe cancelado não acerta nem continua")
	print("Falhas ", errors)
	quit(1 if errors else 0)
