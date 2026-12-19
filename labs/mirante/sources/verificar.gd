extends SceneTree
var errors = 0
var room
func _initialize():
	call_deferred("check")
func key(code,down):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func tap(code):
	key(code,true)
	key(code,false)
func verify(cond,label):
	print(("OK " if cond else "FALHA ")+label)
	if not cond: errors+=1
func steps(total):
	for i in range(total):
		await physics_frame
func check():
	room=load("res://mirante.tscn").instantiate()
	root.add_child(room)
	await steps(3)
	var start=room.player.position.x
	key(KEY_D,true)
	await steps(14)
	key(KEY_D,false)
	verify(room.player.position.x>start,"D para direita")
	key(KEY_A,true)
	await steps(16)
	key(KEY_A,false)
	verify(room.player.position.x<start and room.facing==-1,"A para esquerda")
	tap(KEY_Z)
	await steps(6)
	verify(room.air>.2,"Salto")
	tap(KEY_X)
	await steps(4)
	verify(room.counts.air==1,"Dash aéreo")
	await steps(65)
	verify(room.air==0,"Pouso")
	tap(KEY_X)
	await steps(6)
	verify(room.counts.ground==1,"Dash terrestre")
	await steps(36)
	key(KEY_J,true)
	await steps(3)
	key(KEY_J,false)
	verify(room.pieces["Buster"].visible and not room.pieces["NearHand"].visible and room.counts.shot==1,"Canhão no punho")
	await steps(28)
	tap(KEY_K)
	await steps(10)
	verify(room.blade.visible and not room.pieces["Buster"].visible,"Lâmina")
	tap(KEY_V)
	await steps(2)
	verify(room.close,"Close")
	tap(KEY_V)
	await steps(2)
	verify(room.wide,"Vista ampla")
	tap(KEY_V)
	await steps(2)
	verify(not room.wide and not room.close,"Vista inicial")
	tap(KEY_H)
	await steps(2)
	verify(not room.hud.visible,"Ocultar interface")
	print("Falhas ",errors)
	quit(1 if errors else 0)
