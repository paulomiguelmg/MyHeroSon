extends Node

## Prova a defesa da cobertura com a Forma Base e as colisões reais.
const ROOM := preload("res://tests/girafa_vertice/duelo.tscn")
const OPTIONS: Array[StringName] = [&"Snipe"]
var _room
var _boss
var _hero: Player
var _fsm: StateMachine
var _failures := 0


func _ready() -> void:
	await _start()
	_check(_boss.pick_attack(OPTIONS, 1) == &"Snipe", "a primeira decisão ensina o rifle")
	_check(_boss.pick_attack(OPTIONS, 1) == &"Salvo", "segunda decisão lança granada")
	_fsm.transition_to(&"Salvo")
	await _frames(26)
	_fsm.transition_to(&"Idle")
	await _frames(12)
	_check(_charge() == null, "interromper a preparação cancela a granada")

	await _launch()
	_check(_boss.pick_attack(OPTIONS, 1) != &"Salvo", "não acumula granadas")
	_hero.set_facing(-1)
	await _press(&"shoot")
	_check(_charge() == null and _boss.broken.is_empty(), "tiro básico desarma a granada no apoio")

	await _launch()
	_hero.position = Vector2(270, 248)
	_hero.set_facing(-1)
	await _press(&"melee")
	_check(_charge() == null and _boss.broken.is_empty(), "espada desarma sem danificar a cobertura")

	await _launch()
	_boss.health.take_damage(999, _hero.position)
	await _frames(4)
	_check(_charge() == null and not _room.collapsing, "vitória cancela o pavio")
	_room.queue_free()
	await _frames(2)
	await _test_pounce()
	await _start()
	for i in 3:
		await _launch()
		_hero.position = Vector2(144, 248)
		await _frames(139)
		_check(_boss.broken.size() == i + 1, "detonação %d quebra exatamente um apoio" % (i + 1))
		_check(_room.collapsing == (i == 2), "a queda exige três apoios diferentes")
	_check(_hero.get_health().current_health == _hero.get_health().max_health,
		"longe do raio das granadas o herói não leva dano direto")
	# Teste de morte sem trocar a cena do executor de testes.
	EventBus.player_died.disconnect(_room._on_player_died)
	await _frames(95)
	_check(_hero.get_health().is_dead() and _hero.position.y > 248, "desabamento derruba e derrota Miguel")
	_check(not GameState.is_boss_defeated(&"giraffe"), "cair não concede a Forma")
	_room.queue_free()
	await _frames(2)
	await _start()
	_check(_boss.broken.is_empty() and not _room.collapsing, "nova tentativa restaura as estruturas")
	TestExit.finish(get_tree(), _failures)


func _test_pounce() -> void:
	await _start()
	_boss.health.current_health = 18
	_boss.pick_attack(OPTIONS, 1)
	_check(_boss.pick_attack(OPTIONS, 1) == &"Pounce", "metade da vida libera o salto de ataque")
	_fsm.transition_to(&"Pounce")
	await _frames(42)
	_check(not _boss.is_on_floor() and not _boss.stomp_hitbox.active, "o salto não machuca antes de pousar")
	await _frames(40)
	_check(_hero.get_health().current_health < _hero.get_health().max_health, "o pouso pune quem ficou parado")
	_room.queue_free()
	await _frames(2)
	await _start()
	_boss.health.current_health = 18
	_fsm.transition_to(&"Pounce")
	await _frames(33)
	Input.action_press(&"move_left")
	await _frames(32)
	Input.action_release(&"move_left")
	Input.action_press(&"jump")
	await _frames(24)
	Input.action_release(&"jump")
	await _frames(40)
	_check(_hero.get_health().current_health == _hero.get_health().max_health,
		"sair da mira e pular a onda evita o pouso")
	_check(not _boss.stomp_hitbox.active, "depois do impacto a pata para de causar dano")
	_room.queue_free()
	await _frames(2)


func _start() -> void:
	_room = ROOM.instantiate()
	add_child(_room)
	_boss = _room.boss
	_boss.idle_time = 999
	_fsm = _boss.get_node("StateMachine")
	_hero = _room.player
	await _frames(120)


func _launch() -> void:
	_boss.position = Vector2(560, 248)
	_hero.position = Vector2(300, 248)
	await _frames(3)
	_fsm.transition_to(&"Salvo")
	await _frames(37)
	_check(_charge() != null and not _boss.is_on_floor(), "o disparo acompanha o salto")
	await _frames(67)
	_check(_charge() != null and _boss.is_on_floor(), "a carga continua vulnerável após o pouso")


func _charge() -> Node:
	return _room.get_node_or_null("Charge")


func _press(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(28)


func _frames(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _check(passed: bool, message: String) -> void:
	if not passed:
		_failures += 1
	print("PASSOU: " if passed else "FALHOU: ", message)
