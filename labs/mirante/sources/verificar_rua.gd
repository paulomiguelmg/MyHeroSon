extends SceneTree
## Transição por Tab e percurso realista na primeira tela.
var errors := 0

func _initialize():
	call_deferred("check")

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

func check():
	change_scene_to_file("res://mirante.tscn")
	await scene_changed
	await steps(3)
	tap(KEY_TAB)
	await scene_changed
	await steps(3)
	var rua=current_scene
	verify(rua.street and rua.player.position.x < -8., "Tab abre a rua no ponto inicial")
	key(KEY_D,true)
	await steps(150)
	verify(is_equal_approx(rua.player.position.x,rua.LEFT-rua.RADIUS), "A barreira bloqueia a corrida")
	tap(KEY_X)
	await steps(18)
	verify(rua.player.position.x<rua.LEFT, "Dash não atravessa a barreira")
	tap(KEY_Z)
	await steps(21)
	key(KEY_D,false)
	await steps(32)
	verify(is_equal_approx(rua.player.position.y,rua.HEIGHT) and rua.air==0, "Pouso no topo")
	key(KEY_D,true)
	await steps(26)
	key(KEY_D,false)
	await steps(26)
	verify(rua.player.position.x>rua.RIGHT_EDGE and rua.player.position.y==0, "Saída do obstáculo")
	rua.player.position.x=rua.drone.position.x-1.12
	rua.drone.direction=-1
	rua.drone.phase=0
	rua.drone.cooldown=0.
	var health=rua.health
	await steps(12)
	verify(rua.health==health and rua.drone.warning.light_energy>0., "Aviso antes do ataque")
	await steps(25)
	verify(rua.health==health-2, "Dano único na investida")
	rua.player.position.x=rua.drone.position.x-1.72
	for ticks in [14,18,55]:
		tap(KEY_K)
		await steps(ticks)
	verify(rua.hits==3 and not rua.drone.visible,"Combo derrota o soldado")
	key(KEY_D,true)
	await steps(107)
	key(KEY_D,false)
	verify(rua.complete,"Chegada ao lado direito")
	tap(KEY_R)
	await scene_changed
	verify(current_scene.street and current_scene.health==6 and current_scene.drone.visible,"Reiniciar repõe soldado e vida")
	tap(KEY_TAB)
	await scene_changed
	verify(not current_scene.street,"Tab retorna ao Mirante")
	quit(1 if errors else 0)
