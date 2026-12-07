extends Node

## Teste automático da Forma Morcego (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_bat_form.tscn
## Confere: tag echo, grito sônico no lugar do tiro normal, espera entre
## gritos, limite de 2 na tela, a onda crescendo e dando dano, a revoada
## de morceguinhos na carga máxima (indo atrás do inimigo) e a Forma Base
## com o canhão de sempre. Rasante: "V" para a frente, intocável, dá dano
## e só um por pulo.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const WALKER_SCENE: PackedScene = preload("res://entities/enemies/soldier_walker/soldier_walker.tscn")
const BASE_FORM: FormData = preload("res://data/forms/base_form.tres")
const BAT_FORM: FormData = preload("res://data/forms/bat_form.tres")
const FLOOR_Y: float = 300.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"shoot", &"special"]

var _failures: int = 0
var _player: Player
var _buster: BusterComponent


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100, FLOOR_Y)
	add_child(_player)
	_buster = _player.get_node("Buster") as BusterComponent
	await _frames(10)
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var form_component: FormComponent = _player.get_form_component()

	# 1. Forma Base: tiro normal do canhão, até 3 na tela.
	await _place(Vector2(100, FLOOR_Y))
	for i: int in 4:
		await _tap(&"shoot")
	_check(_count(ScreamShot) == 0 and _count(Projectile) == 3,
		"Forma Base atira o canhão normal (3 na tela)")

	# 2. Troca: tag echo e o tiro vira grito.
	_check(form_component.switch_to(BAT_FORM), "troca para a Forma Morcego")
	await _place(Vector2(100, FLOOR_Y))
	_check(_player.has_ability(&"echo"), "Forma Morcego tem a tag echo")
	await _tap(&"shoot")
	_check(_count(ScreamShot) == 1, "o tiro da Forma Morcego é o grito sônico")
	var scream: ScreamShot = _find(ScreamShot) as ScreamShot
	var muzzle_y: float = scream.global_position.y if scream else 0.0
	_check(scream != null and muzzle_y < FLOOR_Y - 35.0,
		"o grito sai da boca (y %.0f, pés em %.0f)" % [muzzle_y, FLOOR_Y])

	# 3. Atira menos: apertar logo de novo não sai nada (espera entre gritos).
	await _tap(&"shoot")
	_check(_count(ScreamShot) == 1, "logo depois do grito, outro não sai (espera)")
	await _frames(roundi(BAT_FORM.buster.fire_cooldown * 60.0) + 2)
	await _tap(&"shoot")
	_check(_count(ScreamShot) == 2, "depois da espera sai o segundo grito")
	await _frames(roundi(BAT_FORM.buster.fire_cooldown * 60.0) + 2)
	await _tap(&"shoot")
	_check(_count(ScreamShot) <= 2, "no máximo %d gritos na tela" % BAT_FORM.buster.max_small_shots)

	# 4. A onda cresce enquanto anda e some perto (alcance curto).
	await _place(Vector2(100, FLOOR_Y))
	await _tap(&"shoot")
	scream = _find(ScreamShot) as ScreamShot
	var start_x: float = scream.global_position.x
	await _frames(20)
	var visual: Node2D = scream.get_node("Visual") as Node2D
	_check(visual.scale.x > 1.2, "a onda do grito cresce (escala %.2f)" % visual.scale.x)
	await _frames(30)
	_check(not is_instance_valid(scream), "o grito some sozinho (alcance curto)")
	_check(start_x > 0.0, "grito andou para a frente")

	# 5. O grito acerta um inimigo perto (dano do grito).
	await _place(Vector2(100, FLOOR_Y))
	var walker: SoldierWalker = _spawn_walker(190.0)
	await _frames(2)
	var before: int = walker.health.current_health
	await _tap(&"shoot")
	await _frames(25)
	_check(before - walker.health.current_health == BAT_FORM.buster.shot_damage[0],
		"o grito tira %d de vida" % BAT_FORM.buster.shot_damage[0])
	walker.queue_free()

	# 6. Carga máxima: revoada de morceguinhos em leque.
	await _place(Vector2(100, FLOOR_Y))
	await _frames(roundi(BAT_FORM.buster.fire_cooldown * 60.0) + 2)
	Input.action_press(&"shoot")
	await _frames(roundi(BAT_FORM.buster.charge_level_2_time * 60.0) + 5)
	_check(_buster.get_charge_level() == 2, "segurar carrega até o nível 2")
	Input.action_release(&"shoot")
	await _frames(2)
	var bats: Array[Node] = _all(HeroBat)
	_check(bats.size() == BAT_FORM.buster.swarm_count,
		"carga máxima solta %d morceguinhos (saíram %d)" % [BAT_FORM.buster.swarm_count, bats.size()])
	var spread_ok: bool = bats.size() >= 2 \
		and (bats[0] as HeroBat).direction.y < 0.0 and (bats[-1] as HeroBat).direction.y > 0.0
	_check(spread_ok, "os morceguinhos saem em leque")

	# 7. Os morceguinhos vão atrás do inimigo (mesmo fora da linha) e estouram.
	for bat: Node in _all(HeroBat):
		bat.queue_free()
	await _place(Vector2(100, FLOOR_Y))
	walker = _spawn_walker(230.0)
	walker.position.y = FLOOR_Y
	await _frames(roundi(BAT_FORM.buster.fire_cooldown * 60.0) + 2)
	before = walker.health.current_health
	Input.action_press(&"shoot")
	await _frames(roundi(BAT_FORM.buster.charge_level_2_time * 60.0) + 5)
	Input.action_release(&"shoot")
	await _frames(70)
	_check(walker == null or not is_instance_valid(walker) or walker.health.current_health < before,
		"a revoada acerta o inimigo")
	_check(_count(HeroBat) < BAT_FORM.buster.swarm_count, "morceguinhos estouram ao acertar ou somem")

	# 8. Rasante no ar: desce, sobe, anda para a frente, intocável, dá dano.
	for bat: Node in _all(HeroBat):
		bat.queue_free()
	if is_instance_valid(walker):
		walker.queue_free()
	await _place(Vector2(100, FLOOR_Y))
	walker = _spawn_walker(260.0)
	Input.action_press(&"jump")
	await _frames(22)
	Input.action_release(&"jump")
	var start: Vector2 = _player.global_position
	Input.action_press(&"special")
	await _frames(2)
	Input.action_release(&"special")
	_check(_player.get_state_name() == &"Swoop", "especial no ar começa o rasante")
	_check(_player.get_health().invulnerable, "intocável durante o rasante")
	var lowest: float = start.y
	before = walker.health.current_health
	for i: int in roundi(BAT_FORM.swoop_duration * 60.0):
		await _frames(1)
		lowest = maxf(lowest, _player.global_position.y)
	var end: Vector2 = _player.global_position
	_check(lowest > start.y + 10.0 and end.y < lowest - 10.0,
		"o rasante desce e sobe (y %.0f → %.0f → %.0f)" % [start.y, lowest, end.y])
	_check(end.x - start.x > 100.0, "o rasante avança (%.0f px)" % (end.x - start.x))
	var walker_hurt: bool = not is_instance_valid(walker) \
		or walker.health.current_health <= before - BAT_FORM.swoop_damage
	_check(walker_hurt, "o rasante tira %d de vida de quem estiver no caminho" % BAT_FORM.swoop_damage)
	await _frames(2)
	_check(not _player.get_health().invulnerable, "volta a ser tocável depois do rasante")
	Input.action_press(&"special")
	await _frames(2)
	Input.action_release(&"special")
	_check(_player.get_state_name() != &"Swoop", "só um rasante por pulo")
	if is_instance_valid(walker):
		walker.queue_free()

	# 9. De volta à Base: canhão normal de novo e sem rasante.
	_check(form_component.switch_to(BASE_FORM), "volta para a Forma Base")
	await _place(Vector2(100, FLOOR_Y))
	await _tap(&"shoot")
	_check(_count(ScreamShot) == 0 and _count(Projectile) == 1, "Forma Base volta a usar o canhão")
	await _tap(&"special")
	_check(_player.get_state_name() != &"Swoop", "a Forma Base não tem rasante")


func _spawn_walker(x: float) -> SoldierWalker:
	var walker: SoldierWalker = WALKER_SCENE.instantiate() as SoldierWalker
	walker.position = Vector2(x, FLOOR_Y)
	add_child(walker)
	return walker


func _all(type: Variant) -> Array[Node]:
	var found: Array[Node] = []
	for node: Node in get_children():
		if is_instance_of(node, type) and not node.is_queued_for_deletion():
			found.append(node)
	return found


func _count(type: Variant) -> int:
	return _all(type).size()


func _find(type: Variant) -> Node:
	var found: Array[Node] = _all(type)
	return found[0] if not found.is_empty() else null


func _place(position: Vector2) -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for node: Node in get_children():
		if node is Projectile or node is HeroBat:
			node.queue_free()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(45)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(1)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
