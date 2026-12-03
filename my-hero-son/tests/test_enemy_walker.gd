extends Node

## Teste automático do soldado andador:
##   godot --headless --path my-hero-son res://tests/test_enemy_walker.tscn
## Confere: vira na borda e na parede, machuca ao encostar, morre com tiros
## e solta a explosão.

const WALKER_SCENE: PackedScene = preload("res://entities/enemies/soldier_walker/soldier_walker.tscn")
const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const FLOOR_Y: float = 300.0
## Chão de x 0 a 400 (borda à esquerda) com parede à direita.
const BLOCKS: Array[Rect2] = [Rect2(0, 300, 400, 40), Rect2(400, 0, 40, 340)]

var _failures: int = 0


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Patrulha: vira na borda (sem cair) e na parede.
	var walker: SoldierWalker = WALKER_SCENE.instantiate() as SoldierWalker
	walker.position = Vector2(200, FLOOR_Y)
	add_child(walker)
	var min_x: float = INF
	var max_x: float = -INF
	var turns: int = 0
	var last_direction: int = walker.start_direction
	for i: int in 900:
		await _frames(1)
		min_x = minf(min_x, walker.global_position.x)
		max_x = maxf(max_x, walker.global_position.x)
		if walker.direction != last_direction:
			turns += 1
			last_direction = walker.direction
	_check(min_x > 0.0 and walker.global_position.y <= FLOOR_Y + 1.0, "vira na borda sem cair (x mínimo %.0f)" % min_x)
	_check(max_x < 400.0 and max_x > 360.0, "vira ao encostar na parede (x máximo %.0f)" % max_x)
	_check(turns >= 2, "patrulha de um lado para o outro (%d viradas)" % turns)

	# 2. Encostar no soldado machuca o herói.
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.position = Vector2(walker.global_position.x + 4.0, FLOOR_Y)
	add_child(player)
	var player_before: int = player.get_health().current_health
	await _frames(6)
	_check(player.get_health().current_health < player_before, "encostar no soldado machuca")
	await _frames(70)

	# 3. Três tiros normais destroem o soldado e soltam a explosão.
	walker.set_physics_process(false)
	walker.global_position = Vector2(300, FLOOR_Y)
	player.global_position = Vector2(150, FLOOR_Y)
	player.velocity = Vector2.ZERO
	player.set_facing(1)
	await _frames(4)
	for shot: int in 3:
		await _tap(&"shoot")
		await _frames(25)
	_check(not is_instance_valid(walker), "3 tiros destroem o soldado")
	var has_explosion: bool = false
	for child: Node in get_children():
		if child is Explosion:
			has_explosion = true
	_check(has_explosion, "explode ao morrer")


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
