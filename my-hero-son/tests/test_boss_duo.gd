extends Node

## Teste automático da arena da dupla (Central da Polícia) e do Porco samurai
## (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_boss_duo.tscn
## Mostra PASSOU/FALHOU de cada item e sai com código 1 se algo falhar.

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_police.tscn")
const INTRO_TIMEOUT_FRAMES: int = 300
## Chão da arena, degrau fino da esquerda (camada hero_platform) e o x de
## cima dele.
const FLOOR_Y: float = 248.0
const STEP_Y: float = 172.0
const STEP_X: float = 176.0
## Vigas do macaco (Marker2D em Perches).
const PERCH_Y: float = 40.0
const PERCH_XS: Array[float] = [96.0, 320.0, 544.0]
## Ponto do golpe de teste em relação aos pés do porco (altura do peito).
const HIT_HEIGHT: float = 56.0
const HIT_SIDE_DISTANCE: float = 24.0

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _pig: BossSamuraiPig
var _machine: StateMachine
var _blocked_count: int = 0


func _ready() -> void:
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_pig = _arena.boss as BossSamuraiPig
	_machine = _pig.get_node("StateMachine") as StateMachine
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	_check_arena()
	_check(_pig != null, "o chefe da arena é o Porco samurai")
	if _pig == null:
		return
	_check(_pig.boss_id == &"samurai_pig", "boss_id do porco é samurai_pig")
	_check(_pig.display_name == "PORCO SAMURAI", "nome na HUD: PORCO SAMURAI")
	_check(_pig.health.max_health == 32, "o porco tem 32 de vida")
	_check(not _pig.persist_defeat, "o porco não grava a derrota sozinho (a arena grava a dupla)")
	_pig.get_hurtbox().hit_blocked.connect(func(_h: HitboxComponent) -> void: _blocked_count += 1)

	# 1. Apresentação: sem dano por contato, e a luta começa.
	var frames: int = 0
	var contact_in_intro: bool = false
	while _state() == &"Intro" and frames < INTRO_TIMEOUT_FRAMES:
		contact_in_intro = contact_in_intro or _pig.is_body_harmful()
		await _frames(1)
		frames += 1
	_check(frames < INTRO_TIMEOUT_FRAMES, "o porco sai da apresentação")
	_check(not contact_in_intro, "na apresentação, encostar no porco não machuca")
	_check(_pig.contact_hitbox.damage == 0, "depois da apresentação encostar parado não machuca")
	_check(not _pig.health.invulnerable, "o porco pode levar dano depois da apresentação")
	_check(_pig.is_on_floor() and absf(_pig.global_position.y - FLOOR_Y) < 1.0,
		"o porco fica de pé no chão (y = %.0f)" % _pig.global_position.y)

	# Daqui em diante o porco só ataca quando o teste mandar.
	_pig.auto_attack = false

	await _test_guard()
	await _test_real_shots()
	await _test_iai_hits_floor()
	await _test_iai_misses_step()
	await _test_overhead()
	await _test_open_window()
	await _test_break_guard()
	await _test_duel()
	await _test_victory()


## Arena: chão, teto, degraus finos, vigas do macaco e a entrada.
func _check_arena() -> void:
	_check(_arena.fight_camera_limits.size.x >= 640 and _arena.fight_camera_limits.size.y >= 360,
		"a luta tem pelo menos 640x360")
	_check(_arena.fight_camera_limits.position.y == -90, "o teto da arena fica em y = -90")
	var steps: GreyboxLayout = _arena.get_node("Steps") as GreyboxLayout
	_check(steps.collision_layer == 256 and steps.one_way, "degraus finos na camada hero_platform, de mão única")
	_check(steps.blocks.has(Rect2(128, 172, 96, 6)) and steps.blocks.has(Rect2(416, 172, 96, 6)),
		"degraus em (128..224, 172) e (416..512, 172)")
	var perches: Node = _arena.get_node("Perches")
	var xs: Array[float] = []
	for perch: Node in perches.get_children():
		var marker: Marker2D = perch as Marker2D
		if marker and absf(marker.position.y - PERCH_Y) < 0.5:
			xs.append(marker.position.x)
	_check(xs == PERCH_XS, "3 vigas do macaco em y = 40 (x %s)" % str(xs))
	var entry_ids: Array[StringName] = []
	for node: Node in get_tree().get_nodes_in_group(RoomEntry.GROUP):
		entry_ids.append((node as RoomEntry).entry_id)
	_check(entry_ids.has(&"start") and _arena.retry_entry == &"start", "entrada start (também a da volta ao morrer)")


## Guarda: parado de frente, o golpe de frente bate na guarda; pelas costas entra.
func _test_guard() -> void:
	await _reset_pig(Vector2(440, FLOOR_Y), -1)
	_place_player(Vector2(200, FLOOR_Y), 1)
	_go(&"Guard")
	await _frames(3)
	_check(_pig.guarding, "guarda: parado, o porco fica em guarda")
	var before: int = _pig.health.current_health
	var blocked_before: int = _blocked_count
	await _hit_pig(-1)
	_check(_pig.health.current_health == before, "guarda: tiro de frente não tira vida")
	_check(_blocked_count == blocked_before + 1, "guarda: o golpe de frente bate na guarda (hit_blocked)")
	await _hit_pig(1)
	_check(_pig.health.current_health < before, "guarda: tiro pelas costas tira vida")
	_pig.health.set_current(_pig.health.max_health)


## Tiros de verdade do herói: do chão, de frente, batem na guarda; pulando
## (de cima, na cabeça e ombros), entram.
func _test_real_shots() -> void:
	await _reset_pig(Vector2(440, FLOOR_Y), -1)
	_place_player(Vector2(340, FLOOR_Y), 1)
	_go(&"Guard")
	await _wait_player_ready()
	_check(_pig.guarding, "tiro real: o porco está em guarda")
	var before: int = _pig.health.current_health
	var blocked_before: int = _blocked_count
	await _shoot_and_wait()
	_check(_pig.health.current_health == before and _blocked_count > blocked_before,
		"tiro real: do chão, de frente, o tiro bate na guarda")
	# pulando: o herói no ar com os pés ~50 px acima do chão
	before = _pig.health.current_health
	_place_player(Vector2(340, FLOOR_Y - 50.0), 1)
	await _shoot_and_wait()
	_check(_pig.health.current_health < before,
		"tiro real: pulando (de cima), o tiro entra mesmo com a guarda (%d -> %d)" % [before, _pig.health.current_health])
	_pig.health.set_current(_pig.health.max_health)


## Aperta o tiro por um quadro e espera o tiro chegar.
func _shoot_and_wait() -> void:
	Input.action_press(&"shoot")
	await _frames(1)
	Input.action_release(&"shoot")
	await _frames(30)


## Corte relâmpago: aviso longo (brilho na lâmina) e atravessa a arena rente
## ao chão; quem fica parado no chão leva dano.
func _test_iai_hits_floor() -> void:
	await _reset_pig(Vector2(560, FLOOR_Y), -1)
	_place_player(Vector2(200, FLOOR_Y), 1)
	await _wait_player_ready()
	var before: int = _player.get_health().current_health
	_pig.start_attack(&"iai")
	_check(_state() == &"Iai", "corte: start_attack(iai) entra no corte relâmpago")
	_check(_pig.is_attacking(), "corte: is_attacking() durante o ataque")
	await _frames(2)
	_check(_count_glints() > 0, "corte: brilho de aviso na lâmina")
	var warn_frames: int = 0
	while absf(_pig.velocity.x) < 1.0 and warn_frames < 240:
		await _frames(1)
		warn_frames += 1
	var warn_time: float = (warn_frames + 2) / 60.0
	_check(warn_time >= _pig.iai_warn_time - 0.02 and _pig.iai_warn_time >= 0.7,
		"corte: aviso de pelo menos 0,7 s antes de sair (%.2f s)" % warn_time)
	var top_speed: float = 0.0
	for f: int in 120:
		top_speed = maxf(top_speed, absf(_pig.velocity.x))
		await _frames(1)
		if _state() != &"Iai":
			break
	_check(absf(top_speed - _pig.iai_speed) < 2.0, "corte: corre a %.0f px/s (%.0f)" % [_pig.iai_speed, top_speed])
	_check(_pig.global_position.x < 200.0, "corte: atravessa a arena (x = %.0f)" % _pig.global_position.x)
	_check(_player.get_health().current_health <= before - _pig.iai_damage,
		"corte: parado no chão o herói leva dano (%d -> %d)" % [before, _player.get_health().current_health])
	_check(not _pig.is_attacking(), "corte: is_attacking() falso depois do ataque")
	await _wait_state(&"Guard", 240)


## Corte relâmpago com o herói no degrau: passa por baixo.
func _test_iai_misses_step() -> void:
	await _reset_pig(Vector2(560, FLOOR_Y), -1)
	_place_player(Vector2(STEP_X, STEP_Y), 1)
	await _wait_player_ready()
	_check(absf(_player.global_position.y - STEP_Y) < 1.0, "corte: o herói está no degrau (y = %.0f)" % _player.global_position.y)
	var before: int = _player.get_health().current_health
	_pig.start_attack(&"iai")
	for f: int in 240:
		await _frames(1)
		if _state() != &"Iai":
			break
	_check(_pig.global_position.x < STEP_X, "corte: passou por baixo do degrau")
	_check(_player.get_health().current_health == before, "corte: no degrau o herói não leva dano")
	await _wait_state(&"Guard", 240)


## Golpe de cima: salta, crava a espada e solta duas ondas, uma para cada lado.
func _test_overhead() -> void:
	_clear_waves()
	await _reset_pig(Vector2(440, FLOOR_Y), -1)
	_place_player(Vector2(240, FLOOR_Y), 1)
	await _wait_player_ready()
	_pig.start_attack(&"overhead")
	_check(_state() == &"Overhead", "golpe de cima: start_attack(overhead) entra no golpe")
	var left_air: bool = false
	var waves: Array = []
	for f: int in 240:
		await _frames(1)
		left_air = left_air or not _pig.is_on_floor()
		waves = _waves()
		if not waves.is_empty():
			break
	_check(left_air, "golpe de cima: o porco salta")
	_check(waves.size() == 2, "golpe de cima: duas ondas (%d)" % waves.size())
	var sides: Array[int] = []
	for wave: Node in waves:
		sides.append((wave as Projectile).direction)
	_check(sides.has(-1) and sides.has(1), "golpe de cima: uma onda para cada lado")
	await _wait_state(&"Idle", 240)
	_clear_waves()
	await _wait_state(&"Guard", 240)


## Janela: logo depois de um ataque a guarda fica aberta por guard_open_time;
## depois ela volta.
func _test_open_window() -> void:
	await _reset_pig(Vector2(560, FLOOR_Y), -1)
	_place_player(Vector2(200, FLOOR_Y), 1)
	_player.get_health().invulnerable = true
	_pig.start_attack(&"iai")
	await _wait_state(&"Idle", 240)
	_player.get_health().invulnerable = false
	_check(_state() == &"Idle", "janela: depois do ataque o porco recupera")
	# vira o porco para o teste bater de frente
	_pig.set_facing(-1)
	_check(not _pig.guarding, "janela: guarda aberta logo depois do ataque")
	var before: int = _pig.health.current_health
	await _hit_pig(-1)
	_check(_pig.health.current_health < before, "janela: tiro de frente acerta logo depois do ataque")
	await _frames(int(_pig.guard_open_time * 60.0) + 6)
	_pig.set_facing(-1)
	await _frames(1)
	_check(_pig.guarding, "janela: depois de guard_open_time a guarda volta")
	before = _pig.health.current_health
	await _hit_pig(-1)
	_check(_pig.health.current_health == before, "janela: passada a janela, tiro de frente bate na guarda")
	_pig.health.set_current(_pig.health.max_health)


## Apoio dos policiais: break_guard abre a guarda por um tempo.
func _test_break_guard() -> void:
	await _reset_pig(Vector2(440, FLOOR_Y), -1)
	_place_player(Vector2(200, FLOOR_Y), 1)
	_go(&"Guard")
	await _frames(2)
	_pig.break_guard(0.5)
	await _frames(1)
	_check(not _pig.guarding, "break_guard: a guarda abre")
	var before: int = _pig.health.current_health
	await _hit_pig(-1)
	_check(_pig.health.current_health < before, "break_guard: tiro de frente acerta")
	await _frames(40)
	_check(_pig.guarding, "break_guard: passado o tempo, a guarda volta")
	_pig.health.set_current(_pig.health.max_health)


## Duelo (o macaco caiu): sem guarda, mais rápido e o corte solta uma onda.
func _test_duel() -> void:
	_clear_waves()
	await _reset_pig(Vector2(560, FLOOR_Y), -1)
	_place_player(Vector2(200, FLOOR_Y), 1)
	_go(&"Guard")
	_pig.on_partner_defeated()
	await _frames(2)
	_check(not _pig.guarding, "duelo: a guarda nunca liga")
	var before: int = _pig.health.current_health
	await _hit_pig(-1)
	_check(_pig.health.current_health < before, "duelo: tiro de frente acerta")
	_player.get_health().invulnerable = true
	_pig.start_attack(&"iai")
	var top_speed: float = 0.0
	var saw_wave: bool = false
	for f: int in 240:
		await _frames(1)
		top_speed = maxf(top_speed, absf(_pig.velocity.x))
		saw_wave = saw_wave or not _waves().is_empty()
		if _state() == &"Idle":
			break
	await _frames(2)
	saw_wave = saw_wave or not _waves().is_empty()
	var expected: float = _pig.iai_speed * _pig.duel_speed_multiplier
	_check(absf(top_speed - expected) < 2.0, "duelo: corte mais rápido (%.0f x %.0f px/s)" % [top_speed, expected])
	_check(saw_wave, "duelo: o corte solta uma onda")
	_player.get_health().invulnerable = false
	_clear_waves()
	await _wait_state(&"Guard", 240)
	_check(not _pig.guarding, "duelo: de volta ao parado, ainda sem guarda")


## Vitória (só o porco nesta etapa): a arena grava e mostra a saída.
func _test_victory() -> void:
	_pig.health.set_current(1)
	await _frames(6)
	await _hit_pig(-1)
	_check(_state() == &"Dead", "o porco cai com a vida zerada")
	# a arena pode avisar um morto: ignora
	_pig.on_partner_defeated()
	for f: int in 300:
		if not is_instance_valid(_pig):
			break
		await _frames(1)
	_check(not is_instance_valid(_pig), "o porco some depois da derrota")
	_check(_arena.exit_hint.visible, "vencer mostra a dica de saída")
	_check(GameState.is_boss_defeated(&"samurai_pig"), "a arena grava a derrota do porco")


## Bate no porco com um golpe de 1 de dano vindo de `side` (1 = direita do
## porco, -1 = esquerda), na altura do peito.
func _hit_pig(side: int) -> void:
	var hitbox := HitboxComponent.new()
	hitbox.damage = 1
	hitbox.active = false
	_arena.add_child(hitbox)
	hitbox.global_position = _pig.global_position + Vector2(side * HIT_SIDE_DISTANCE, -HIT_HEIGHT)
	_pig.get_hurtbox().receive_hit(hitbox)
	hitbox.queue_free()
	# espera a invencibilidade curta do chefe passar
	await _frames(6)


func _reset_pig(position: Vector2, facing: int) -> void:
	_go(&"Guard")
	_pig.global_position = position
	_pig.velocity = Vector2.ZERO
	_pig.set_facing(facing)
	await _frames(2)
	_pig.global_position = position
	_pig.set_facing(facing)


func _go(state: StringName) -> void:
	_machine.transition_to(state)


func _state() -> StringName:
	return _machine.current_state.name


func _wait_state(state: StringName, max_frames: int) -> void:
	for f: int in max_frames:
		if is_instance_valid(_pig) and _state() == state:
			return
		await _frames(1)


func _wait_player_ready() -> void:
	var health: HealthComponent = _player.get_health()
	health.set_current(health.max_health)
	for f: int in 120:
		if not health.is_invincible() and _player.is_on_floor():
			break
		await _frames(1)
	await _frames(2)


func _waves() -> Array:
	return get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).filter(
		func(n: Node) -> bool: return n is TigerQuake and not n.is_queued_for_deletion())


func _clear_waves() -> void:
	for wave: Node in _waves():
		wave.queue_free()


func _count_glints() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is BossGlint).size()


func _place_player(position: Vector2, facing: int) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(facing)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
