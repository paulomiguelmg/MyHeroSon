extends Node

## Teste automático da fase de entrada (room_city_01):
##   godot --headless --path my-hero-son res://tests/test_room_city.tscn
## Confere: o chão é um TileMapLayer com colisão na camada world, o herói e
## os soldados nascem em pé no chão, cada torre está apoiada num tile, a
## porta leva ao Tigre e a câmera fica presa na sala.

const ROOM_SCENE: PackedScene = preload("res://levels/rooms/room_city_01.tscn")
const WORLD_LAYER: int = 1
## Espaço de cada lado até a sola mais afastada na preparação do soco.
const BRACE_HALF_WIDTH := 26.0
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
	var street_batteries := 0
	var batteries := 0
	var guards := 0
	var drones := 0
	for child: Node in room.get_children():
		if child is SoldierWalker:
			_check(child.scene_file_path == "res://entities/enemies/via_norte/vigia.tscn" and
					child.sector.x < child.position.x and child.position.x < child.sector.y,
					"%s é um vigia dentro do seu setor" % child.name)
			var x: float = child.position.x
			if x >= 992 and x <= 5392:
				guards += 1
				_check((2368 < x and x < 2768) or (3736 < x and x < 4000), "soldado em vão estável")
			else:
				_check(absf(x - 5584.) > 80., "vigia fora do farol")
				if child.position.y < 350:
					var step := ceilf(child.lunge_time * child.lunge_speed)
					var reach := BRACE_HALF_WIDTH + SoldierWalker.LUNGE_LEAN + step
					_check(x-reach >= child.sector.x and x+reach <= child.sector.y,
							"%s mantém as botas na viga durante o soco nos dois sentidos" % child.name)
			soldiers += 1
			var walker: SoldierWalker = child as SoldierWalker
			_check(walker.is_on_floor(), "%s em pé no chão" % walker.name)
		elif child is PatrolDrone:
			drones += 1
			_check(child.scene_file_path == "res://entities/enemies/via_norte/falcao.tscn" and
					child.warn_time >= .45, "falcão avisa antes de mergulhar")
		elif child is Turret:
			_check(child.scene_file_path == "res://entities/enemies/via_norte/bateria.tscn" and
					child.warn_time >= .45, "%s usa a bateria com aviso" % child.name)
			if child.name.begins_with("NorthBattery"):
				batteries += 1
				var support := false
				for span: Vector3i in room.get_node("Viaduct").SPANS:
					if child.position.x > span.x and child.position.x < span.y:
						support = child.position.y == span.z and child.sector.x >= span.x \
								and child.sector.y <= span.y and child.sector.x < child.position.x \
								and child.sector.y > child.position.x
				_check(support and child.warn_time >= .45, "%s sobre pista firme e com aviso" % child.name)
				continue
			_check(child.position.x - child.sight_range > 5392, "torre da rua não alcança o elevado")
			_check(child.sector.x > 5584 and child.sector.x < child.position.x and
					child.sector.y > child.position.x and child.sector.y < 7232,
					"setor de tiro fora do farol e da entrada da Cidade 02")
			street_batteries += 1
			var below := PhysicsRayQueryParameters2D.create(child.global_position + Vector2.UP*2,
					child.global_position + Vector2.DOWN*8, WORLD_LAYER)
			var support := room.get_world_2d().direct_space_state.intersect_ray(below)
			_check(not support.is_empty() and absf(support.position.y-child.global_position.y)<1.,
					"%s apoiada em piso firme" % child.name)
	_check(guards == 4 and drones == 3 and batteries == 3, "quatro vigias, três falcões e três baterias no elevado")
	_check(soldiers - guards == 5 and street_batteries == 2, "cinco vigias e duas baterias fora do elevado")

	# Conferir o mundo físico. A via precisa de rampas e duas rupturas de verdade.
	var space := room.get_world_2d().direct_space_state
	for sample in [Vector2(602,352), Vector2(634,389), Vector2(704,406), Vector2(765,383), Vector2(806,352)]:
		var ray := PhysicsRayQueryParameters2D.create(Vector2(sample.x,320), Vector2(sample.x,448), WORLD_LAYER)
		var hit := space.intersect_ray(ray)
		_check(not hit.is_empty() and hit.position.distance_to(sample)<1., "asfalto e fundo da cratera em %s" % sample)
	for sample: Vector2 in [Vector2(1248,272), Vector2(1600,192), Vector2(3380,96),
			Vector2(2072,192), Vector2(2420,96), Vector2(5024,224)]:
		var ray := PhysicsRayQueryParameters2D.create(Vector2(sample.x,-128), Vector2(sample.x,360), WORLD_LAYER)
		var hit := space.intersect_ray(ray)
		_check(not hit.is_empty() and hit.position.distance_to(sample)<1., "pista e rampas em %s" % sample)
	for x in [1848,2280,2980,3640,4210]:
		var ray := PhysicsRayQueryParameters2D.create(Vector2(x,-128), Vector2(x,600), WORLD_LAYER)
		_check(space.intersect_ray(ray).is_empty(), "sem piso no fundo em %d" % x)
		ray.collision_mask = 256
		_check(space.intersect_ray(ray).is_empty() == (x in [2280,3640]), "laje ou vão livre em %d" % x)
	for i in [1,2]:
		_check(room.get_node("NorthCheckpoint%d" % i).entry_id == StringName("north_%d" % i),
				"retorno no elevado %d" % i)
	_check(room.get_node("Checkpoint").entry_id == &"middle", "farol preserva o retorno middle")

	var wall := PhysicsRayQueryParameters2D.create(Vector2(6480,180), Vector2(6550,180), WORLD_LAYER)
	_check(space.intersect_ray(wall).is_empty(), "sem parede suspensa na passagem")
	for panel in room.get_node("Viaduct").panels:
		var ray := PhysicsRayQueryParameters2D.create(panel.position+Vector2.UP*4,
				panel.position+Vector2.DOWN*160, WORLD_LAYER)
		_check(space.intersect_ray(ray).is_empty(), "sem piso sob %s" % panel.name)

	var door: SceneDoor = room.get_node("ExitDoor") as SceneDoor
	_check(ResourceLoader.exists(door.target_scene), "a porta leva a uma cena que existe")

	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	_check(camera.limit_right == room.camera_limits.end.x, "câmera presa na sala")
	var guard := room.get_node("NorthGuard1") as SoldierWalker
	guard.position = Vector2(2740,96)
	guard.apply_knockback(Vector2(380.,-60.))
	var drone := room.get_node("NorthDrone1") as PatrolDrone
	player.position = Vector2(2072,190)
	await _physics_frames(8)
	_check(drone.get_mode() == PatrolDrone.Mode.WARN, "o drone anuncia o mergulho sobre a pista")
	player.position = Vector2(72,350)
	await _physics_frames(88)
	_check(not is_instance_valid(guard), "soldado empurrado para o abismo sai da cena")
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
