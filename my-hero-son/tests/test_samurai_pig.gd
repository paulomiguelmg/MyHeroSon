extends Node

## Teste automático do Porco samurai "bem móvel" (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_samurai_pig.tscn
## Confere: ele se mexe em guarda (corre, anda, recua com pulinho, salta por
## cima do herói encurralado), o combo de 3 cortes (acerta quem fica parado,
## erra quem está no alto), o tornado de lâmina (avança, acerta no chão,
## o degrau escapa), a katana bumerangue (vai, volta, acerta na volta, some
## na derrota, não abre a tranca nem acerta o macaco), a guarda decidida
## pela posição do herói com golpe de verdade colado, e as duas katanas no
## duelo/fúria (o combo emenda no tornado). Mostra PASSOU/FALHOU de cada item
## e sai com código 1 se algo falhar. Usa um save próprio.

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_police.tscn")
const HOSTAGE_SCENE: PackedScene = preload("res://levels/props/hostage.tscn")
const TEST_SAVE_PATH: String = "user://test_samurai_pig_save.json"
const TEST_SEED: int = 20261218
const INTRO_TIMEOUT_FRAMES: int = 300
## Chão da arena e degrau fino da esquerda (camada hero_platform).
const FLOOR_Y: float = 248.0
const STEP_Y: float = 172.0
const STEP_X: float = 176.0
## Herói "no alto" (pés acima do chão) para o combo errar.
const AIR_HEIGHT: float = 84.0
## Distância mínima (px) que ele precisa andar em 3 s em guarda.
const MIN_STALK_TRAVEL: float = 150.0
## Empurrão do porco contra a parede no teste do combo (px/s e passos).
const WALL_PUSH_SPEED: float = 400.0
const WALL_PUSH_MAX_STEPS: int = 30
## Parede da direita da arena (face de dentro).
const WALL_RIGHT_X: float = 944.0

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _pig: BossSamuraiPig
var _machine: StateMachine
var _monkey: BossNinjaMonkey


func _ready() -> void:
	seed(TEST_SEED)
	GameState.save_path = TEST_SAVE_PATH
	GameState.reset()
	await _new_arena()
	await _run()
	# solta a arena antes de restaurar o save
	if is_instance_valid(_arena):
		_arena.queue_free()
	await _frames(2)
	GameState.reset()
	GameState.delete_save()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	TestExit.finish(get_tree(), _failures)


func _test_armor() -> void:
	var armor := _pig.get_node_or_null("Visual/Body/SamuraiArmor") as SamuraiArmor
	_check(armor != null and armor.is_visible_in_tree(), "armadura visível no corpo")
	if not armor:
		return
	for head: Rect2 in SamuraiArmor.HEADS:
		var region := SamuraiArmor.region(SamuraiArmor.HELM, head)
		var atlas := Rect2(Vector2.ZERO, SamuraiArmor.HELM.get_size())
		_check(atlas.encloses(region) and region.size.x > 100, "rosto dentro do atlas importado")
	var covered := 0
	for clip in _pig.body_frames.get_animation_names():
		var motion := SamuraiArmor.Motion.new()
		motion.sample(_pig, clip, .5)
		if motion.grip.is_finite() and is_finite(motion.angle):
			covered += 1
	_check(covered == 18, "armadura acompanha as 18 poses sem perder o pivô")
	for i in 3:
		var wind := _pig.combo_windup_times[i]
		var strike := _pig.combo_active_time
		var duration := wind + strike + _pig.combo_follow_times[i]
		var motion := SamuraiArmor.Motion.new()
		motion.sample(_pig, _pig.POSE_CUTS[i], (wind + strike * .55) / duration)
		var tip := motion.grip + Vector2.from_angle(motion.angle) * 47
		var reach := _pig.combo_hitbox_offsets[i].x * 2
		_check(absf(tip.x - reach) < 13, "corte %d alcança a zona de contato" % (i + 1))


func _run() -> void:
	_check(_pig.get_pose() != &"", "o porco usa o SpriteFrames de lado (pose %s)" % _pig.get_pose())
	_test_armor()
	await _test_stalk_moves()
	await _test_hop_back()
	await _test_leap_over()
	await _test_combo_hits()
	await _test_combo_misses_high()
	await _test_spin_hits_floor()
	await _test_spin_misses_step()
	await _test_boomerang()
	await _test_boomerang_lock()
	await _test_guard_real_melee()
	await _test_dual()
	await _test_boomerang_defeat()
	# correções da revisão
	await _new_arena()
	await _test_boomerang_step_near_hand()
	await _test_boomerang_wall_spawn()
	await _test_retreat_away_from_hero_behind()
	await _test_hurt_pose_recovers()
	await _test_combo_long_approach()
	await _test_combo_no_pass_through()
	await _test_combo_no_dead_zone()
	await _test_combo_ignores_old_wall()
	await _test_director_picks_when_ready()


## Em guarda ele não fica plantado: corre até o herói longe e anda/ginga perto.
func _test_stalk_moves() -> void:
	await _reset_pig(Vector2(560, FLOOR_Y), -1)
	_place_player(Vector2(120, FLOOR_Y), 1)
	_player.get_health().invulnerable = true
	var travel: float = 0.0
	var last_x: float = _pig.global_position.x
	var poses: Array[StringName] = []
	var guarded_frames: int = 0
	for f: int in 180:
		await _frames(1)
		travel += absf(_pig.global_position.x - last_x)
		last_x = _pig.global_position.x
		if not poses.has(_pig.get_pose()):
			poses.append(_pig.get_pose())
		if _pig.guarding:
			guarded_frames += 1
	_check(travel > MIN_STALK_TRAVEL, "em guarda ele anda pela arena (%.0f px em 3 s)" % travel)
	_check(poses.has(&"run"), "longe do herói ele corre (poses %s)" % str(poses))
	_check(_state() == &"Guard" and guarded_frames > 170, "andando, continua em guarda")
	_check(_pig.distance_to_target() < _pig.stalk_far_distance,
		"chega perto do herói (%.0f px)" % _pig.distance_to_target())
	# perto: ainda se mexe (ginga, recua, avança)
	travel = 0.0
	last_x = _pig.global_position.x
	for f: int in 180:
		await _frames(1)
		travel += absf(_pig.global_position.x - last_x)
		last_x = _pig.global_position.x
	_check(travel > 20.0, "perto do herói continua se mexendo (%.0f px em 3 s)" % travel)
	_player.get_health().invulnerable = false


## Herói colado: ele recua (pulinho para trás ou andando).
func _test_hop_back() -> void:
	_place_player(Vector2(370, FLOOR_Y), 1)
	_player.get_health().invulnerable = true
	_pig.hop_back_chance = 1.0
	await _reset_pig(Vector2(400, FLOOR_Y), -1)
	var left_floor: bool = false
	var max_x: float = _pig.global_position.x
	for f: int in 90:
		await _frames(1)
		left_floor = left_floor or not _pig.is_on_floor()
		max_x = maxf(max_x, _pig.global_position.x)
	_check(left_floor, "herói colado: recua com um pulinho")
	_check(max_x > 420.0, "o pulinho é para trás (x máximo = %.0f)" % max_x)
	_pig.hop_back_chance = 0.6
	_player.get_health().invulnerable = false


## Encurralado na parede com o herói perto: salta por cima dele.
func _test_leap_over() -> void:
	_place_player(Vector2(90, FLOOR_Y), 1)
	_player.get_health().invulnerable = true
	await _reset_pig(Vector2(48, FLOOR_Y), 1)
	var left_floor: bool = false
	for f: int in 120:
		await _frames(1)
		left_floor = left_floor or not _pig.is_on_floor()
		if left_floor and _pig.is_on_floor():
			break
	_check(left_floor and _pig.global_position.x > _player.global_position.x + 20.0,
		"encurralado: salta por cima do herói e cai do outro lado (x = %.0f)" % _pig.global_position.x)
	_player.get_health().invulnerable = false


## Combo: corre até o herói parado e os cortes acertam.
func _test_combo_hits() -> void:
	_place_player(Vector2(300, FLOOR_Y), 1)
	await _wait_player_ready()
	await _reset_pig(Vector2(520, FLOOR_Y), -1)
	var health: HealthComponent = _player.get_health()
	var before: int = health.current_health
	var start_x: float = _pig.global_position.x
	_pig.start_attack(&"combo")
	_check(_state() == &"Combo" and _pig.is_attacking(), "combo: start_attack(combo) entra no combo")
	var cut_poses: Array[StringName] = []
	var cut_frames: int = 0
	var first_cut_distance: float = INF
	var first_cut_x: float = start_x
	for f: int in 300:
		await _frames(1)
		if _pig.get_pose() == &"cut_1" and first_cut_distance == INF:
			first_cut_distance = _pig.distance_to_target()
			first_cut_x = _pig.global_position.x
		if String(_pig.get_pose()).begins_with("cut_") and not cut_poses.has(_pig.get_pose()):
			cut_poses.append(_pig.get_pose())
		if _pig.cut_hitbox.active:
			cut_frames += 1
		if _state() != &"Combo":
			break
	_check(first_cut_distance <= _pig.combo_reach + 8.0 and start_x - first_cut_x > 120.0,
		"combo: corre até o herói antes do 1º corte (%.0f px do herói, correu %.0f px)" % [first_cut_distance, start_x - first_cut_x])
	_check(cut_poses == [&"cut_1", &"cut_2", &"cut_3"], "combo: três cortes seguidos (%s)" % str(cut_poses))
	_check(cut_frames > 0, "combo: a área de dano liga nos cortes")
	_check(health.current_health < before, "combo: herói parado na frente leva dano (%d -> %d)" % [before, health.current_health])
	_check(_state() == &"Idle", "combo: depois vai para a janela")
	await _wait_state(&"Guard", 120)


## Combo: herói no alto (pulando por cima dos cortes) não leva dano.
func _test_combo_misses_high() -> void:
	_place_player(Vector2(300, FLOOR_Y), 1)
	await _wait_player_ready()
	await _reset_pig(Vector2(520, FLOOR_Y), -1)
	var health: HealthComponent = _player.get_health()
	var before: int = health.current_health
	_pig.start_attack(&"combo")
	for f: int in 300:
		# o herói fica "no alto do pulo" na frente do porco
		_place_player(Vector2(300, FLOOR_Y - AIR_HEIGHT), 1)
		await _frames(1)
		if _state() != &"Combo":
			break
	_check(health.current_health == before, "combo: herói no alto do pulo escapa (%d -> %d)" % [before, health.current_health])
	_place_player(Vector2(300, FLOOR_Y), 1)
	await _wait_state(&"Guard", 120)


## Tornado: avança pela arena com a lâmina girando e acerta quem está no chão.
func _test_spin_hits_floor() -> void:
	_place_player(Vector2(300, FLOOR_Y), 1)
	await _wait_player_ready()
	await _reset_pig(Vector2(560, FLOOR_Y), -1)
	var health: HealthComponent = _player.get_health()
	var before: int = health.current_health
	var start_x: float = _pig.global_position.x
	_pig.start_attack(&"spin")
	_check(_state() == &"Spin", "tornado: start_attack(spin) entra no tornado")
	await _frames(2)
	_check(_pig.get_pose() == &"spin", "tornado: pose spin (a katana gira na mão)")
	var harmful: bool = false
	var top_speed: float = 0.0
	for f: int in 300:
		await _frames(1)
		harmful = harmful or _pig.spin_hitbox.active
		top_speed = maxf(top_speed, absf(_pig.velocity.x))
		if _state() != &"Spin":
			break
	_check(harmful, "tornado: a lâmina girando machuca")
	_check(start_x - _pig.global_position.x > 200.0, "tornado: avança pela arena (%.0f px)" % (start_x - _pig.global_position.x))
	_check(absf(top_speed - _pig.spin_speed) < 2.0, "tornado: avança a %.0f px/s (%.0f)" % [_pig.spin_speed, top_speed])
	_check(health.current_health < before, "tornado: herói no chão leva dano (%d -> %d)" % [before, health.current_health])
	await _wait_state(&"Guard", 120)


## Tornado: no degrau o herói escapa (a lâmina passa por baixo).
func _test_spin_misses_step() -> void:
	_place_player(Vector2(STEP_X, STEP_Y), 1)
	await _wait_player_ready()
	await _reset_pig(Vector2(500, FLOOR_Y), -1)
	var health: HealthComponent = _player.get_health()
	var before: int = health.current_health
	_pig.start_attack(&"spin")
	for f: int in 300:
		await _frames(1)
		if _state() != &"Spin":
			break
	_check(_pig.global_position.x < STEP_X, "tornado: passou por baixo do degrau (x = %.0f)" % _pig.global_position.x)
	_check(health.current_health == before, "tornado: no degrau o herói escapa (%d -> %d)" % [before, health.current_health])
	await _wait_state(&"Guard", 120)


## Bumerangue: a katana vai até perto da parede, volta para a mão e acerta
## na volta (o herói no degrau na ida, desce para o caminho na volta).
func _test_boomerang() -> void:
	_place_player(Vector2(STEP_X, STEP_Y), 1)
	await _wait_player_ready()
	await _reset_pig(Vector2(480, FLOOR_Y), -1)
	var health: HealthComponent = _player.get_health()
	var before: int = health.current_health
	_pig.start_attack(&"throw")
	_check(_state() == &"Throw" and _pig.is_attacking(), "bumerangue: start_attack(throw) entra no arremesso")
	var katana: PigKatanaBoomerang = null
	for f: int in 120:
		await _frames(1)
		katana = _boomerang()
		if katana:
			break
	_check(katana != null, "bumerangue: a katana sai voando")
	if katana == null:
		return
	_check(katana.armored and not katana.get_node("Sprite").visible, "a katana nova substitui a antiga no voo")
	_check(katana.is_in_group(Boss.PROJECTILE_GROUP) and katana.get_meta(Boss.PROJECTILE_OWNER_META, null) == _pig,
		"bumerangue: projétil do chefe, marcado com o dono")
	_check(katana.hitbox.collision_layer == 16 and katana.hitbox.collision_mask == 32,
		"bumerangue: camada enemy_hitbox, só acerta o herói (não o macaco nem a tranca)")
	var min_x: float = katana.global_position.x
	var hurt_on_way_out: bool = false
	for f: int in 240:
		await _frames(1)
		if not is_instance_valid(katana):
			break
		min_x = minf(min_x, katana.global_position.x)
		if katana.is_returning():
			break
		hurt_on_way_out = hurt_on_way_out or health.current_health < before
	_check(is_instance_valid(katana) and katana.is_returning(), "bumerangue: a katana volta")
	_check(min_x < 90.0, "bumerangue: vai até perto da parede (x mínimo = %.0f)" % min_x)
	_check(not hurt_on_way_out, "bumerangue: no degrau, a ida não acerta")
	# o herói desce para o caminho da volta
	_place_player(Vector2(200, FLOOR_Y), 1)
	var caught: bool = false
	for f: int in 240:
		await _frames(1)
		if not is_instance_valid(katana):
			caught = true
			break
	_check(health.current_health < before, "bumerangue: acerta na volta (%d -> %d)" % [before, health.current_health])
	_check(caught, "bumerangue: a katana chega na mão e some")
	await _frames(2)
	_check(_state() == &"Throw" or _state() == &"Idle", "bumerangue: ele pega a katana (estado %s)" % _state())
	await _wait_state(&"Guard", 180)


## Bumerangue: passa pela tranca de um refém sem abrir.
func _test_boomerang_lock() -> void:
	_place_player(Vector2(STEP_X, STEP_Y), 1)
	var hostage: Hostage = HOSTAGE_SCENE.instantiate() as Hostage
	hostage.hostage_id = &"hostage_pig_test"
	hostage.position = Vector2(300, FLOOR_Y)
	_arena.add_child(hostage)
	await _wait_player_ready()
	await _reset_pig(Vector2(480, FLOOR_Y), -1)
	_pig.start_attack(&"throw")
	for f: int in 400:
		await _frames(1)
		if _state() != &"Throw":
			break
	_check(hostage.get_lock_health() != null and hostage.get_lock_health().current_health == hostage.get_lock_health().max_health \
		and not hostage.is_rescued(), "bumerangue: passa pela tranca do refém e não abre")
	hostage.queue_free()
	await _wait_state(&"Guard", 180)


## Guarda com golpe de verdade do herói colado: de frente bloqueia (mesmo
## com a área do golpe passando do centro do porco); por trás entra.
func _test_guard_real_melee() -> void:
	await _reset_pig(Vector2(400, FLOOR_Y), -1)
	_pig.stalk_moves = false
	var turn_delay: float = _pig.turn_delay
	_pig.turn_delay = 99.0
	var blocked: Array[int] = [0]
	_pig.get_hurtbox().hit_blocked.connect(func(_h: HitboxComponent) -> void: blocked[0] += 1)
	# de frente, colado: a área do golpe (12 px à frente do herói) passa do centro do porco
	_place_player(Vector2(_pig.global_position.x - 8.0, FLOOR_Y), 1)
	await _wait_player_ready()
	_pig.set_facing(-1)
	_check(_pig.guarding, "guarda real: o porco está em guarda olhando para o herói")
	var before: int = _pig.health.current_health
	await _melee_and_wait()
	_check(_pig.health.current_health == before and blocked[0] > 0,
		"guarda real: golpe colado de frente bate na guarda (%d bloqueios)" % blocked[0])
	# por trás, colado: entra
	_place_player(Vector2(_pig.global_position.x + 8.0, FLOOR_Y), -1)
	await _wait_player_ready()
	_pig.set_facing(-1)
	before = _pig.health.current_health
	await _melee_and_wait()
	_check(_pig.health.current_health < before, "guarda real: golpe colado pelas costas entra (%d -> %d)" % [before, _pig.health.current_health])
	_pig.health.set_current(_pig.health.max_health)
	_pig.turn_delay = turn_delay
	_pig.stalk_moves = true
	_place_player(Vector2(200, FLOOR_Y), 1)


## Duelo e fúria: duas katanas; o combo emenda direto no tornado.
func _test_dual() -> void:
	await _reset_pig(Vector2(520, FLOOR_Y), -1)
	_check(not _pig.is_offhand_katana_visible(), "sem fúria nem duelo: uma katana só")
	_pig.health.set_current(_pig.health.max_health / 2 - 1)
	await _frames(2)
	_check(_pig.is_enraged() and _pig.is_dual_wielding() and _pig.is_offhand_katana_visible(),
		"furioso: a 2ª katana aparece na outra mão")
	_pig.health.set_current(_pig.health.max_health)
	await _frames(2)
	_pig.on_partner_defeated()
	await _frames(2)
	_check(_pig.is_dueling() and _pig.is_offhand_katana_visible(), "duelo: luta com as duas katanas")
	_place_player(Vector2(300, FLOOR_Y), 1)
	_player.get_health().invulnerable = true
	_pig.start_attack(&"combo")
	var chained: bool = false
	var went_idle: bool = false
	for f: int in 400:
		await _frames(1)
		if _state() == &"Spin":
			chained = not went_idle
			break
		went_idle = went_idle or _state() == &"Idle"
	_check(chained, "duelo: o combo emenda direto no tornado")
	await _wait_state(&"Guard", 300)
	_player.get_health().invulnerable = false


## Bumerangue some quando o porco cai.
func _test_boomerang_defeat() -> void:
	await _new_arena()
	await _reset_pig(Vector2(480, FLOOR_Y), -1)
	_place_player(Vector2(STEP_X, STEP_Y), 1)
	_pig.start_attack(&"throw")
	var katana: PigKatanaBoomerang = null
	for f: int in 120:
		await _frames(1)
		katana = _boomerang()
		if katana:
			break
	_check(katana != null, "derrota: a katana está voando")
	_pig.health.set_current(1)
	_pig.health.take_damage(1, Vector2.ZERO)
	await _frames(3)
	_check(_boomerang() == null, "derrota: a katana bumerangue some")


## Herói no degrau perto da mão do porco (embaixo do degrau): o bumerangue
## nunca o acerta, nem na saída nem na volta até a mão.
func _test_boomerang_step_near_hand() -> void:
	_pig.stalk_moves = false
	var turn_delay: float = _pig.turn_delay
	_pig.turn_delay = 99.0
	for hero_x: float in [200.0, 215.0, 224.0]:
		_place_player(Vector2(hero_x, STEP_Y), -1)
		await _wait_player_ready()
		await _reset_pig(Vector2(176, FLOOR_Y), 1)
		var health: HealthComponent = _player.get_health()
		var before: int = health.current_health
		_pig.start_attack(&"throw")
		var thrown: bool = false
		for f: int in 400:
			await _frames(1)
			thrown = thrown or _boomerang() != null
			if _state() != &"Throw":
				break
		_check(thrown and health.current_health == before,
			"bumerangue: herói no degrau em x=%.0f (perto da mão) não leva dano (%d -> %d)" % [hero_x, before, health.current_health])
	_pig.turn_delay = turn_delay
	_pig.stalk_moves = true
	_place_player(Vector2(320, FLOOR_Y), 1)
	await _wait_state(&"Guard", 120)


## Porco colado na parede olhando para ela: a katana nasce encostada (dentro
## da arena), volta e ele pega.
func _test_boomerang_wall_spawn() -> void:
	_pig.stalk_moves = false
	var turn_delay: float = _pig.turn_delay
	_pig.turn_delay = 99.0
	# o herói entre o porco e a parede: ele arremessa para a parede
	_place_player(Vector2(WALL_RIGHT_X - 10, FLOOR_Y), -1)
	await _wait_player_ready()
	_player.get_health().invulnerable = true
	await _reset_pig(Vector2(WALL_RIGHT_X - 32, FLOOR_Y), 1)
	_pig.start_attack(&"throw")
	var max_x: float = 0.0
	var seen: bool = false
	for f: int in 400:
		await _frames(1)
		var katana: PigKatanaBoomerang = _boomerang()
		if katana:
			seen = true
			max_x = maxf(max_x, katana.global_position.x)
		if _state() != &"Throw":
			break
	_check(seen and max_x < WALL_RIGHT_X, "bumerangue na parede: a katana fica dentro da arena (x máximo = %.0f)" % max_x)
	_check(_state() != &"Throw" and _boomerang() == null, "bumerangue na parede: volta e ele pega")
	_player.get_health().invulnerable = false
	_place_player(Vector2(320, FLOOR_Y), 1)
	_pig.turn_delay = turn_delay
	_pig.stalk_moves = true
	await _wait_state(&"Guard", 120)


## Herói colado ATRÁS do porco, entre ele e a parede: recua para longe do
## herói (para dentro da arena), nunca contra a parede.
func _test_retreat_away_from_hero_behind() -> void:
	var turn_delay: float = _pig.turn_delay
	_pig.turn_delay = 99.0
	_pig.hop_back_chance = 1.0
	_place_player(Vector2(WALL_RIGHT_X - 28, FLOOR_Y), -1)
	_player.get_health().invulnerable = true
	await _reset_pig(Vector2(WALL_RIGHT_X - 58, FLOOR_Y), -1)
	var max_x: float = _pig.global_position.x
	var min_x: float = _pig.global_position.x
	var left_floor: bool = false
	for f: int in 60:
		await _frames(1)
		max_x = maxf(max_x, _pig.global_position.x)
		min_x = minf(min_x, _pig.global_position.x)
		left_floor = left_floor or not _pig.is_on_floor()
	_check(left_floor and min_x < WALL_RIGHT_X - 84.0 and max_x <= WALL_RIGHT_X - 57.0,
		"herói atrás perto da parede: recua para longe dele (x de %.0f a %.0f)" % [min_x, max_x])
	_pig.turn_delay = turn_delay
	_pig.hop_back_chance = 0.6
	_player.get_health().invulnerable = false
	_place_player(Vector2(320, FLOOR_Y), 1)


## Apanhou na janela (Idle): a pose de dano volta para a pose parada.
func _test_hurt_pose_recovers() -> void:
	await _reset_pig(Vector2(480, FLOOR_Y), -1)
	_machine.transition_to(&"Idle")
	await _frames(2)
	var hitbox := HitboxComponent.new()
	hitbox.damage = 1
	hitbox.active = false
	_arena.add_child(hitbox)
	hitbox.global_position = _pig.global_position + Vector2(-20.0, -56.0)
	_pig.get_hurtbox().receive_hit(hitbox)
	hitbox.queue_free()
	await _frames(2)
	_check(_pig.get_pose() == &"hurt", "janela: apanhou -> pose de dano")
	await _frames(int(_pig.hurt_pose_time * 60.0) + 4)
	_check(_state() == &"Idle" and _pig.get_pose() == &"idle",
		"janela: depois da pose de dano volta para a parada (%s, %s)" % [_state(), _pig.get_pose()])
	_pig.health.set_current(_pig.health.max_health)
	await _wait_state(&"Guard", 120)


## Combo com o herói do outro lado da arena: corre até ficar a uma distância
## de corte antes do 1º corte (não corta no vazio).
func _test_combo_long_approach() -> void:
	_place_player(Vector2(60, FLOOR_Y), 1)
	await _wait_player_ready()
	_player.get_health().invulnerable = true
	await _reset_pig(Vector2(590, FLOOR_Y), -1)
	_pig.start_attack(&"combo")
	var first_cut_distance: float = INF
	for f: int in 400:
		await _frames(1)
		if _pig.get_pose() == &"cut_1" and first_cut_distance == INF:
			first_cut_distance = _pig.distance_to_target()
		if _state() != &"Combo":
			break
	_check(first_cut_distance <= _pig.combo_reach + 8.0,
		"combo de longe: só corta quando chega perto (%.0f px do herói no 1º corte)" % first_cut_distance)
	_player.get_health().invulnerable = false
	await _wait_state(&"Guard", 120)


## Combo: o passo dos cortes (e a estocada longa) para ao encostar no herói;
## o porco nunca atravessa para o outro lado.
func _test_combo_no_pass_through() -> void:
	_place_player(Vector2(300, FLOOR_Y), 1)
	await _wait_player_ready()
	_player.get_health().invulnerable = true
	await _reset_pig(Vector2(400, FLOOR_Y), -1)
	_pig.start_attack(&"combo")
	var crossed: bool = false
	for f: int in 400:
		await _frames(1)
		crossed = crossed or _pig.global_position.x < _player.global_position.x
		if _state() != &"Combo":
			break
	_check(not crossed, "combo: o passo para ao encostar no herói (não atravessa)")
	_player.get_health().invulnerable = false
	await _wait_state(&"Guard", 120)


## Combo com o herói logo além do alcance (62 a 76 px): sempre corta em
## menos de 1 s (antes, de 65 a 72 px, ele parava sem chegar e travava).
func _test_combo_no_dead_zone() -> void:
	for gap: float in [62.0, 66.0, 69.0, 72.0, 76.0]:
		_place_player(Vector2(300, FLOOR_Y), 1)
		await _wait_player_ready()
		_player.get_health().invulnerable = true
		await _reset_pig(Vector2(300.0 + gap, FLOOR_Y), -1)
		_pig.start_attack(&"combo")
		var cut_frame: int = -1
		for f: int in 60:
			await _frames(1)
			if _pig.get_pose() == &"cut_1":
				cut_frame = f
				break
			if _state() != &"Combo":
				break
		_check(cut_frame >= 0, "combo a %.0f px: corta em menos de 1 s (quadro %d)" % [gap, cut_frame])
		_player.get_health().invulnerable = false
		await _wait_state(&"Guard", 180)


## Combo começando logo depois de recuar contra a parede: o is_on_wall() do
## quadro anterior não faz ele desistir; ele vai até o herói e corta.
func _test_combo_ignores_old_wall() -> void:
	_place_player(Vector2(WALL_RIGHT_X - 324, FLOOR_Y), 1)
	await _wait_player_ready()
	_player.get_health().invulnerable = true
	await _reset_pig(Vector2(WALL_RIGHT_X - 24, FLOOR_Y), -1)
	await _frames(1)
	# recuando para a parede da direita (de costas para ela). A batida zera a
	# velocidade, então ela é posta de novo a cada passo, e o último passo
	# é o que encosta: is_on_wall() fica verdadeiro, como no fim de um recuo.
	for i: int in WALL_PUSH_MAX_STEPS:
		_pig.velocity = Vector2(WALL_PUSH_SPEED, 0.0)
		_pig.move_and_slide()
		if _pig.is_on_wall():
			break
	var was_on_wall: bool = _pig.is_on_wall()
	_pig.start_attack(&"combo")
	var cut: bool = false
	for f: int in 180:
		await _frames(1)
		if _pig.get_pose() == &"cut_1":
			cut = true
			break
		if _state() != &"Combo":
			break
	_check(was_on_wall and cut,
		"combo logo depois de encostar na parede atrás: não desiste (parede antes: %s, cortou: %s)" % [was_on_wall, cut])
	_player.get_health().invulnerable = false
	await _wait_state(&"Guard", 180)


## Diretor da dupla: só sorteia o ataque do porco quando ele está pronto
## (sortear a cada quadro estragava o limite de repetições).
func _test_director_picks_when_ready() -> void:
	var director: DuoDirector = _arena.get_node("DuoDirector") as DuoDirector
	var open_time: float = _pig.guard_open_time
	_pig.guard_open_time = 3.0
	_machine.transition_to(&"Idle")
	_pig.last_attack = &""
	_pig.repeat_count = 0
	director.active = true
	await _frames(120)
	_check(_pig.last_attack == &"" and not _pig.is_attacking(),
		"diretor: porco na janela (não pronto) -> nada sorteado (%s)" % _pig.last_attack)
	_pig.guard_open_time = open_time
	_machine.transition_to(&"Guard")
	for f: int in 120:
		await _frames(1)
		if _pig.is_attacking():
			break
	_check(_pig.is_attacking() and _pig.repeat_count == 1,
		"diretor: pronto, sorteia uma vez e ataca (%s, %d)" % [_pig.last_attack, _pig.repeat_count])
	director.active = false


func _melee_and_wait() -> void:
	Input.action_press(&"melee")
	await _frames(1)
	Input.action_release(&"melee")
	await _frames(30)


func _boomerang() -> PigKatanaBoomerang:
	for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
		if node is PigKatanaBoomerang and not node.is_queued_for_deletion():
			return node as PigKatanaBoomerang
	return null


func _new_arena() -> void:
	if is_instance_valid(_arena):
		_arena.queue_free()
		await _frames(1)
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_pig = _arena.boss as BossSamuraiPig
	_machine = _pig.get_node("StateMachine") as StateMachine
	_monkey = _arena.extra_bosses[0] as BossNinjaMonkey
	_monkey.auto_attack = false
	var director: DuoDirector = _arena.get_node_or_null("DuoDirector") as DuoDirector
	if director:
		director.active = false
	var support: Node = _arena.get_node_or_null("PoliceSupport")
	if support:
		support.process_mode = Node.PROCESS_MODE_DISABLED
	_pig.auto_attack = false
	for f: int in INTRO_TIMEOUT_FRAMES:
		await _frames(1)
		if _state() != &"Intro":
			break
	# o macaco sai do caminho (não ataca e fica longe da luta do porco)
	_monkey.health.invulnerable = true


func _reset_pig(position: Vector2, facing: int) -> void:
	for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
		node.queue_free()
	_machine.transition_to(&"Guard")
	_pig.global_position = position
	_pig.velocity = Vector2.ZERO
	_pig.set_facing(facing)
	await _frames(2)
	_pig.global_position = position
	_pig.velocity = Vector2.ZERO
	_pig.set_facing(facing)
	# entra de novo na guarda: o 1º passo é decidido já no lugar novo
	_machine.transition_to(&"Guard")


func _wait_player_ready() -> void:
	var health: HealthComponent = _player.get_health()
	health.invulnerable = false
	health.set_current(health.max_health)
	for f: int in 120:
		if not health.is_invincible():
			break
		await _frames(1)
	await _frames(2)


func _place_player(position: Vector2, facing: int) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(facing)


func _state() -> StringName:
	return _machine.current_state.name


func _wait_state(state: StringName, max_frames: int) -> void:
	for f: int in max_frames:
		if is_instance_valid(_pig) and _state() == state:
			return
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
