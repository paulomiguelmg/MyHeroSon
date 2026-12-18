extends Node

## Teste automático dos reféns da Central da Polícia e da cura que os
## policiais jogam (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_hostage.tscn
## Confere: marcas no GameState (contagem, todos salvos), a tranca só abre
## com ataques do herói (tiro e golpe; tiro da torre, kunai e a onda do porco
## não abrem), a marca vai para o save de teste, o policial agradece e sai
## correndo, a cela volta aberta e vazia ao recriar a sala, e a cura cai,
## cura 4 e some sozinha. Usa um save próprio: nunca mexe no save do dono.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const HOSTAGE_SCENE: PackedScene = preload("res://levels/props/hostage.tscn")
const DROP_SCENE: PackedScene = preload("res://levels/props/health_drop.tscn")
const TURRET_SHOT_SCENE: PackedScene = preload("res://entities/enemies/turret/turret_shot.tscn")
const KUNAI_SCENE: PackedScene = preload("res://entities/bosses/police_duo/kunai.tscn")
const PIG_SCENE: PackedScene = preload("res://entities/bosses/police_duo/boss_samurai_pig.tscn")
const TEST_SAVE_PATH: String = "user://test_hostage_save.json"
const FLOOR_Y: float = 300.0
const HOSTAGE_X: float = 400.0
## Herói a esta distância (px) à esquerda da cela para atirar.
const SHOOT_DISTANCE: float = 90.0
## Herói colado na tranca para o golpe.
const MELEE_DISTANCE: float = 22.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]
const THANKS: String = "VALEU, MIGUEL!"

var _failures: int = 0
var _player: Player
var _messages: Array[String] = []


func _ready() -> void:
	GameState.save_path = TEST_SAVE_PATH
	GameState.delete_save()
	GameState.reset()
	EventBus.hud_message.connect(func(text: String) -> void: _messages.append(text))
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(HOSTAGE_X - SHOOT_DISTANCE, FLOOR_Y)
	add_child(_player)
	await _frames(5)
	await _run()
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	_test_game_state()
	GameState.reset()
	await _test_enemy_attacks_dont_open()
	GameState.reset()
	await _test_hero_shots_open()
	await _test_reopen_scene()
	GameState.reset()
	await _test_id_without_prefix()
	GameState.reset()
	await _test_hero_melee_opens()
	GameState.reset()
	await _test_health_drop()


## Marcas dos reféns: prefixo, contagem, sem repetir, todos salvos.
func _test_game_state() -> void:
	_check(GameState.HOSTAGE_PREFIX == "hostage_", "prefixo das marcas: hostage_")
	_check(GameState.ALL_HOSTAGES == 5, "são 5 reféns")
	_check(GameState.rescued_hostage_count() == 0, "jogo novo: 0 reféns salvos")
	GameState.set_flag(&"capsule_city_secret")
	_check(GameState.rescue_hostage(&"hostage_lobby"), "salvar um refém devolve true")
	_check(not GameState.rescue_hostage(&"hostage_lobby"), "salvar o mesmo de novo devolve false")
	_check(GameState.rescued_hostage_count() == 1, "contagem: 1 (outras marcas não contam)")
	_check(GameState.has_flag(&"hostage_lobby"), "a marca hostage_lobby fica no GameState")
	for id: StringName in [&"hostage_cells", &"hostage_archive", &"hostage_garage"]:
		GameState.rescue_hostage(id)
	_check(not GameState.has_flag(GameState.ALL_RESCUED_FLAG), "com 4 salvos ainda não há a marca de todos")
	GameState.rescue_hostage(&"hostage_secret")
	_check(GameState.rescued_hostage_count() == 5, "contagem: 5")
	_check(GameState.has_flag(&"police_all_rescued"), "os 5 salvos marcam police_all_rescued")
	GameState.reset()
	_check(GameState.hostage_flag(&"garage") == &"hostage_garage", "id sem prefixo vira hostage_garage")
	_check(GameState.hostage_flag(&"hostage_garage") == &"hostage_garage", "id com prefixo fica igual")
	_check(GameState.hostage_flag(&"") == &"", "id vazio: sem marca")
	_check(not GameState.rescue_hostage(&"") and GameState.rescued_hostage_count() == 0,
		"id vazio não conta refém")


## Tiro da torre, kunai do macaco e a onda do porco (projéteis de verdade)
## acertam a tranca e não abrem (Review Focus 4).
func _test_enemy_attacks_dont_open() -> void:
	_place_player(Vector2(HOSTAGE_X - 300.0, FLOOR_Y))
	var hostage: Hostage = _new_hostage()
	await _frames(3)
	var lock: HurtboxComponent = hostage.get_lock_hurtbox()
	_check(lock != null and lock.collision_layer == 64, "a tranca recebe golpes na camada 7 (enemy_hurtbox)")
	_check(hostage.get_lock_health().max_health == 3, "a tranca tem 3 de vida")
	var target: Vector2 = lock.global_position

	var turret_shot: Projectile = TURRET_SHOT_SCENE.instantiate() as Projectile
	turret_shot.aim_direction = Vector2.RIGHT
	turret_shot.position = target + Vector2(-60.0, 0.0)
	add_child(turret_shot)
	await _frames(30)
	_check(hostage.get_lock_health().current_health == 3 and not hostage.is_rescued(),
		"tiro da torre passa pela tranca e não abre")

	var kunai: Kunai = KUNAI_SCENE.instantiate() as Kunai
	kunai.aim_direction = Vector2.RIGHT
	kunai.position = target + Vector2(-60.0, 0.0)
	add_child(kunai)
	await _frames(30)
	_check(hostage.get_lock_health().current_health == 3 and not hostage.is_rescued(),
		"kunai do macaco não abre a tranca")

	# a onda que o porco solta de verdade (a mesma cena do golpe de cima)
	var pig: BossSamuraiPig = PIG_SCENE.instantiate() as BossSamuraiPig
	var wave_scene: PackedScene = pig.wave_scene
	pig.free()
	var wave: Projectile = wave_scene.instantiate() as Projectile
	wave.direction = 1
	wave.lifetime = 1.0
	# a crista da onda passa pela altura da tranca
	wave.position = Vector2(target.x - 60.0, target.y + 10.0)
	add_child(wave)
	await _frames(40)
	_check(hostage.get_lock_health().current_health == 3 and not hostage.is_rescued(),
		"a onda do porco não abre a tranca")
	_check(not GameState.has_flag(&"hostage_test"), "nada gravado com ataques de inimigo")
	hostage.queue_free()
	await _frames(2)


## Tiro do herói: 3 tiros quebram a tranca; marca, save, agradecimento e o
## policial sai correndo para a direita e some.
func _test_hero_shots_open() -> void:
	GameState.autosave_enabled = true
	var hostage: Hostage = _new_hostage()
	await _frames(3)
	_place_player(Vector2(HOSTAGE_X - SHOOT_DISTANCE, FLOOR_Y))
	await _wait_player_ready()
	_check(hostage.has_officer() and not hostage.is_rescued(), "cela fechada com o policial dentro")
	await _shoot()
	_check(hostage.get_lock_health().current_health == 2, "1 tiro do herói: a tranca fica com 2")
	await _shoot()
	_check(not hostage.is_rescued(), "2 tiros: ainda trancada")
	_messages.clear()
	await _shoot()
	_check(hostage.is_rescued(), "3 tiros do herói quebram a tranca")
	_check(GameState.has_flag(&"hostage_test"), "a marca do refém fica no GameState")
	_check(hostage.get_lock_hurtbox() == null, "aberta, a tranca some")
	_check(_messages.has(THANKS), "o policial agradece na HUD (%s)" % str(_messages))
	var saved: String = FileAccess.get_file_as_string(TEST_SAVE_PATH) if FileAccess.file_exists(TEST_SAVE_PATH) else ""
	_check(saved.contains("hostage_test"), "a marca vai para o save (de teste)")
	GameState.autosave_enabled = false
	var officer: Node2D = hostage.get_officer()
	var start_x: float = officer.global_position.x if officer else 0.0
	await _frames(30)
	_check(officer != null and is_instance_valid(officer) and officer.global_position.x > start_x + 10.0,
		"o policial corre para a direita")
	for f: int in 240:
		if not is_instance_valid(officer):
			break
		await _frames(1)
	_check(not is_instance_valid(officer), "o policial some depois de correr")
	hostage.queue_free()
	await _frames(2)


## Recriar a sala com a marca: a cela nasce aberta e vazia.
func _test_reopen_scene() -> void:
	var hostage: Hostage = _new_hostage()
	await _frames(3)
	_check(hostage.is_rescued(), "sala recriada: a cela nasce aberta")
	_check(not hostage.has_officer(), "sala recriada: a cela está vazia")
	_check(hostage.get_lock_hurtbox() == null, "sala recriada: sem tranca")
	hostage.queue_free()
	await _frames(2)


## Id sem o prefixo (`garage`): abre, grava `hostage_garage` e, recriada,
## a cela nasce aberta.
func _test_id_without_prefix() -> void:
	var hostage: Hostage = _new_hostage(&"garage")
	await _frames(3)
	_place_player(Vector2(HOSTAGE_X - SHOOT_DISTANCE, FLOOR_Y))
	await _wait_player_ready()
	for i: int in 3:
		await _shoot()
	_check(hostage.is_rescued() and GameState.has_flag(&"hostage_garage"), "id sem prefixo: abre e grava hostage_garage")
	_check(GameState.rescued_hostage_count() == 1, "id sem prefixo: conta 1 refém")
	hostage.queue_free()
	await _frames(2)
	hostage = _new_hostage(&"garage")
	await _frames(3)
	_check(hostage.is_rescued() and not hostage.has_officer(), "id sem prefixo: recriada, a cela nasce aberta e vazia")
	hostage.queue_free()
	await _frames(2)


## Golpe do herói também abre (camada player_hitbox).
func _test_hero_melee_opens() -> void:
	var hostage: Hostage = _new_hostage()
	await _frames(3)
	_place_player(Vector2(HOSTAGE_X - MELEE_DISTANCE, FLOOR_Y))
	await _wait_player_ready()
	for i: int in 6:
		if hostage.is_rescued():
			break
		Input.action_press(&"melee")
		await _frames(1)
		Input.action_release(&"melee")
		await _frames(30)
	_check(hostage.is_rescued(), "golpes do herói quebram a tranca")
	hostage.queue_free()
	await _frames(2)


## Cura: cai até o chão, cura 4 ao encostar e some sozinha em `lifetime`.
func _test_health_drop() -> void:
	_place_player(Vector2(HOSTAGE_X - 300.0, FLOOR_Y))
	await _wait_player_ready()
	var drop: HealthDrop = DROP_SCENE.instantiate() as HealthDrop
	_check(drop.heal_amount == 4 and is_equal_approx(drop.lifetime, 8.0), "cura: 4 de vida, some em 8 s")
	drop.position = Vector2(HOSTAGE_X, FLOOR_Y - 120.0)
	add_child(drop)
	for f: int in 120:
		if drop.is_landed():
			break
		await _frames(1)
	_check(drop.is_landed() and absf(drop.global_position.y - FLOOR_Y) < 1.5,
		"cura cai e para no chão (y = %.1f)" % drop.global_position.y)
	_check(drop.find_children("*", "HitboxComponent").is_empty(), "a cura não machuca ninguém")
	var health: HealthComponent = _player.get_health()
	health.set_current(health.max_health - 6)
	var before: int = health.current_health
	_place_player(Vector2(HOSTAGE_X, FLOOR_Y))
	await _frames(5)
	_check(health.current_health == before + 4, "encostar na cura dá 4 de vida (%d -> %d)" % [before, health.current_health])
	_check(not is_instance_valid(drop), "a cura some depois de pegar")

	_place_player(Vector2(HOSTAGE_X - 300.0, FLOOR_Y))
	await _frames(3)
	var lonely: HealthDrop = DROP_SCENE.instantiate() as HealthDrop
	lonely.lifetime = 0.5
	lonely.position = Vector2(HOSTAGE_X, FLOOR_Y - 20.0)
	add_child(lonely)
	await _frames(20)
	_check(is_instance_valid(lonely), "cura ainda lá antes do tempo")
	await _frames(25)
	_check(not is_instance_valid(lonely), "ninguém pega: a cura some no fim do tempo")


func _new_hostage(id: StringName = &"hostage_test") -> Hostage:
	var hostage: Hostage = HOSTAGE_SCENE.instantiate() as Hostage
	hostage.hostage_id = id
	hostage.thanks_text = THANKS
	hostage.position = Vector2(HOSTAGE_X, FLOOR_Y)
	add_child(hostage)
	return hostage


func _shoot() -> void:
	Input.action_press(&"shoot")
	await _frames(1)
	Input.action_release(&"shoot")
	await _frames(30)


func _place_player(position: Vector2) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)


func _wait_player_ready() -> void:
	for f: int in 60:
		if _player.is_on_floor():
			break
		await _frames(1)
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
