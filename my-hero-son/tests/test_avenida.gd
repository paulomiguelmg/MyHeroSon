extends Node
## Verifica a sala com os seis inimigos ativos e a Forma Base.
const AVENUE := preload("res://levels/rooms/room_city_02.tscn")
const GUARD := preload("res://entities/enemies/via_norte/vigia.gd")
const BATTERY := preload("res://entities/enemies/via_norte/bateria.gd")
var _room: Room
var _hero: Player
var _shots := 0
var _failures := 0


func _ready() -> void:
	GameState.save_path = "user://avenue_%d.save" % OS.get_process_id()
	_open()
	for entry in ["EntryFromCity01","EntryFromCity03","EntryFromPolice"]:
		var marker := _room.get_node(entry) as Marker2D
		_hero.position = marker.position
		await _frames(110)
		_check(_shots == 0 and _hero.get_health().current_health == _hero.get_health().max_health,
				"entrada segura em " + entry)
	await _close()
	# A base da torre central e a extremidade da viga escondem o peito.
	for cover: Vector2 in [Vector2(674,208),Vector2(1030,160)]:
		_open()
		_hero.position = cover
		await _frames(85)
		_check(_shots == 0,"cobertura bloqueia a mira em %s" % cover)
		await _close()
	for i in 3:
		_open()
		var battery := _room.get_node("Turret%d" % (i+1)) as BATTERY
		_hero.position = [Vector2(176,240),Vector2(566,176),Vector2(1060,160)][i]
		await _frames(18)
		_check(battery != null and battery._remaining > 0 and _shots == 0,
				"aviso antes do disparo da torre %d" % (i+1))
		await _frames(41)
		_check(_shots == [1,2,2][i],"rajada da torre %d, disparos %d" % [i+1,_shots])
		await _close()
		_open()
		var guard := _room.get_node("SoldierWalker%d" % (i+1)) as GUARD
		_hero.position = guard.position - Vector2(62,0)
		var health := _hero.get_health()
		await _frames(10)
		_check(guard.get_phase() == SoldierWalker.Phase.WINDUP and health.current_health == health.max_health,
				"vigia %d prepara o punho antes do golpe" % (i+1))
		await _frames(32)
		_check(health.current_health == health.max_health - 2,"vigia %d acerta uma vez" % (i+1))
		await _close()
	for id in Audio.get_sound_ids():
		Audio.stop(id)
	OS.delay_msec(240)
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	print("RESULTADO: ", "TUDO PASSOU" if _failures == 0 else "FALHOU")
	get_tree().quit(int(_failures > 0))


func _open() -> void:
	_room = AVENUE.instantiate()
	add_child(_room)
	_hero = _room.player
	_hero.hit_stop_enabled = false
	_shots = 0
	_room.child_entered_tree.connect(_record)


func _close() -> void:
	_room.queue_free()
	await get_tree().process_frame


func _record(node: Node) -> void:
	if node is Projectile:
		_shots += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print("PASSOU: " if ok else "FALHOU: ", label)
