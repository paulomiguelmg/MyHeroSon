extends Node
## Exercita a guarnição real da Rua 01 e depois isola cada ataque.
const STREET := preload("res://levels/rooms/room_city_01.tscn")
var room: Room
var hero: Player
var failures := 0
var shots: Array[Vector2] = []


func _ready() -> void:
	GameState.save_path = "user://via_norte_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	room = STREET.instantiate()
	add_child(room)
	hero = room.player
	hero.hit_stop_enabled = false
	room.child_entered_tree.connect(_record)
	for i in [1,2]:
		var post := room.get_node("NorthCheckpoint%d" % i) as Node2D
		_place(post.position)
		await _frames(130)
		_check(_full() and shots.is_empty(), "farol %d seguro em espera" % i)
	await _street()
	for enemy in room.get_children():
		if enemy is Turret or enemy is SoldierWalker or enemy is PatrolDrone:
			if enemy.name not in [&"NorthGuard3", &"NorthDrone1", &"NorthBattery3"]:
				enemy.queue_free()
	await _frames(2)
	await _battery()
	await _guard()
	await _interceptor()
	room.queue_free()
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	await _frames(24)
	OS.delay_msec(200)
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	print("RESULTADO: ", "TUDO PASSOU" if failures == 0 else "FALHOU")
	get_tree().quit(int(failures > 0))


func _street() -> void:
	for entry in [&"Checkpoint", &"EntryFromCity02"]:
		var marker := room.get_node(NodePath(entry)) as Node2D
		_place(marker.position)
		await _frames(100)
		_check(_full() and shots.is_empty(), "retorno seguro em %s" % entry)
	var guard := room.get_node("SoldierWalker1") as SoldierWalker
	_place(Vector2(466,352))
	await _frames(10)
	_check(guard.get_phase() == SoldierWalker.Phase.WINDUP, "vigia avisa antes da cratera")
	_place(Vector2(6150,256))
	await _frames(52)
	_check(shots.size() == 2, "bateria das vigas dispara uma rajada dupla")
	shots.clear()
	_place(Vector2(3220,96))
	var high := room.get_node("SoldierWalker6") as SoldierWalker
	high.apply_knockback(Vector2(310,-40))
	await _frames(80)
	var landed := high.position
	await _frames(40)
	_check(high.is_on_floor() and absf(landed.y-352.) < 1. and
			high.position.distance_to(landed) < 1., "vigia derrubado assume um posto no chão")
	hero.get_health().set_current(hero.get_health().max_health)


func _battery() -> void:
	var gun := room.get_node("NorthBattery3") as Turret
	_place(Vector2(3330,96))
	await _frames(16)
	_check(shots.is_empty(), "mira antes da rajada")
	_place(Vector2(3220,96))
	await _frames(52)
	_check(shots.is_empty(), "sair do setor cancela a carga")
	_place(Vector2(3330,96))
	await _frames(16)
	var locked := Vector2.from_angle(deg_to_rad(gun.get_aim_angle()))
	_place(Vector2(3380,96))
	await _frames(60)
	_check(shots.size() == 2 and shots[0].is_equal_approx(locked) and shots[1].is_equal_approx(locked),
			"os dois pulsos conservam a direção anunciada")
	_check(hero.get_health().current_health == hero.get_health().max_health-2,
			"a rajada respeita a invencibilidade")
	_place(Vector2(3220,96))
	await _frames(82)
	hero.get_health().heal(2)


func _guard() -> void:
	var guard := room.get_node("NorthGuard3") as SoldierWalker
	_place(Vector2(3734,96))
	await _frames(8)
	_check(guard.get_phase() == SoldierWalker.Phase.WALK, "vigia aguarda a aterrissagem na pista firme")
	_place(Vector2(3880,96))
	await _frames(9)
	_check(guard.direction == 1 and guard.get_phase() == SoldierWalker.Phase.WINDUP
			and not guard.attack_hitbox.active, "vigia percebe aproximação pelas costas e prepara o golpe")
	guard.apply_knockback(Vector2(-100,-30))
	await _frames(33)
	_check(_full() and not guard.attack_hitbox.active, "recuo interrompe o soco")
	_place(Vector2(3750,96))
	await _frames(70)
	_check(guard.direction == -1 and hero.get_health().current_health == hero.get_health().max_health-2,
			"o avanço alcança um alvo a 66 px")
	_place(Vector2(3220,96))
	await _frames(55)
	hero.get_health().heal(2)


func _interceptor() -> void:
	var drone := room.get_node("NorthDrone1") as PatrolDrone
	_place(Vector2(1960,192))
	Input.action_press("move_right")
	await _frames(12)
	var mark := drone._dive_target
	_check(drone.get_mode() == PatrolDrone.Mode.WARN and mark.x > hero.position.x+35.,
			"falcão antecipa a corrida")
	Input.action_release("move_right")
	await _frames(18)
	_check(drone._dive_target == mark, "freada não desloca a mira já anunciada")
	await _frames(40)
	_check(_full() and drone.get_mode() != PatrolDrone.Mode.DIVE, "frear evita o mergulho")


func _place(at: Vector2) -> void:
	hero.position = at
	hero.velocity = Vector2.ZERO


func _record(node: Node) -> void:
	if node is Projectile:
		shots.append(node.aim_direction)


func _full() -> bool:
	return hero.get_health().current_health == hero.get_health().max_health


func _frames(count: int) -> void:
	for tick in count:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
