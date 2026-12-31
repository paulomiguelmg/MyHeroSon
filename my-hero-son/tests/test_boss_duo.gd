extends Node

## Teste automático da arena da dupla (Central da Polícia), do Porco samurai
## e do Macaco ninja (roda sem tela):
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
const PERCH_YS: Array[float] = [40.0, -44.0, 40.0, -44.0, 40.0]
const PERCH_XS: Array[float] = [96.0, 288.0, 480.0, 672.0, 864.0]
## Ponto do golpe de teste em relação aos pés do porco (altura do peito).
const HIT_HEIGHT: float = 56.0
const HIT_SIDE_DISTANCE: float = 24.0
## Altura do peito do herói (mira das kunais) e da boca do tiro (aprox.).
const CHEST_HEIGHT: float = 26.0
const SHOT_HEIGHT: float = 35.0
## Viga do meio (índice em `perches`).
const MID_PERCH: int = 2
## Semente fixa do sorteio dos ataques (o teste do diretor fica igual a cada vez).
const TEST_SEED: int = 20261216
## Quadros mínimos e máximos do teste do revezamento (o laço segue até o
## combo acabar e mais uma vez começar).
const TURNS_MIN_FRAMES: int = 720
const TURNS_MAX_FRAMES: int = 1800
## Save próprio do teste (o do dono nunca é lido nem gravado).
const TEST_SAVE_PATH: String = "user://test_boss_duo_save.json"
## Ids de reféns para os testes do apoio da polícia.
const HOSTAGE_IDS: Array[StringName] = [&"hostage_a", &"hostage_b", &"hostage_c", &"hostage_d", &"hostage_e"]
## Tempos curtos do apoio no teste (s): os de verdade são 9 e 7.
const TEST_DROP_INTERVAL: float = 1.5
const TEST_GUARD_BREAK_INTERVAL: float = 1.2
const TEST_SUPPORT_START: float = 0.2
## Abertura do posto de comando, incluindo o espaço para o salto.
const SUPPORT_WINDOW := Rect2(364, 145, 232, 87)

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _pig: BossSamuraiPig
var _machine: StateMachine
var _monkey: BossNinjaMonkey
var _monkey_machine: StateMachine
var _blocked_count: int = 0
var _director: DuoDirector
## Quantas vezes a arena avisou a vitória da dupla (deve ser 1).
var _win_count: int = 0
## Vez de cada chefe dada pelo diretor: [chefe, ação, quadro].
var _turns: Array[Array] = []
var _frame: int = 0
## Quadro em que as kunais da chuva caíram.
var _rain_frame: int = -1
## Apoio da polícia: curas jogadas e guardas quebradas.
var _drops: Array[HealthDrop] = []
var _guard_breaks: int = 0


func _ready() -> void:
	seed(TEST_SEED)
	GameState.save_path = TEST_SAVE_PATH
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_pig = _arena.boss as BossSamuraiPig
	_machine = _pig.get_node("StateMachine") as StateMachine
	if not _arena.extra_bosses.is_empty():
		_monkey = _arena.extra_bosses[0] as BossNinjaMonkey
	if _monkey:
		# o macaco só ataca quando o teste mandar
		_monkey.auto_attack = false
		_monkey_machine = _monkey.get_node("StateMachine") as StateMachine
	_director = _arena.get_node_or_null("DuoDirector") as DuoDirector
	if _director:
		# os testes antigos mandam nos ataques um por um: o diretor fica parado
		_director.active = false
	await _run()
	GameState.reset()
	GameState.delete_save()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	TestExit.finish(get_tree(), _failures)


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

	var first := _arena.get_node("Hud/BossBar") as SegmentBar
	var second := _arena.get_node("Hud/BossBar2") as SegmentBar
	var title := _arena.get_node("Hud/BossName2") as Label
	_check(first.horizontal and second.horizontal and first.get_rect().end.y < title.position.y
		and title.get_rect().end.y <= second.position.y, "barras e nomes dos chefes não se sobrepõem")

	# Daqui em diante o porco só ataca quando o teste mandar.
	_pig.auto_attack = false

	await _test_guard()
	await _test_real_shots()
	await _test_iai_hits_floor()
	await _test_iai_misses_step()
	await _test_overhead()
	await _test_wave_hurts_hero()
	await _test_open_window()
	await _test_break_guard()
	await _test_duel()
	# No teste individual da voadora, contato do parceiro em patrulha
	# dava invencibilidade ao herói e escondia o dano que queríamos medir.
	_pig.stalk_moves = false
	await _reset_pig(Vector2(586, FLOOR_Y), -1)
	await _test_monkey()
	_pig.stalk_moves = true
	await _test_victory()
	await _test_director()
	await _test_police_support()


## Arena: chão, teto, degraus finos, vigas do macaco e a entrada.
func _check_arena() -> void:
	_check(_arena.fight_camera_limits == Rect2i(0, -230, 960, 540), "arena 960x540, teto em -230")
	_check(_arena.open_camera_limits == _arena.fight_camera_limits, "a câmera mantém a arena após a luta")
	var steps := _arena.get_node("Steps") as GreyboxLayout
	_check(steps.collision_layer == 256 and steps.one_way, "passarelas de mão única")
	_check(steps.blocks == [Rect2(128, 172, 96, 6), Rect2(280, 96, 96, 6),
		Rect2(432, 172, 96, 6), Rect2(584, 96, 96, 6), Rect2(736, 172, 96, 6)],
		"cinco passarelas em dois níveis")
	var perches: Node = _arena.get_node("Perches")
	var valid := perches.get_child_count() == PERCH_XS.size()
	for i in PERCH_XS.size():
		valid = valid and (perches.get_child(i) as Marker2D).position == Vector2(PERCH_XS[i], PERCH_YS[i])
	_check(valid, "cinco vigas em alturas alternadas")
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
	await _frames(55)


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


## A onda do porco é ataque de chefe: machuca o herói (camada enemy_hitbox)
## e não acerta inimigos nem a tranca dos reféns.
func _test_wave_hurts_hero() -> void:
	_clear_waves()
	await _reset_pig(Vector2(440, FLOOR_Y), -1)
	_place_player(Vector2(300, FLOOR_Y), 1)
	await _wait_player_ready()
	var health: HealthComponent = _player.get_health()
	var before: int = health.current_health
	var wave: Projectile = _pig.spawn_wave(-1)
	_check(wave != null and wave.hitbox.collision_layer == 16 and wave.hitbox.collision_mask == 32,
		"onda do porco: camada enemy_hitbox, acerta só player_hurtbox")
	await _frames(60)
	_check(health.current_health < before, "onda do porco machuca o herói parado no chão (%d -> %d)" % [before, health.current_health])
	_clear_waves()
	await _wait_player_ready()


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


## Vitória da dupla: derrubar só o porco não abre nem grava; derrubar o
## macaco também abre a arena e grava os dois.
func _test_victory() -> void:
	# o porco cai no meio da chuva (fase das marcas): as marcas do macaco
	# ficam até as kunais caírem (cada chefe limpa só os próprios projéteis)
	var marks_kept: bool = false
	if _monkey:
		_clear_projectiles()
		await _snap_monkey(MID_PERCH)
		_place_player(Vector2(320, FLOOR_Y), 1)
		await _wait_player_ready()
		_monkey.start_attack(&"kunai_rain")
		for f: int in 120:
			await _frames(1)
			if not _marks().is_empty():
				break
	_pig.health.set_current(1)
	await _frames(1)
	await _hit_pig(-1)
	_check(_state() == &"Dead", "o porco cai com a vida zerada")
	if _monkey:
		marks_kept = true
		for f: int in 120:
			if not _kunais().is_empty():
				break
			marks_kept = marks_kept and not _marks().is_empty()
			await _frames(1)
		_check(marks_kept and not _kunais().is_empty(),
			"o porco cai na chuva: as marcas do macaco ficam até as kunais caírem")
		await _wait_monkey_state(&"Perch", 120)
	# a arena pode avisar um morto: ignora
	_pig.on_partner_defeated()
	for f: int in 300:
		if not is_instance_valid(_pig):
			break
		await _frames(1)
	_check(not is_instance_valid(_pig), "o porco some depois da derrota")
	if _monkey == null:
		return
	_check(not _arena.exit_hint.visible, "só o porco caiu: a arena continua fechada")
	_check(not GameState.is_boss_defeated(&"samurai_pig"), "só o porco caiu: nada gravado ainda")
	_check(_monkey.has_katana, "o porco caiu: o macaco pega a katana")
	await _snap_monkey(MID_PERCH)
	_monkey.health.set_current(1)
	await _frames(6)
	await _hit_monkey()
	_check(_monkey_state() == &"Dead", "o macaco cai com a vida zerada")
	_check(not _monkey.hanging, "derrotado, o macaco solta da viga")
	for f: int in 400:
		if not is_instance_valid(_monkey):
			break
		await _frames(1)
	_check(not is_instance_valid(_monkey), "o macaco some depois da derrota")
	_check(_arena.exit_hint.visible, "vencer a dupla mostra a dica de saída")
	_check(GameState.is_boss_defeated(&"samurai_pig") and GameState.is_boss_defeated(&"ninja_monkey"),
		"a arena grava a derrota dos dois")


## Macaco ninja: dados, vigas, hurtbox de baixo, kunais, voadora, chuva e katana.
func _test_monkey() -> void:
	_check(_monkey != null, "o segundo chefe da arena é o Macaco ninja")
	if _monkey == null:
		return
	_check(_monkey.boss_id == &"ninja_monkey", "boss_id do macaco é ninja_monkey")
	_check(_monkey.display_name == "MACACO NINJA", "nome na HUD: MACACO NINJA")
	_check(_monkey.health.max_health == 32, "o macaco tem 32 de vida")
	_check(not _monkey.persist_defeat, "o macaco não grava a derrota sozinho")
	_check(not _monkey.is_body_harmful(), "macaco pendurado não causa dano de contato")
	var perch_xs: Array[float] = []
	for perch: Vector2 in _monkey.perches:
		perch_xs.append(perch.x)
	_check(perch_xs == PERCH_XS, "o macaco lê as 5 vigas da arena (%s)" % str(perch_xs))
	_check(_monkey_state() == &"Perch", "depois da apresentação o macaco fica na viga")
	await _test_monkey_perched()
	await _test_monkey_hurtbox()
	await _test_high_perches()
	await _test_kunai_fan()
	await _test_kunai_wall()
	await _test_crossfire()
	await _test_dive_escape()
	await _test_dive()
	await _test_dive_at_step()
	await _test_kunai_rain()
	await _test_dive_hits_step()
	await _test_katana()
	await _test_dive_at_step()


## Na viga: pendurado, sem gravidade.
func _test_monkey_perched() -> void:
	await _snap_monkey(MID_PERCH)
	var y0: float = _monkey.global_position.y
	await _frames(30)
	_check(_monkey.hanging, "viga: o macaco fica pendurado")
	_check(absf(_monkey.global_position.y - y0) < 0.5, "viga: sem gravidade (y %.1f -> %.1f)" % [y0, _monkey.global_position.y])
	_check(absf(_monkey.global_position.x - PERCH_XS[MID_PERCH]) < 0.5, "viga: preso na viga do meio")


## Pendurado, só o tiro do degrau (ou pulando) pega; no chão, qualquer tiro.
func _test_monkey_hurtbox() -> void:
	await _snap_monkey(MID_PERCH)
	var rect: Rect2 = _monkey_hurt_rect()
	_check(rect.end.y < FLOOR_Y - SHOT_HEIGHT - 8.0,
		"viga: o tiro do chão passa por baixo do macaco (hurtbox até y %.0f)" % rect.end.y)
	_check(rect.position.y < STEP_Y - SHOT_HEIGHT and rect.end.y > STEP_Y - SHOT_HEIGHT,
		"viga: a altura do tiro do degrau pega o macaco")
	# tiros de verdade: do chão não pega, do degrau pega
	var before: int = _monkey.health.current_health
	_place_player(Vector2(STEP_X, FLOOR_Y), 1)
	await _wait_player_ready()
	await _shoot_and_wait()
	_check(_monkey.health.current_health == before, "viga: tiro real do chão não acerta o macaco")
	_place_player(Vector2(STEP_X, STEP_Y), 1)
	await _wait_player_ready()
	await _shoot_and_wait()
	_check(_monkey.health.current_health < before,
		"viga: tiro real do degrau acerta o macaco (%d -> %d)" % [before, _monkey.health.current_health])
	_monkey.health.set_current(_monkey.health.max_health)


## O jogador precisa ganhar altura. Só comandos reais de salto e disparo.
func _test_high_perches() -> void:
	for index: int in [1, 3]:
		var side := 1 if index == 1 else -1
		await _snap_monkey(index)
		var before := _monkey.health.current_health
		for y: float in [FLOOR_Y, STEP_Y]:
			_place_player(Vector2(STEP_X if side > 0 else 960.0 - STEP_X, y), side)
			await _wait_player_ready()
			Input.action_press(&"jump")
			await _frames(15)
			Input.action_release(&"jump")
			await _shoot_and_wait()
			if y == FLOOR_Y:
				_check(_monkey.health.current_health == before, "viga %d: pulo do chão passa por baixo" % index)
			else:
				_check(_monkey.health.current_health < before, "viga %d: pulo do degrau alcança o ninja" % index)
		_monkey.health.set_current(_monkey.health.max_health)


## Leque de kunais mirado no peito do herói, com o olho aceso antes.
func _test_kunai_fan() -> void:
	_clear_projectiles()
	await _snap_monkey(MID_PERCH)
	_place_player(Vector2(200, FLOOR_Y), 1)
	await _wait_player_ready()
	_player.get_health().invulnerable = true
	var chest: Vector2 = _player.global_position + Vector2(0.0, -CHEST_HEIGHT)
	_monkey.start_attack(&"kunai")
	_check(_monkey_state() == &"Kunai", "kunai: start_attack(kunai) entra no ataque")
	_check(_monkey.is_attacking(), "kunai: is_attacking() durante o ataque")
	await _frames(1)
	_check(_count_glints() > 0, "kunai: brilho no olho")
	var warn_frames: int = 1
	var eye_always_lit: bool = true
	while _kunais().is_empty() and warn_frames < 120:
		eye_always_lit = eye_always_lit and _monkey.eye_lit
		await _frames(1)
		warn_frames += 1
	var kunais: Array = _kunais()
	_check(eye_always_lit, "kunai: o olho fica aceso até o arremesso")
	_check(warn_frames / 60.0 >= _monkey.kunai_warn_time - 1.0 / 60.0 and _monkey.kunai_warn_time >= 0.45,
		"kunai: olho acende pelo menos 0,45 s antes (%.2f s)" % (warn_frames / 60.0))
	_check(kunais.size() == _monkey.kunai_count and _monkey.kunai_count == 3, "kunai: leque de 3 (%d)" % kunais.size())
	if kunais.size() == 3:
		kunais.sort_custom(func(a: Kunai, b: Kunai) -> bool: return a.aim_direction.angle() < b.aim_direction.angle())
		var middle: Kunai = kunais[1]
		var to_chest: Vector2 = chest - middle.global_position
		var miss: float = absf(middle.aim_direction.normalized().cross(to_chest))
		_check(miss <= 12.0 and middle.aim_direction.dot(to_chest) > 0.0,
			"kunai: a do meio passa a %.1f px do peito do herói" % miss)
		var gap: float = rad_to_deg(absf((kunais[2] as Kunai).aim_direction.angle() - middle.aim_direction.angle()))
		_check(absf(gap - _monkey.kunai_spread_deg) < 0.5, "kunai: leque abre %.1f° entre kunais" % gap)
		_check(middle.hitbox.damage == _monkey.kunai_damage, "kunai: dano %d" % middle.hitbox.damage)
		_check(middle.is_in_group(Boss.PROJECTILE_GROUP), "kunai: no grupo dos projéteis do chefe")
	await _wait_monkey_state(&"Perch", 180)
	_check(not _monkey.eye_lit and not _monkey.is_attacking(), "kunai: volta à viga com o olho apagado")
	_player.get_health().invulnerable = false
	_clear_projectiles()


## Kunai que bate na parede finca e some em 0,6 s.
func _test_kunai_wall() -> void:
	var kunai: Kunai = (_monkey.kunai_scene.instantiate() as Kunai)
	kunai.aim_direction = Vector2.LEFT
	kunai.rotation = PI
	kunai.global_position = Vector2(60, 120)
	_arena.add_child(kunai)
	var frames: int = 0
	while is_instance_valid(kunai) and not kunai.is_stuck() and frames < 60:
		await _frames(1)
		frames += 1
	_check(is_instance_valid(kunai) and kunai.is_stuck(), "kunai: finca na parede")
	if not is_instance_valid(kunai):
		return
	_check(not kunai.hitbox.active, "kunai: fincada não machuca")
	frames = 0
	while is_instance_valid(kunai) and frames < 90:
		await _frames(1)
		frames += 1
	_check(not is_instance_valid(kunai) and frames <= int(0.6 * 60.0) + 3,
		"kunai: some %.2f s depois de fincar" % (frames / 60.0))


## Dois leques distintos, um aviso para cada e nenhum contato na travessia.
func _test_crossfire() -> void:
	_clear_projectiles()
	await _snap_monkey(MID_PERCH)
	_place_player(Vector2(260, FLOOR_Y), 1)
	_player.get_health().invulnerable = true
	_monkey.start_attack(BossNinjaMonkey.ATTACK_CROSSFIRE)
	var origins: Array[int] = []
	var warned := false
	var safe := true
	var crossing_frames := 0
	for f in 200:
		await _frames(1)
		if _monkey.is_ready_to_attack():
			break
		if _monkey.crossing:
			crossing_frames += 1
			safe = safe and _monkey.is_attacking() and not _monkey.is_body_harmful()
		if _monkey.eye_lit:
			warned = true
		if warned and not _kunais().is_empty():
			origins.append(_monkey.perch_index)
			_check(_kunais().size() == 3, "fogo cruzado: três kunais por leque")
			_clear_projectiles()
			warned = false
	_check(origins.size() == 2 and origins[0] != origins[1], "dois leques avisados de vigas distintas")
	_check(safe and crossing_frames > 10, "salto sem dano mantém a vez do Macaco")
	_check(_monkey.is_ready_to_attack() and not _monkey.crossing, "fim do fogo cruzado libera o turno")
	_player.get_health().invulnerable = false


func _test_dive_escape() -> void:
	await _snap_monkey(MID_PERCH)
	_place_player(Vector2(320, FLOOR_Y), 1)
	await _wait_player_ready()
	_monkey.start_attack(BossNinjaMonkey.ATTACK_DIVE)
	await _frames(21)
	# Depois do aviso vermelho o golpe não persegue mais o herói.
	_place_player(Vector2(160, STEP_Y), 1)
	var before := _player.get_health().current_health
	await _wait_monkey_state(&"Landed", 120)
	_check(absf(_monkey.global_position.x - 320) < 6, "voadora mantém o ponto anunciado")
	_check(_player.get_health().current_health == before, "sair da marca evita o dano")
	await _wait_monkey_state(&"Perch", 180)


## Voadora: despenca perto do herói e fica `landed_time` no chão (janela).
func _test_dive() -> void:
	await _snap_monkey(MID_PERCH)
	var hero_x: float = 260.0
	_place_player(Vector2(hero_x, FLOOR_Y), 1)
	await _wait_player_ready()
	var before: int = _player.get_health().current_health
	_monkey.start_attack(&"dive")
	_check(_monkey_state() == &"Dive", "voadora: start_attack(dive) entra no ataque")
	await _wait_monkey_state(&"Landed", 240)
	_check(_monkey_state() == &"Landed", "voadora: o macaco pousa")
	_check(_monkey.is_on_floor() and absf(_monkey.global_position.y - FLOOR_Y) < 1.0,
		"voadora: de pé no chão (y = %.0f)" % _monkey.global_position.y)
	_check(absf(_monkey.global_position.x - hero_x) <= 24.0,
		"voadora: cai perto do herói (%.0f x %.0f)" % [_monkey.global_position.x, hero_x])
	_check(_player.get_health().current_health <= before - _monkey.dive_damage,
		"voadora: cair em cima do herói machuca (%d -> %d)" % [before, _player.get_health().current_health])
	_check(not _monkey.hanging, "voadora: no chão não está pendurado")
	var rect: Rect2 = _monkey_hurt_rect()
	_check(rect.has_point(Vector2(_monkey.global_position.x, FLOOR_Y - SHOT_HEIGHT)),
		"no chão: o tiro do chão pega o macaco")
	var landed_frames: int = 0
	while _monkey_state() == &"Landed" and landed_frames < 240:
		await _frames(1)
		landed_frames += 1
	_check(absf(landed_frames / 60.0 - _monkey.landed_time) <= 0.05,
		"voadora: fica %.2f s no chão (%.2f s)" % [_monkey.landed_time, landed_frames / 60.0])
	await _wait_monkey_state(&"Perch", 180)
	_check(_monkey_state() == &"Perch" and _monkey.hanging, "voadora: volta para uma viga")


## Chuva de kunais: marca nos degraus antes; cobre os degraus inteiros, finca
## neles (não acerta quem está embaixo) e não acerta quem está no chão longe.
func _test_kunai_rain() -> void:
	_clear_projectiles()
	await _snap_monkey(MID_PERCH)
	_place_player(Vector2(STEP_X, STEP_Y), 1)
	await _wait_player_ready()
	var before: int = _player.get_health().current_health
	_monkey.start_attack(&"kunai_rain")
	_check(_monkey_state() == &"KunaiRain", "chuva: start_attack(kunai_rain) entra no ataque")
	var mark_frame: int = -1
	var kunai_frame: int = -1
	var xs: Array[float] = []
	for f: int in 240:
		await _frames(1)
		if mark_frame < 0 and not _marks().is_empty():
			mark_frame = f
		if kunai_frame < 0 and not _kunais().is_empty():
			kunai_frame = f
			for kunai: Node in _kunais():
				xs.append((kunai as Kunai).global_position.x)
		if _monkey_state() == &"Perch":
			break
	_check(mark_frame >= 0 and kunai_frame >= 0, "chuva: marcas e kunais aparecem")
	_check(kunai_frame - mark_frame >= int(0.5 * 60.0) - 1,
		"chuva: marca %.2f s antes das kunais" % ((kunai_frame - mark_frame) / 60.0))
	_check(xs.size() == _monkey.rain_count, "chuva: %d kunais (%d)" % [_monkey.rain_count, xs.size()])
	var on_steps: bool = true
	for x: float in xs:
		on_steps = on_steps and _monkey.rain_steps.blocks.any(func(step: Rect2) -> bool:
			return x >= step.position.x and x <= step.end.x)
	_check(on_steps, "chuva: as kunais caem em cima dos degraus (%s)" % str(xs))
	await _frames(40)
	_check(_player.get_health().current_health < before,
		"chuva: acerta quem está no degrau (%d -> %d)" % [before, _player.get_health().current_health])
	_clear_projectiles()
	await _wait_monkey_state(&"Perch", 120)
	# o degrau inteiro: as duas pontas e entre as quedas, nas passarelas inferiores
	for x: float in [130.0, 156.0, 196.0, 222.0, 434.0, 526.0, 738.0, 830.0]:
		_check(await _rain_hits(Vector2(x, STEP_Y)), "chuva: acerta no degrau em x = %.0f" % x)
	_check(await _rain_hits(Vector2(328, 96)), "chuva: cobre o alto esquerdo")
	_check(await _rain_hits(Vector2(632, 96)), "chuva: cobre o alto direito")
	_check(not await _rain_hits(Vector2(STEP_X, FLOOR_Y)), "chuva: no chão embaixo do degrau não acerta")
	_check(not await _rain_hits(Vector2(320, FLOOR_Y)), "chuva: no chão longe dos degraus não acerta")


## Põe o herói em `point`, faz chover e diz se ele levou dano.
func _rain_hits(point: Vector2) -> bool:
	_clear_projectiles()
	await _snap_monkey(MID_PERCH)
	_place_player(point, 1)
	await _wait_player_ready()
	var before: int = _player.get_health().current_health
	_monkey.start_attack(&"kunai_rain")
	for f: int in 240:
		await _frames(1)
		if _monkey_state() == &"Perch":
			break
	await _frames(40)
	var hit: bool = _player.get_health().current_health < before
	_clear_projectiles()
	return hit


## Voadora com o herói no degrau: cai até o chão embaixo dele (perto dele) e,
## com a katana, corta virado para ele.
func _test_dive_at_step() -> void:
	await _snap_monkey(MID_PERCH)
	var hero_x: float = 200.0
	_place_player(Vector2(hero_x, STEP_Y), 1)
	await _wait_player_ready()
	_player.get_health().invulnerable = true
	_monkey.start_attack(&"dive")
	await _wait_monkey_state(&"Landed", 240)
	_check(_monkey.is_on_floor() and absf(_monkey.global_position.y - FLOOR_Y) < 1.0,
		"voadora no degrau: pousa no chão")
	_check(absf(_monkey.global_position.x - hero_x) <= 24.0,
		"voadora no degrau: pousa embaixo do herói (%.0f x %.0f)" % [_monkey.global_position.x, hero_x])
	var dx: float = hero_x - _monkey.global_position.x
	if _monkey.has_katana and absf(dx) > 1.0:
		_check(_monkey.facing == int(signf(dx)) and signf(_monkey.katana_hitbox.global_position.x - _monkey.global_position.x) == signf(dx),
			"voadora no degrau: o corte da katana sai virado para o herói")
	_player.get_health().invulnerable = false
	await _wait_monkey_state(&"Perch", 240)


## Voadora contra o herói no degrau (vulnerável): o corpo caindo machuca
## (o degrau não protege da voadora).
func _test_dive_hits_step() -> void:
	for hero_x: float in [200.0, 464.0]:
		await _snap_monkey(MID_PERCH)
		_place_player(Vector2(hero_x, STEP_Y), 1)
		await _wait_player_ready()
		var health: HealthComponent = _player.get_health()
		var before: int = health.current_health
		_monkey.start_attack(&"dive")
		await _wait_monkey_state(&"Landed", 240)
		_check(health.current_health <= before - _monkey.dive_damage,
			"voadora: herói no degrau (x %.0f) leva dano (%d -> %d)" % [hero_x, before, health.current_health])
		health.invulnerable = true
		await _wait_monkey_state(&"Perch", 240)
		health.invulnerable = false


## Katana (o porco caiu): a voadora vira corte ao pousar e ele troca de viga mais rápido.
func _test_katana() -> void:
	await _snap_monkey(MID_PERCH)
	var normal_swing: float = _monkey.get_swing_duration()
	_monkey.on_partner_defeated()
	_check(_monkey.has_katana, "katana: o macaco pega a katana")
	_check(absf(_monkey.get_swing_duration() - normal_swing / _monkey.katana_speed_multiplier) < 0.01,
		"katana: troca de viga %.1fx mais rápido" % _monkey.katana_speed_multiplier)
	_place_player(Vector2(260, FLOOR_Y), 1)
	await _wait_player_ready()
	_player.get_health().invulnerable = true
	_monkey.start_attack(&"dive")
	var slashed: bool = false
	for f: int in 240:
		await _frames(1)
		slashed = slashed or (_monkey.katana_hitbox.active and _monkey.katana_hitbox.damage == 3)
		if _monkey_state() == &"Landed" and f > 0 and slashed:
			break
	_check(slashed, "katana: a voadora vira corte ao pousar (dano 3)")
	_player.get_health().invulnerable = false
	await _wait_monkey_state(&"Perch", 240)


# --- Diretor da dupla -------------------------------------------------------

func _test_director() -> void:
	await _new_arena()
	_check(_director != null, "diretor: a arena tem um DuoDirector")
	if _director == null:
		return
	_check(_director.pig == _pig and _director.monkey == _monkey, "diretor: ligado ao porco e ao macaco")
	_check(not _pig.auto_attack and not _monkey.auto_attack,
		"diretor: com diretor, nenhum dos dois ataca sozinho (auto_attack desligado)")
	await _test_director_turns()
	await _test_reposition()
	await _test_director_solo_pig()
	await _test_director_solo_monkey()
	await _test_kill_same_frame()
	await _test_kill_during_defeat()
	await _test_combo_deaths()


func _test_reposition() -> void:
	await _new_arena()
	var bar: Control = _arena.get_node("Hud/BossBar")
	var second: Control = _arena.get_node("Hud/BossName2")
	_check(second.position.y > bar.position.y + bar.size.y, "HUD: segundo nome abaixo da barra inteira")
	_pig.stalk_moves = false
	_place_player(Vector2(64, FLOOR_Y), 1)
	_director.force_next(_monkey, BossNinjaMonkey.ATTACK_KUNAI)
	await _wait_monkey_state(&"Kunai", 120)
	await _wait_monkey_state(&"Swing", 120)
	_check(_monkey.flying and _monkey.hanging, "leque: muda de suporte sem gastar novo ataque")
	var shape := _monkey.contact_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	_check(_monkey_hurt_rect().has_point(shape.global_position), "balanço: contato no corpo do ninja")
	await _wait_monkey_state(&"Perch", 100)
	_check(_monkey.perch_index == 0, "leque: fecha a distância até o lado de Miguel")
	_check(_turns.size() == 1, "leque: parceiro espera terminar o balanço")


## Pelo menos 12 s (até o combo acabar e vir mais uma vez): só um ataca por
## vez (fora a janela do combo), as vezes alternam começando pelo porco (e de
## novo depois do combo) e o combo sai depois de exatamente `combo_every`
## ataques, na ordem chuva -> corte relâmpago, `combo_delay` depois da chuva.
func _test_director_turns() -> void:
	_director.combo_every = 3
	_rain_frame = -1
	_monkey.rain_dropped.connect(func() -> void: _rain_frame = _frame)
	var overlap_frames: int = 0
	var both_in_combo: int = 0
	var pig_was: bool = false
	var monkey_was: bool = false
	var starts: Array[String] = []
	for f: int in TURNS_MAX_FRAMES:
		if f >= TURNS_MIN_FRAMES and _combo_done_and_next():
			break
		await _frames(1)
		var pig_now: bool = _pig.is_attacking()
		var monkey_now: bool = _monkey.is_attacking()
		if pig_now and monkey_now:
			if _director.is_combo_running():
				both_in_combo += 1
			else:
				overlap_frames += 1
		if pig_now and not pig_was:
			starts.append("porco:%s" % _state())
		if monkey_now and not monkey_was:
			starts.append("macaco:%s" % _monkey_state())
		pig_was = pig_now
		monkey_was = monkey_now
	print("  ataques: ", starts)
	_check(starts.size() >= 4, "diretor: em 12 s a dupla ataca várias vezes (%d)" % starts.size())
	_check(overlap_frames == 0, "diretor: nunca os dois atacando juntos fora do combo (%d quadros)" % overlap_frames)
	# entre combos as vezes alternam, começando pelo porco
	var alternates: bool = true
	var expect_pig: bool = true
	var i_turn: int = 0
	while i_turn < _turns.size():
		if _turns[i_turn][1] == BossNinjaMonkey.ATTACK_RAIN:
			i_turn += 2
			expect_pig = true
			continue
		alternates = alternates and (_turns[i_turn][0] == _pig) == expect_pig
		expect_pig = not expect_pig
		i_turn += 1
	_check(_turns.size() >= 4 and alternates,
		"diretor: as vezes alternam porco/macaco, começando pelo porco (%s)" % str(_turn_names()))
	var rain_index: int = -1
	for i: int in _turns.size():
		if _turns[i][1] == BossNinjaMonkey.ATTACK_RAIN:
			rain_index = i
			break
	_check(rain_index >= 0, "diretor: o combo sai (chuva de kunais)")
	if rain_index >= 0:
		var attacks_before: int = 0
		for i: int in rain_index:
			if _turns[i][1] != BossNinjaMonkey.ACTION_SWING:
				attacks_before += 1
		_check(attacks_before == _director.combo_every,
			"diretor: o combo vem depois de %d ataques (%d)" % [_director.combo_every, attacks_before])
		var after_ok: bool = rain_index + 1 < _turns.size() and _turns[rain_index + 1][0] == _pig \
			and _turns[rain_index + 1][1] == BossSamuraiPig.ATTACK_IAI
		_check(after_ok, "diretor: depois da chuva vem o corte relâmpago do porco")
		if after_ok and _rain_frame >= 0:
			var delay: float = (_turns[rain_index + 1][2] - _rain_frame) / 60.0
			_check(delay >= _director.combo_delay - 1.0 / 60.0 and delay <= _director.combo_delay + 0.25,
				"diretor: o corte sai %.2f s depois das kunais caírem (%.2f s)" % [_director.combo_delay, delay])
		_check(rain_index + 2 < _turns.size() and _turns[rain_index + 2][0] == _pig,
			"diretor: depois do combo a alternância recomeça pelo porco")


## O combo já saiu, acabou e outra vez começou depois dele.
func _combo_done_and_next() -> bool:
	if _director.is_combo_running():
		return false
	for i: int in _turns.size():
		if _turns[i][1] == BossNinjaMonkey.ATTACK_RAIN:
			return i + 2 < _turns.size()
	return false


## Mortes no meio do combo: nada trava e o sobrevivente volta a atacar sozinho.
func _test_combo_deaths() -> void:
	# macaco cai na chuva, antes das kunais
	await _start_forced_combo()
	_kill(_monkey)
	await _frames(2)
	_check(not _director.is_combo_running(), "combo: macaco cai na chuva -> o combo acaba")
	_check(not _pig.preparing_lane, "combo: morte do ninja libera a movimentação do parceiro")
	await _check_survivor_attacks(_pig, "combo: macaco caiu na chuva")
	# macaco cai na espera (kunais já caíram): o porco não faz o corte do combo
	await _start_forced_combo()
	await _wait_rain_dropped()
	_kill(_monkey)
	await _frames(2)
	_check(not _director.is_combo_running(), "combo: macaco cai na espera -> o combo acaba")
	await _check_survivor_attacks(_pig, "combo: macaco caiu na espera")
	# porco cai na espera
	await _start_forced_combo()
	await _wait_rain_dropped()
	_kill(_pig)
	await _frames(2)
	_check(not _director.is_combo_running(), "combo: porco cai na espera -> o combo acaba")
	await _check_survivor_attacks(_monkey, "combo: porco caiu na espera")
	# porco cai durante o corte do combo
	await _start_forced_combo()
	await _wait_state(&"Iai", 300)
	_check(_state() == &"Iai" and _director.is_combo_running(), "combo: o porco começa o corte do combo")
	_kill(_pig)
	await _frames(2)
	_check(not _director.is_combo_running(), "combo: porco cai no corte -> o combo acaba")
	await _check_survivor_attacks(_monkey, "combo: porco caiu no corte")


## Arena nova e combo forçado (começa a chuva do macaco).
func _start_forced_combo() -> void:
	await _new_arena()
	_rain_frame = -1
	_monkey.rain_dropped.connect(func() -> void: _rain_frame = _frame)
	_director.force_next(_monkey, BossNinjaMonkey.ATTACK_RAIN)
	# o porco pode estar no meio de um ataque longo (combo, tornado, bumerangue)
	await _wait_monkey_state(&"KunaiRain", 480)
	_turns.clear()
	_check(_director.is_combo_running() and _monkey_state() == &"KunaiRain", "combo forçado: a chuva começa")


func _wait_rain_dropped() -> void:
	for f: int in 240:
		if _rain_frame >= 0:
			break
		await _frames(1)


func _kill(boss: Boss) -> void:
	boss.health.set_current(1)
	boss.health.take_damage(1, Vector2.ZERO)


## O sobrevivente volta a atacar sozinho (pelo menos uma vez em 6 s).
func _check_survivor_attacks(survivor: Boss, label: String) -> void:
	var attacked: bool = false
	for f: int in 360:
		await _frames(1)
		if is_instance_valid(survivor) and (survivor.call(&"is_attacking") as bool):
			attacked = true
			break
	_check(attacked, "%s: o sobrevivente volta a atacar sozinho" % label)


## Macaco cai: o porco entra em duelo (sem guarda) e ataca sozinho, com a
## pausa menor; morrer (arena recriada) recomeça com os dois vivos.
func _test_director_solo_pig() -> void:
	await _new_arena()
	_monkey.health.set_current(1)
	_monkey.health.take_damage(1, Vector2.ZERO)
	for f: int in 400:
		if not is_instance_valid(_monkey):
			break
		await _frames(1)
	_check(not is_instance_valid(_monkey), "sozinho: o macaco some")
	_check(_pig.is_dueling() and not _pig.guarding, "sozinho: o porco entra em duelo, sem guarda")
	_check(absf(_director.get_gap() - _director.gap_time * 0.6) < 0.001,
		"sozinho: pausa entre ataques %.2f s (gap x 0,6)" % _director.get_gap())
	_turns.clear()
	var starts: int = 0
	var was: bool = _pig.is_attacking()
	var guarded: bool = false
	# 12 s: os ataques novos do porco (combo que emenda no tornado,
	# bumerangue) são mais longos que o corte relâmpago
	for f: int in 720:
		await _frames(1)
		guarded = guarded or _pig.guarding
		if _pig.is_attacking() and not was:
			starts += 1
		was = _pig.is_attacking()
	_check(starts >= 2, "sozinho: o porco ataca sozinho (%d ataques em 12 s)" % starts)
	_check(not guarded, "sozinho: em duelo a guarda nunca liga")
	_check(not _arena.exit_hint.visible and not GameState.is_boss_defeated(&"ninja_monkey"),
		"sozinho: com o porco vivo, nada aberto nem gravado")
	# o herói morre agora: a arena recomeça (recriada) com os dois
	await _new_arena()
	_check(is_instance_valid(_pig) and is_instance_valid(_monkey) and not _pig.health.is_dead() \
		and not _monkey.health.is_dead(), "morrer com o macaco caído: recomeça com os dois vivos")
	_check(not _pig.is_dueling() and not _monkey.has_katana, "recomeço: sem duelo e sem katana")
	_check(not GameState.is_boss_defeated(&"ninja_monkey") and not GameState.is_boss_defeated(&"samurai_pig"),
		"recomeço: nada gravado")


## Porco cai: o macaco pega a katana e ataca sozinho.
func _test_director_solo_monkey() -> void:
	await _new_arena()
	_pig.health.set_current(1)
	_pig.health.take_damage(1, Vector2.ZERO)
	for f: int in 400:
		if not is_instance_valid(_pig):
			break
		await _frames(1)
	_check(not is_instance_valid(_pig), "sozinho: o porco some")
	_check(_monkey.has_katana, "sozinho: o macaco pega a katana")
	_turns.clear()
	var starts: int = 0
	var was: bool = _monkey.is_attacking()
	for f: int in 480:
		await _frames(1)
		if _monkey.is_attacking() and not was:
			starts += 1
		was = _monkey.is_attacking()
	_check(starts >= 2, "sozinho: o macaco ataca sozinho (%d ataques em 8 s)" % starts)
	var only_monkey: bool = true
	for turn: Array in _turns:
		only_monkey = only_monkey and turn[0] == _monkey
	_check(only_monkey and not _turns.is_empty(), "sozinho: o diretor só dá a vez ao macaco")


## Os dois caem no mesmo quadro (0 reféns salvos): a arena abre uma vez, sem
## duelo nem katana no morto.
func _test_kill_same_frame() -> void:
	await _new_arena()
	_pig.health.set_current(1)
	_monkey.health.set_current(1)
	_pig.health.take_damage(1, Vector2.ZERO)
	_monkey.health.take_damage(1, Vector2.ZERO)
	var reacted: bool = await _wait_both_gone()
	_check(not reacted, "mesmo quadro: nenhum morto entra em duelo nem pega a katana")
	_check(_win_count == 1, "mesmo quadro: a arena abre uma vez (%d)" % _win_count)
	_check(_arena.exit_hint.visible, "mesmo quadro: a dica de saída aparece")
	_check(GameState.is_boss_defeated(&"samurai_pig") and GameState.is_boss_defeated(&"ninja_monkey"),
		"mesmo quadro: vitória com 0 reféns grava os dois")


## Um cai durante a derrota do outro: abre uma vez, o porco morto não duela.
func _test_kill_during_defeat() -> void:
	await _new_arena()
	_monkey.health.set_current(1)
	_monkey.health.take_damage(1, Vector2.ZERO)
	await _frames(30)
	_check(is_instance_valid(_monkey) and _monkey_state() == &"Dead", "na derrota: o macaco ainda está caindo")
	_pig.health.set_current(1)
	_pig.health.take_damage(1, Vector2.ZERO)
	var reacted: bool = await _wait_both_gone()
	_check(not reacted, "na derrota: o porco morto não entra em duelo")
	_check(_win_count == 1, "na derrota: a arena abre uma vez (%d)" % _win_count)
	_check(GameState.is_boss_defeated(&"samurai_pig") and GameState.is_boss_defeated(&"ninja_monkey"),
		"na derrota: grava os dois")


## Espera os dois sumirem; devolve true se algum reagiu à queda do outro.
func _wait_both_gone() -> bool:
	var reacted: bool = false
	for f: int in 600:
		if is_instance_valid(_pig):
			reacted = reacted or _pig.is_dueling()
		if is_instance_valid(_monkey):
			reacted = reacted or _monkey.has_katana
		if not is_instance_valid(_pig) and not is_instance_valid(_monkey):
			break
		await _frames(1)
	await _frames(2)
	return reacted


## Arena nova (como depois de morrer), com o diretor ligado, depois das
## apresentações. `rescued` policiais salvos; `support_fast` = apoio com
## tempos curtos; `won` = a dupla já tinha sido vencida (volta à arena).
func _new_arena(rescued: int = 0, support_fast: bool = false, won: bool = false) -> void:
	if is_instance_valid(_arena):
		_arena.queue_free()
		await _frames(1)
	GameState.reset()
	for i: int in rescued:
		GameState.rescue_hostage(HOSTAGE_IDS[i])
	if won:
		GameState.mark_boss_defeated(&"samurai_pig")
		GameState.mark_boss_defeated(&"ninja_monkey")
	_drops.clear()
	_guard_breaks = 0
	_arena = ARENA_SCENE.instantiate() as BossArena
	var support: PoliceSupport = _arena.get_node_or_null("PoliceSupport") as PoliceSupport
	if support:
		if support_fast:
			support.drop_interval = TEST_DROP_INTERVAL
			support.guard_break_interval = TEST_GUARD_BREAK_INTERVAL
			support.start_delay = TEST_SUPPORT_START
		support.drop_thrown.connect(func(drop: HealthDrop) -> void: _drops.append(drop))
		support.guard_broken.connect(func() -> void: _guard_breaks += 1)
	add_child(_arena)
	_player = _arena.player
	_player.get_health().invulnerable = true
	_pig = _arena.boss as BossSamuraiPig
	_machine = _pig.get_node("StateMachine") as StateMachine
	_monkey = _arena.extra_bosses[0] as BossNinjaMonkey
	_monkey_machine = _monkey.get_node("StateMachine") as StateMachine
	_director = _arena.get_node_or_null("DuoDirector") as DuoDirector
	_win_count = 0
	_turns.clear()
	_arena.all_bosses_defeated.connect(func() -> void: _win_count += 1)
	if _director:
		_director.turn_started.connect(func(attacker: Boss, action: StringName) -> void:
			_turns.append([attacker, action, _frame]))
	_place_player(Vector2(320, FLOOR_Y), 1)
	if won:
		return
	for f: int in INTRO_TIMEOUT_FRAMES:
		await _frames(1)
		if _state() != &"Intro" and _monkey_state() != &"Intro":
			break


## Apoio dos policiais salvos: 0 = ninguém; 1 = só cura; 3 = cura e
## quebra a guarda; vitória = comemoram; volta à arena vencida (Review
## Focus 3) = chefes somem, sem barras, policiais comemorando.
func _test_police_support() -> void:
	await _new_arena(0, true)
	var support: PoliceSupport = _arena.get_node_or_null("PoliceSupport") as PoliceSupport
	_check(support != null, "apoio: a arena tem um PoliceSupport")
	if support == null:
		return
	_check(support.spots.size() >= GameState.ALL_HOSTAGES, "apoio: um lugar para cada refém (%d)" % support.spots.size())
	var occupied: Array[Rect2] = []
	for i in support.spots.size():
		var uniform: Rect2 = PoliceSupport.UNIFORMS[i]
		var height := PoliceSupport.OFFICER_HEIGHT
		var size := Vector2(height * uniform.size.x / uniform.size.y, height)
		var bounds := Rect2(support.spots[i].position - Vector2(size.x * .5, height), size)
		_check(SUPPORT_WINDOW.encloses(bounds), "apoio: policial %d cabe inteiro no posto" % i)
		for other in occupied:
			_check(not bounds.intersects(other), "apoio: uniformes separados")
		occupied.append(bounds)
	_check(support.find_children("*", "HitboxComponent").is_empty() and support.find_children("*", "HurtboxComponent").is_empty(),
		"apoio: os policiais não machucam nem são alvo")
	_director.active = false
	await _frames(180)
	_check(support.get_officer_count() == 0, "0 salvos: nenhum policial na arena")
	_check(_drops.is_empty() and _guard_breaks == 0, "0 salvos: sem cura e sem tiro na guarda")

	await _new_arena(1, true)
	support = _arena.get_node("PoliceSupport") as PoliceSupport
	_director.active = false
	await _frames(240)
	_check(support.get_officer_count() == 1, "1 salvo: 1 policial na arena")
	_check(not _drops.is_empty(), "1 salvo: joga cura")
	_check(_guard_breaks == 0, "1 salvo: ainda não atira na guarda (precisa de 3)")

	await _new_arena(3, true)
	support = _arena.get_node("PoliceSupport") as PoliceSupport
	_director.active = false
	_check(support.get_officer_count() == 3, "3 salvos: 3 policiais na arena")
	var health: HealthComponent = _player.get_health()
	health.set_current(health.max_health - 8)
	# o porco em guarda, esperando
	for f: int in 120:
		if _pig.guarding:
			break
		await _frames(1)
	var broke: bool = false
	var drop: HealthDrop = null
	for f: int in 360:
		await _frames(1)
		if _guard_breaks > 0 and not broke:
			broke = not _pig.guarding
		for each: HealthDrop in _drops:
			if is_instance_valid(each) and each.is_landed():
				drop = each
		if broke and drop:
			break
	_check(broke, "3 salvos: o tiro dos policiais quebra a guarda do porco")
	_check(drop != null, "3 salvos: a cura cai e para no chão")
	if drop:
		_check(absf(drop.global_position.x - _player.global_position.x) <= support.drop_spread + 1.0,
			"a cura cai perto do herói (%.0f x %.0f)" % [drop.global_position.x, _player.global_position.x])
		_check(absf(drop.global_position.x - _player.global_position.x) >= 64,
			"apoio: kit exige deslocamento, sem cura automática no lugar")
		health.set_current(health.max_health - 8)
		var before: int = health.current_health
		var heal: int = drop.heal_amount
		_place_player(drop.global_position, 1)
		await _frames(5)
		_check(health.current_health == mini(before + heal, health.max_health),
			"pegar a cura dá %d de vida (%d -> %d)" % [heal, before, health.current_health])

	# limite de curas vivas e faixa da arena (paredes de 16 px + margem)
	var range_x: Vector2 = support.get_drop_range()
	_check(is_equal_approx(range_x.x, _arena.fight_camera_limits.position.x + support.drop_wall_margin)
		and is_equal_approx(range_x.y, _arena.fight_camera_limits.end.x - support.drop_wall_margin),
		"a cura cai dentro dos limites da arena (%s)" % str(range_x))
	# o relógio das curas fica parado na conta: uma cura automática no meio
	# deixaria só 1 vaga
	support.set_physics_process(false)
	for each: HealthDrop in _drops:
		if is_instance_valid(each):
			each.queue_free()
	await _frames(1)
	var thrown: int = 0
	for i: int in support.max_drops_alive + 2:
		if support.throw_drop() != null:
			thrown += 1
	support.set_physics_process(true)
	_check(support.max_drops_alive == 2 and thrown == 2, "no máximo %d curas ao mesmo tempo (%d)" % [support.max_drops_alive, thrown])

	# vitória com os policiais na arena: comemoram e param de ajudar
	_pig.health.set_current(1)
	_monkey.health.set_current(1)
	_pig.health.take_damage(1, Vector2.ZERO)
	_monkey.health.take_damage(1, Vector2.ZERO)
	await _wait_both_gone()
	_check(support.is_celebrating(), "vitória: os policiais comemoram")
	var drops_at_win: int = _drops.size()
	var breaks_at_win: int = _guard_breaks
	await _frames(150)
	_check(_drops.size() == drops_at_win and _guard_breaks == breaks_at_win, "vitória: sem mais cura nem tiros")

	await _new_arena(5)
	support = _arena.get_node("PoliceSupport") as PoliceSupport
	_check(support.get_officer_count() == 5 and is_equal_approx(support.get_drop_interval(), 1.8),
		"5 salvos: equipe completa e intervalo de 1,8 s")
	for x: float in [26.0, 612.0]:
		_place_player(Vector2(x, FLOOR_Y), 1)
		var delivery := support.throw_drop()
		_check(delivery != null and (delivery.velocity.x * support.throw_time + delivery.position.x - x)
			* signf(480.0 - x) > 64.0, "5 salvos: entrega fora do canto em x=%.0f" % x)

	# porco em duelo (o macaco caiu): sem guarda, os policiais não atiram nele
	await _new_arena(3, true)
	_monkey.health.set_current(1)
	_monkey.health.take_damage(1, Vector2.ZERO)
	for f: int in 400:
		if _pig.is_dueling():
			break
		await _frames(1)
	_check(_pig.is_dueling(), "duelo: o porco entra em duelo")
	_guard_breaks = 0
	await _frames(150)
	_check(_guard_breaks == 0, "duelo: os policiais não atiram na guarda (%d)" % _guard_breaks)

	# Review Focus 3: voltar à arena já vencida
	await _new_arena(3, true, true)
	support = _arena.get_node("PoliceSupport") as PoliceSupport
	await _frames(150)
	_check(not is_instance_valid(_pig) and not is_instance_valid(_monkey), "arena vencida: os dois chefes somem")
	_check(_arena.exit_hint.visible, "arena vencida: a saída está aberta")
	_check(_arena.exit_door == null or _arena.exit_door.active, "arena vencida: portas abertas")
	var hud: Node = _arena.get_node("Hud")
	var bars_hidden: bool = true
	for bar_name: String in ["BossBar", "BossName", "BossBar2", "BossName2"]:
		bars_hidden = bars_hidden and not (hud.get_node(bar_name) as CanvasItem).visible
	_check(bars_hidden, "arena vencida: nenhuma barra de chefe na HUD")
	_check(support.get_officer_count() == 3 and support.is_celebrating(), "arena vencida: os 3 policiais salvos comemorando")
	_check(_drops.is_empty() and _guard_breaks == 0, "arena vencida: sem cura nem tiros")


func _turn_names() -> Array[String]:
	var names: Array[String] = []
	for turn: Array in _turns:
		names.append("%s:%s" % ["porco" if turn[0] == _pig else "macaco", turn[1]])
	return names


func _snap_monkey(index: int) -> void:
	_monkey.snap_to_perch(index)
	await _frames(2)


func _hit_monkey() -> void:
	var hitbox := HitboxComponent.new()
	hitbox.damage = 1
	hitbox.active = false
	_arena.add_child(hitbox)
	hitbox.global_position = _monkey_hurt_rect().get_center()
	_monkey.get_hurtbox().receive_hit(hitbox)
	hitbox.queue_free()
	await _frames(6)


## Retângulo (mundo) da hurtbox do macaco.
func _monkey_hurt_rect() -> Rect2:
	var shape_node: CollisionShape2D = _monkey.get_hurtbox().get_node("CollisionShape2D") as CollisionShape2D
	var size: Vector2 = (shape_node.shape as RectangleShape2D).size
	return Rect2(shape_node.global_position - size / 2.0, size)


func _monkey_state() -> StringName:
	return _monkey_machine.current_state.name


func _wait_monkey_state(state: StringName, max_frames: int) -> void:
	for f: int in max_frames:
		if is_instance_valid(_monkey) and _monkey_state() == state:
			return
		await _frames(1)


func _kunais() -> Array:
	return get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).filter(
		func(n: Node) -> bool: return n is Kunai and not n.is_queued_for_deletion())


func _marks() -> Array:
	return get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).filter(
		func(n: Node) -> bool: return n is KunaiMark and not n.is_queued_for_deletion())


func _clear_projectiles() -> void:
	for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
		node.queue_free()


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
		_frame += 1


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASSOU: ", description)
	else:
		_failures += 1
		print("FALHOU: ", description)
