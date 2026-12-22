extends Node

## Teste automático do soldado andador:
##   godot --headless --path my-hero-son res://tests/test_enemy_walker.tscn
## Confere: vira na borda e na parede, encostar tira 1 PV, a estocada
## (com aviso) machuca, os golpes corpo a corpo empurram (o 3º mais que o
## 1º, sem atravessar parede), morre com tiros e solta a explosão.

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

	# 2. Encostar no soldado (por trás, fora da estocada) dá um recuo curto.
	var player: Player = PLAYER_SCENE.instantiate() as Player
	walker.global_position = Vector2(200, FLOOR_Y)
	walker.direction = 1
	walker.call(&"_update_facing")
	player.position = Vector2(walker.global_position.x - 2.0, FLOOR_Y)
	add_child(player)
	var player_before: int = player.get_health().current_health
	walker.walk_speed = 0.0
	var start := player.position
	await _frames(30)
	_check(player.get_health().current_health == player_before - 1, "contato com o soldado tira 1 PV")
	_check(absf(player.position.y - start.y) < 1.0 and absf(start.x - player.position.x - 10.0) < 2.0,
		"recuo curto sem lançar para cima (%s)" % (player.position - start))
	_check(walker.get_phase() == SoldierWalker.Phase.WALK, "com o herói atrás, o soldado não ataca")

	player.global_position.x = 120.0
	await _frames(50)
	player_before = player.get_health().current_health
	# Sobrepõe um golpe à área de contato no mesmo passo. A área do corpo
	# aparece primeiro na cena, mas a estocada deve ganhar sem somar danos.
	var attack_start := walker.attack_hitbox.position
	walker.attack_hitbox.position = Vector2(0, -20)
	walker.attack_hitbox.active = true
	player.global_position = walker.global_position - Vector2(2, 0)
	await _frames(4)
	_check(player.get_health().current_health == player_before - walker.attack_damage
		and not player.get_health().last_hit_was_contact and player.velocity.y < 0.0,
		"golpe simultâneo ao contato mantém dano e lançamento, sem acumular")
	walker.attack_hitbox.active = false
	walker.attack_hitbox.position = attack_start
	player.global_position.x = 120.0
	await _frames(80)
	player_before = player.get_health().current_health
	# 3. Herói perto e à frente: para, avisa e só depois a estocada machuca.
	player.global_position = Vector2(walker.global_position.x + 30.0, FLOOR_Y)
	player.velocity = Vector2.ZERO
	await _frames(3)
	_check(walker.get_phase() == SoldierWalker.Phase.WINDUP, "herói à frente: o soldado prepara a estocada")
	_check(player.get_health().current_health == player_before, "o aviso não machuca")
	var warn_frames: int = 0
	while walker.get_phase() == SoldierWalker.Phase.WINDUP and warn_frames < 120:
		await _frames(1)
		warn_frames += 1
	_check(absf(warn_frames / 60.0 - walker.windup_time) < 0.05,
		"o aviso dura ~%.2f s (%d quadros)" % [walker.windup_time, warn_frames])
	await _frames(6)
	_check(player.get_health().current_health == player_before - walker.attack_damage,
		"a estocada machuca (%d de dano)" % walker.attack_damage)
	await _frames(90)
	walker.walk_speed = 40.0

	# 4. Golpes corpo a corpo empurram o soldado para longe do herói; o 3º
	# do combo empurra mais que o 1º; contra a parede ele não atravessa.
	var walker_max_health: int = walker.health.max_health
	walker.health.max_health = 99
	var combo: Array[MeleeAttackData] = (player.get_node("Melee") as MeleeComponent).get_combo()
	var push_1: float = await _melee_push(walker, player, combo[0])
	var push_3: float = await _melee_push(walker, player, combo[combo.size() - 1])
	_check(push_1 > 2.0, "o golpe empurra o soldado para longe (%.1f px)" % push_1)
	_check(push_3 > push_1 * 2.0, "o golpe final empurra mais que o 1º (%.1f x %.1f px)" % [push_3, push_1])
	walker.health.heal(walker.health.max_health)
	walker.global_position = Vector2(400 - 12, FLOOR_Y)
	walker.velocity = Vector2.ZERO
	walker.apply_knockback(Vector2(400.0, -100.0))
	await _frames(40)
	_check(walker.global_position.x < 400.0 - 7.0, "empurrado contra a parede, não atravessa (x %.0f)" % walker.global_position.x)
	walker.health.max_health = walker_max_health
	walker.health.set_current(walker_max_health)
	await _frames(10)

	# 5. Três tiros normais destroem o soldado e soltam a explosão.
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


## Golpe do herói no soldado parado: quanto (px) ele foi empurrado para
## longe. Usa só o MeleeComponent com o golpe `attack` (impacto genérico).
func _melee_push(walker: SoldierWalker, player: Player, attack: MeleeAttackData) -> float:
	walker.walk_speed = 0.0
	walker.attack_cooldown = 99.0
	walker.call(&"_back_to_walk")
	walker.health.heal(walker.health.max_health)
	walker.global_position = Vector2(220, FLOOR_Y)
	walker.velocity = Vector2.ZERO
	player.global_position = Vector2(196, FLOOR_Y)
	player.velocity = Vector2.ZERO
	player.set_facing(1)
	await _frames(20)
	var melee: MeleeComponent = player.get_node("Melee") as MeleeComponent
	var start_x: float = walker.global_position.x
	melee.set(&"_attack_form", player.form)
	melee.set(&"_attack_facing", 1)
	melee.call(&"_begin", attack, true)
	await _frames(60)
	walker.health.heal(walker.health.max_health)
	return walker.global_position.x - start_x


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
