extends Node

const HALL = preload("res://levels/rooms/room_jungle_01.tscn")
const Phase = CasinoWaiter.Phase
var room: Room
var hero: Player
var waiter: CasinoWaiter
var errors := 0


func _ready() -> void:
	GameState.save_path = "user://test_jungle_royale.json"
	GameState.reset()
	for side in [-1, 1]:
		await _flight(side, 0)
		await _flight(side, 1)
		await _flight(side, 2)
	await _cancel()
	await _sign()
	await _cover()
	await _flower()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("RESULTADO: ", "TUDO PASSOU" if not errors else "%d FALHAS" % errors)
	get_tree().quit(1 if errors else 0)


func _open(x: int) -> void:
	room = HALL.instantiate()
	add_child(room)
	hero = room.player
	waiter = room.get_node("Garcom1")
	hero.position = Vector2(x, 272)
	await _frames(3)


func _close() -> void:
	Input.action_release(&"jump")
	room.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
	print("PASSOU: " if ok else "FALHOU: ", message)


func _flight(side: int, jumps: int) -> void:
	await _open(303 + side * 116)
	var hp := hero.get_health()
	var before := hp.current_health
	var launched := false
	var caught := false
	var hit_on_way_out := false
	var first := false
	var second := false
	var hold := 0
	for frame in 192:
		if jumps > 0 and not first and waiter.phase == Phase.WINDUP and waiter.elapsed >= 0.46:
			first = true
			hold = 23
		if jumps > 1 and not second and waiter.phase == Phase.BACK and waiter.elapsed >= 0.12:
			second = true
			hold = 23
		if hold > 0:
			Input.action_press(&"jump")
			hold -= 1
		else:
			Input.action_release(&"jump")
		if waiter.phase == Phase.OUT and not launched:
			launched = true
			_check(waiter.facing == side and waiter.tray.position.distance_to(waiter.palm()) < 1, "soltura na mão")
		if waiter.phase == Phase.OUT and hp.current_health < before:
			hit_on_way_out = true
		if waiter.phase == Phase.RECOVER:
			caught = not waiter.tray.active and waiter.tray.position.distance_to(waiter.palm()) < 1
			break
		await _frames(1)
	var damage := before - hp.current_health
	_check(launched and caught and damage == (0 if jumps == 2 else 1) and hit_on_way_out == (jumps == 0),
		"lado %d, %d saltos, dano %d, atingiu na ida %s, captura %s" % [side, jumps, damage, hit_on_way_out, caught])
	await _close()


func _cancel() -> void:
	await _open(150)
	await _frames(57)
	var tray := waiter.tray
	var before := hero.get_health().current_health
	_check(waiter.phase == Phase.OUT and tray.active, "bandeja lançada")
	waiter.health.take_damage(4, hero.global_position)
	_check(not tray.active, "a derrota desarma o disco no mesmo passo")
	await _frames(90)
	_check(not is_instance_valid(tray) and hero.get_health().current_health == before, "sucata inofensiva")
	await _close()


func _sign() -> void:
	await _open(548)
	var sign_node = room.get_node("Letreiro")
	var hp := hero.get_health()
	var before := hp.current_health
	await _frames(18)
	_check(sign_node.piece.rotation > 0.1 and not sign_node.hit.active, "a fixação direita cede antes de o letreiro causar dano")
	var y: float = sign_node.piece.position.y
	get_tree().paused = true
	for i in 8:
		await get_tree().process_frame
	get_tree().paused = false
	_check(sign_node.state == sign_node.State.WARNING and sign_node.piece.position.y == y and hp.current_health == before, "aviso sem dano congela na pausa")
	await _frames(33)
	_check(sign_node.state == sign_node.State.FALLING and sign_node.hit.active, "o perigo acompanha a placa em queda")
	await _frames(43)
	_check(sign_node.state == sign_node.State.LANDED and not sign_node.hit.active and hp.current_health == before - 2, "queda com um único impacto")
	hero.position = Vector2(548, 192)
	hero.velocity = Vector2.ZERO
	await _frames(90)
	_check(absf(hero.position.y - 240) < 1 and hp.current_health == before - 2, "peça pousada sustenta a volta e não volta a ferir")
	await _close()


func _flower() -> void:
	await _open(780)
	# Isole a trajetória do recuo por dano. O impacto é verificado em _cover.
	hero.get_health().invulnerable = true
	hero.position = Vector2(780, 160)
	var flower := room.get_node("FlorDaFortuna") as JungleSpitter
	var shots: Array[Vector2] = []
	room.child_entered_tree.connect(func(node: Node):
		if node is SpitterSeed:
			shots.append(node.velocity)
	)
	_check(flower.hurtbox.shielded and flower.health.current_health == 4, "Flor da Fortuna protegida no início")
	await _frames(32)
	_check(flower.is_warning() and flower.is_open() and shots.is_empty(), "aviso antes da rajada")
	await _frames(16)
	var chip := room.get_node_or_null("Ficha") as SpitterSeed
	var from := flower.get_mouth_position()
	var chest := hero.global_position - Vector2.DOWN * JungleSpitter.TARGET_CHEST_HEIGHT
	_check(chip != null and chip.hitbox.damage == 2 and chip.fall_gravity == 0.0
		and chip.velocity.normalized().dot(from.direction_to(chest)) > 0.999, "primeira ficha em linha reta no peito")
	hero.position = Vector2(800, 272)
	await _frames(15)
	_check(is_instance_valid(chip) and not shots.is_empty() and chip.velocity == shots[0], "a ficha no ar não persegue")
	hero.position = Vector2(1040, 272)
	await _frames(19)
	_check(shots.size() == 3 and shots[1].x < 0 and shots[1].y > 0 and shots[2].x > 0
		and shots[2].y > 0, "ajusta altura e vira para o outro lado entre disparos")
	_check(flower.is_open(), "janela de contra-ataque após o terceiro disparo")
	await _frames(30)
	_check(not flower.is_open() and shots.size() == 3, "fechamento restaura o escudo")
	await _close()


func _cover() -> void:
	await _open(800)
	var shots: Array[Vector2] = []
	room.child_entered_tree.connect(func(node: Node):
		if node is SpitterSeed:
			shots.append(node.velocity)
	)
	var hp := hero.get_health()
	var before := hp.current_health
	await _frames(50)
	hero.position = Vector2(936, 272)
	await _frames(70)
	_check(shots.size() == 1 and hp.current_health == before, "pedestal interrompe a rajada ao cortar a visão")
	hero.position = Vector2(800, 272)
	await _frames(98)
	_check(shots.size() == 4 and hp.current_health == before - 2, "volta a mirar e acerta quem fica parado embaixo")
	await _close()
