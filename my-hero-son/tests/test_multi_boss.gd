extends Node

## Teste da arena com vários chefes (dois chefes falsos, sem tela):
##   godot --headless --path my-hero-son res://tests/test_multi_boss.tscn
## Confere as duas barras na HUD, o aviso ao parceiro, a porta só abrir
## quando os dois caem e a luta recomeçar com os dois vivos ao morrer.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const HUD_SCENE: PackedScene = preload("res://ui/hud/hud.tscn")
const DOOR_SCENE: PackedScene = preload("res://levels/props/scene_door.tscn")
const DUMMY_SCENE: PackedScene = preload("res://tests/fixtures/dummy_boss.tscn")

var _failures: int = 0
var _hud: CanvasLayer
var _arena: BossArena
var _door: SceneDoor
var _a: DummyBoss
var _b: DummyBoss


func _ready() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	_hud = HUD_SCENE.instantiate() as CanvasLayer
	add_child(_hud)
	_build_arena()
	await _frames(2)
	_run_first_fight()
	_arena.queue_free()
	await _frames(2)
	_run_second_fight()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## Monta uma arena mínima no código: herói, porta e dois chefes falsos.
func _build_arena() -> void:
	_arena = BossArena.new()
	_arena.name = "Arena"
	var hero: Player = PLAYER_SCENE.instantiate() as Player
	hero.position = Vector2(100, 200)
	_arena.add_child(hero)
	_arena.player = hero
	_a = DUMMY_SCENE.instantiate() as DummyBoss
	_a.boss_id = &"dummy_a"
	_a.display_name = "PRIMEIRO"
	_b = DUMMY_SCENE.instantiate() as DummyBoss
	_b.boss_id = &"dummy_b"
	_b.display_name = "SEGUNDO"
	_arena.add_child(_a)
	_arena.add_child(_b)
	_door = DOOR_SCENE.instantiate() as SceneDoor
	_arena.add_child(_door)
	_arena.exit_hint = Node2D.new()
	_arena.add_child(_arena.exit_hint)
	_arena.boss = _a
	_arena.extra_bosses = [_b]
	_arena.exit_door = _door
	add_child(_arena)


func _run_first_fight() -> void:
	var bar_1: Control = _hud.get_node("BossBar")
	var bar_2: Control = _hud.get_node("BossBar2")
	var name_1: Label = _hud.get_node("BossName")
	var name_2: Label = _hud.get_node("BossName2")
	_check(_arena.get_bosses().size() == 2, "get_bosses devolve o principal e o extra")
	_check(bar_1.visible and bar_2.visible, "duas barras de chefe visíveis")
	_check(name_1.text == "PRIMEIRO" and name_2.text == "SEGUNDO", "cada barra mostra o nome do seu chefe")
	_check(_a.target == _arena.player and _b.target == _arena.player, "a arena liga o herói aos dois chefes")
	_check(not _door.active, "porta fechada no começo")

	_b.health.take_damage(1, Vector2.ZERO)
	_check((bar_2 as SegmentBar).value == 3 and (bar_1 as SegmentBar).value == 4, "a barra de cada chefe segue a vida dele")

	_a.health.take_damage(4, Vector2.ZERO)
	_check(not bar_1.visible and not name_1.visible, "o 1º cai: a barra dele some")
	_check(bar_2.visible, "a barra do 2º continua")
	_check(_b.partner_defeated_called, "o 2º foi avisado que o parceiro caiu")
	_check(not _a.partner_defeated_called, "o morto não é avisado")
	_check(not _door.active, "porta continua fechada com um chefe vivo")
	_check(not GameState.is_boss_defeated(&"dummy_a") and not GameState.is_boss_defeated(&"dummy_b"),
		"nada gravado enquanto um chefe vive")


func _run_second_fight() -> void:
	var bar_1: Control = _hud.get_node("BossBar")
	var bar_2: Control = _hud.get_node("BossBar2")
	# a arena anterior some sem vitória (o herói morreu): recria
	_build_arena()
	_check(is_instance_valid(_a) and not _a.health.is_dead() and not _b.health.is_dead(),
		"depois de morrer, os dois recomeçam vivos")
	_check(bar_1.visible and bar_2.visible, "as duas barras voltam")
	_check(not _door.active, "porta fechada no recomeço")
	_b.health.take_damage(4, Vector2.ZERO)
	_a.health.take_damage(4, Vector2.ZERO)
	_check(GameState.is_boss_defeated(&"dummy_a") and GameState.is_boss_defeated(&"dummy_b"),
		"os dois caem: os dois ficam marcados")
	_check(_door.active, "porta abre quando os dois caem")
	_check(not bar_1.visible and not bar_2.visible, "nenhuma barra sobra")


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: %s" % description)
	else:
		print("FALHOU: %s" % description)
		_failures += 1
