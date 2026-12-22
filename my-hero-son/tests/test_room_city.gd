extends Node

## Teste automático da fase de entrada (room_city_01):
##   godot --headless --path my-hero-son res://tests/test_room_city.tscn
## Confere: o chão é um TileMapLayer com colisão na camada world, o herói e
## os soldados nascem em pé no chão, cada torre está apoiada num tile, a
## porta leva ao Tigre e a câmera fica presa na sala.

const ROOM_SCENE: PackedScene = preload("res://levels/rooms/room_city_01.tscn")
const WORLD_LAYER: int = 1
## Quadros de física para tudo assentar no chão.
const SETTLE_FRAMES: int = 30

var _failures: int = 0


func _ready() -> void:
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var room: Room = ROOM_SCENE.instantiate() as Room
	add_child(room)
	var ground: TileMapLayer = room.get_node("Ground") as TileMapLayer
	_check(ground != null and ground.get_used_cells().size() > 100, "o chão é um TileMapLayer com tiles")
	_check(ground.tile_set.get_physics_layer_collision_layer(0) == WORLD_LAYER,
		"o TileSet tem colisão na camada 1 (world)")
	_check(ground.tile_set.tile_size == Vector2i(16, 16), "tiles de 16x16")

	await _physics_frames(SETTLE_FRAMES)
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	_check(player.is_on_floor(), "o herói nasce em pé no chão (y %.0f)" % player.global_position.y)

	var soldiers: int = 0
	var turrets: int = 0
	for child: Node in room.get_children():
		if child is SoldierWalker:
			_check(child.position.x < 960 or child.position.x > 1552, "patrulha fora do viaduto e farol")
			soldiers += 1
			var walker: SoldierWalker = child as SoldierWalker
			_check(walker.is_on_floor(), "%s em pé no chão" % walker.name)
		elif child is Turret:
			_check(absf(child.position.x - 1216) > child.sight_range + 96, "viaduto fora da mira da torre")
			turrets += 1
			var below: Vector2i = ground.local_to_map(ground.to_local(child.global_position + Vector2(0, 8)))
			_check(ground.get_cell_source_id(below) != -1, "%s apoiada num tile" % child.name)
	_check(soldiers >= 4 and turrets >= 2, "a fase tem soldados (%d) e torres (%d)" % [soldiers, turrets])

	# Bordas em 1120 e 1312, topo em 224 e asfalto em 352.
	for x in range(70, 82):
		_check(ground.get_cell_source_id(Vector2i(x, 14)) != -1
				and ground.get_cell_source_id(Vector2i(x, 13)) == -1, "pouso livre na coluna %d" % x)
	_check(room.get_node("Checkpoint").entry_id == &"middle", "farol preserva o retorno middle")

	var door: SceneDoor = room.get_node("ExitDoor") as SceneDoor
	_check(ResourceLoader.exists(door.target_scene), "a porta leva a uma cena que existe")

	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	_check(camera.limit_right == room.camera_limits.end.x, "câmera presa na sala")
	room.queue_free()


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASSOU: " + label)
	else:
		_failures += 1
		print("FALHOU: " + label)
