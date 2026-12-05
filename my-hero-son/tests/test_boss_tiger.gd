extends Node

## Teste automático da luta contra o Tigre (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_boss_tiger.tscn
## Mostra PASSOU/FALHOU de cada item e sai com código 1 se algo falhar.

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_tiger.tscn")
const INTRO_TIMEOUT_FRAMES: int = 300

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _boss: BossTiger


func _ready() -> void:
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_boss = _arena.boss
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. A apresentação termina e a luta começa.
	var frames: int = 0
	while _boss.get_node("StateMachine").current_state.name == &"Intro" and frames < INTRO_TIMEOUT_FRAMES:
		await _frames(1)
		frames += 1
	_check(frames < INTRO_TIMEOUT_FRAMES, "o chefe sai da apresentação")
	_check(not _boss.health.invulnerable, "o chefe pode levar dano depois da apresentação")

	# Congela o chefe para os testes de ataque.
	_boss.set_physics_process(false)
	_boss.global_position = Vector2(300, 240)
	_boss.contact_hitbox.active = false

	# 2. Tiro normal acerta o chefe.
	_place_player(Vector2(200, 240), 1)
	var before: int = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(40)
	_check(_boss.health.current_health == before - 1, "tiro normal tira 1 de vida")

	# 3. Tiro carregado (nível 2) tira mais.
	before = _boss.health.current_health
	Input.action_press(&"shoot")
	await _frames(int(_player.get_node("Buster").charge_level_2_time * 60.0) + 10)
	Input.action_release(&"shoot")
	await _frames(40)
	_check(before - _boss.health.current_health >= 4, "tiro carregado tira 4 (+1 do tiro inicial)")

	# 4. Golpe corpo a corpo acerta de perto.
	_place_player(Vector2(270, 240), 1)
	await _frames(70)
	before = _boss.health.current_health
	await _tap(&"melee")
	await _frames(10)
	var melee_damage: int = (_player.get_node("Melee") as MeleeComponent).ground_combo[0].damage
	_check(_boss.health.current_health == before - melee_damage, "golpe tira %d de vida" % melee_damage)

	# 5. Contato com o chefe machuca o herói.
	_boss.contact_hitbox.active = true
	var player_before: int = _player.get_health().current_health
	_place_player(Vector2(300, 240), 1)
	await _frames(5)
	_check(_player.get_health().current_health < player_before, "encostar no chefe machuca")
	_boss.contact_hitbox.active = false
	await _frames(70)

	# 5b. Canhão: o tiro baixo acerta o herói em pé; o alto passa por cima.
	_place_player(Vector2(200, 240), 1)
	_boss.set_facing(-1)
	player_before = _player.get_health().current_health
	_boss.fire_cannon_shot(_boss.cannon_high_height)
	await _frames(40)
	_check(_player.get_health().current_health == player_before, "tiro alto do canhão passa por cima do herói em pé")
	_boss.fire_cannon_shot(_boss.cannon_low_height)
	await _frames(40)
	_check(_player.get_health().current_health < player_before, "tiro baixo do canhão machuca o herói")
	await _frames(70)

	# 5c. Postura: sobre 4 patas fica mais baixo; volta a ficar em pé.
	var standing_height: float = (_boss.get_node("CollisionShape2D").shape as RectangleShape2D).size.y
	_boss.set_on_all_fours(true)
	var low_height: float = (_boss.get_node("CollisionShape2D").shape as RectangleShape2D).size.y
	_check(low_height < standing_height, "sobre 4 patas a colisão fica mais baixa")
	_boss.set_on_all_fours(false)
	_check((_boss.get_node("CollisionShape2D").shape as RectangleShape2D).size.y == standing_height, "volta a ficar em pé")

	# 6. Forma base não quebra o bloco rachado.
	var block: Node = _arena.get_node("BreakableBlock")
	_place_player(Vector2(600, 240), 1)
	await _hold(&"dash", 15)
	await _frames(10)
	_check(_player.global_position.x > 605.0, "herói chegou até o bloco")
	_check(is_instance_valid(block), "Forma base NÃO quebra o bloco")
	_check(not _player.get_form_component().cycle(1), "sem desbloqueio não troca de Forma")

	# 7. Derrotar o chefe desbloqueia a Forma Tigre.
	_boss.set_physics_process(true)
	_boss.health.take_damage(999, _player.global_position)
	await _frames(150)
	_check(GameState.is_boss_defeated(&"tiger"), "chefe marcado como derrotado")
	_check(not is_instance_valid(_boss), "chefe some depois da morte")
	_check(GameState.is_form_unlocked(load("res://data/forms/tiger_form.tres")), "Forma Tigre desbloqueada")

	# 8. Troca para a Forma Tigre e quebra o bloco com o dash.
	_place_player(Vector2(600, 240), 1)
	await _frames(2)
	_check(_player.get_form_component().cycle(1), "troca para a Forma Tigre")
	_check(_player.has_ability(&"break_blocks"), "Forma Tigre tem break_blocks")
	await _hold(&"dash", 15)
	await _frames(10)
	_check(not is_instance_valid(block), "Forma Tigre quebra o bloco com o dash")


func _place_player(position: Vector2, facing: int) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(facing)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


## Segura o botão por alguns frames (como um jogador segurando o dash).
func _hold(action: StringName, frame_count: int) -> void:
	Input.action_press(action)
	await _frames(frame_count)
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
