extends Node

## Teste automático da luta contra o Rinoceronte (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_boss_rhino.tscn
## Mostra PASSOU/FALHOU de cada item e sai com código 1 se algo falhar.

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_rhino.tscn")
const INTRO_TIMEOUT_FRAMES: int = 300
## Chão da arena e degraus do andaime da esquerda (camada hero_platform):
## o de baixo e o de cima. STEP_X fica embaixo dos dois (sobe só pulando).
const FLOOR_Y: float = 248.0
const STEP_LOW_Y: float = 172.0
const STEP_TOP_Y: float = 104.0
const STEP_X: float = 116.0
## Andaime do meio (degraus um em cima do outro).
const MID_SCAFFOLD_X: float = 384.0
## Tamanho máximo do chefe na tela (fração da altura) e mínimo em relação ao herói.
## O Rinoceronte é um brutamontes: em pé passa da metade da tela; no salto
## (investida girada) chega a ~63%.
const MAX_SCREEN_HEIGHT_RATIO: float = 0.65
const HERO_SPRITE_HEIGHT: float = 60.0
const MIN_HERO_RATIO: float = 1.5

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _boss: BossRhino
var _machine: StateMachine


func _ready() -> void:
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_boss = _arena.boss as BossRhino
	_machine = _boss.get_node("StateMachine") as StateMachine
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Apresentação: cai do teto, sem dano por contato, e a luta começa.
	var frames: int = 0
	var contact_in_intro: bool = false
	while _machine.current_state.name == &"Intro" and frames < INTRO_TIMEOUT_FRAMES:
		contact_in_intro = contact_in_intro or _boss.contact_hitbox.active
		await _frames(1)
		frames += 1
	_check(frames < INTRO_TIMEOUT_FRAMES, "o chefe sai da apresentação")
	_check(not contact_in_intro, "na apresentação, encostar no chefe não machuca")
	_check(_boss.contact_hitbox.active and _boss.contact_hitbox.damage == 0,
		"depois da apresentação o corpo fica ligado, mas encostar parado não machuca")
	_check(not _boss.health.invulnerable, "o chefe pode levar dano depois da apresentação")
	_check(_boss.reward_form == load("res://data/forms/rhino_form.tres"), "o Rinoceronte dá a Forma Rinoceronte (reward_form)")

	_check_size()

	# Daqui em diante o chefe só ataca quando o teste mandar.
	_boss.idle_time = 999.0
	_boss.enraged_idle_time = 999.0

	await _test_charge_hits_wall()
	await _test_climb_scaffold()
	await _test_jump_does_not_dodge_charge()
	await _test_step_dodges_charge()
	await _test_climb_escapes_charge()
	await _test_waves()
	await _test_leap()
	await _test_rocks()
	await _test_burrow(false)
	await _test_burrow(true)
	await _test_enraged_charge()
	await _test_victory()


## Investida: aviso com a broca brilhando, corrida casada com a passada,
## bate na parede, pedras caem e fica tonto.
func _test_charge_hits_wall() -> void:
	_player.get_health().invulnerable = true
	await _reset_boss(Vector2(400, FLOOR_Y), -1)
	_place_player(Vector2(200, FLOOR_Y), 1)
	await _frames(2)
	_go(&"Charge")
	_check(_boss.is_charging(), "investida: o corpo fica mais baixo (corpo da investida)")
	_check(_count_glints() > 0, "investida: brilho de aviso na broca")
	await _frames(12)
	_check(_pose() == BossRhino.POSE_CHARGE, "investida: raspa a pata com a broca girando (%s)" % _pose())
	_check(absf(_boss.velocity.x) == 0.0, "investida: parado durante o aviso")
	await _frames(int(_boss.charge_telegraph_time * 60.0))
	_check(_pose() == BossRhino.POSE_RUN, "investida: animação de corrida (%s)" % _pose())
	await _frames(int(_boss.charge_accel_time * 60.0) + 3)
	var sprite: AnimatedSprite2D = _boss.get_node("Visual/Sprite") as AnimatedSprite2D
	var anim_fps: float = sprite.sprite_frames.get_animation_speed(BossRhino.POSE_RUN) * sprite.speed_scale
	var stride_speed: float = anim_fps * _boss.run_stride_per_frame
	_check(absf(stride_speed - absf(_boss.velocity.x)) < 2.0,
		"investida: a passada casa com a velocidade (%.0f x %.0f px/s)" % [stride_speed, absf(_boss.velocity.x)])
	var stunned: bool = false
	for f: int in 150:
		await _frames(1)
		if _state() == &"Stunned":
			stunned = true
			break
	_check(stunned, "investida: bate na parede e fica tonto")
	_check(_boss.global_position.x < 80.0, "investida: correu até a parede (x = %.0f)" % _boss.global_position.x)
	var rocks: Array = _rocks()
	_check(rocks.size() == _boss.wall_rock_count, "bater na parede derruba %d pedras (%d)" % [_boss.wall_rock_count, rocks.size()])
	await _frames(3)
	_check(_count_glints() > 0, "tonto: estrelinhas sobre a cabeça")
	await _frames(int(_boss.stun_time * 60.0) - 13)
	_check(_state() == &"Stunned", "tonto: fica tonto um tempo (janela de ataque)")
	await _frames(20)
	_check(_state() == &"Idle", "tonto: volta ao parado")
	await _clear_rocks()
	_player.get_health().invulnerable = false


## O herói sobe no andaime com dois pulos (o degrau de baixo e o de cima são
## de mão única) e chega lá em cima antes de o chefe terminar o aviso e a
## arrancada da investida.
func _test_climb_scaffold() -> void:
	await _reset_boss(Vector2(600, FLOOR_Y), -1)
	_place_player(Vector2(STEP_X, FLOOR_Y), -1)
	await _wait_player_ready()
	var start_frame: int = Engine.get_physics_frames()
	var low: bool = await _jump_onto(STEP_LOW_Y)
	_check(low, "andaime: do chão o herói alcança o degrau de baixo (y = %.0f)" % _player.global_position.y)
	var top: bool = await _jump_onto(STEP_TOP_Y)
	_check(top, "andaime: do degrau de baixo alcança o de cima (y = %.0f)" % _player.global_position.y)
	var climb_time: float = (Engine.get_physics_frames() - start_frame) / 60.0
	var windup: float = _boss.charge_telegraph_time + _boss.charge_accel_time
	_check(climb_time < windup,
		"andaime: sobe os dois degraus (%.2f s) antes do aviso + arrancada da investida (%.2f s)" % [climb_time, windup])
	var body_top: float = FLOOR_Y - _boss.charge_body_size.y
	_check(STEP_TOP_Y < body_top,
		"andaime: o degrau de cima (y = %.0f) fica acima do corpo da investida (y = %.0f)" % [STEP_TOP_Y, body_top])
	_check(STEP_LOW_Y > body_top, "andaime: o degrau de baixo não basta (a investida alcança)")


## O chefe é alto demais: pular a investida não adianta; parado no chão também
## leva dano.
func _test_jump_does_not_dodge_charge() -> void:
	await _reset_boss(Vector2(640, FLOOR_Y), -1)
	_place_player(Vector2(260, FLOOR_Y), 1)
	await _wait_player_ready()
	var before: int = _player.get_health().current_health
	_go(&"Charge")
	for f: int in 200:
		await _frames(1)
		if _boss.global_position.x - _player.global_position.x < 112.0:
			break
	Input.action_press(&"jump")
	await _frames(30)
	Input.action_release(&"jump")
	await _frames(20)
	_check(_player.get_health().current_health < before, "pular por cima da investida não adianta (o chefe é alto demais)")
	await _wait_state(&"Idle", 240)
	await _clear_rocks()

	await _reset_boss(Vector2(640, FLOOR_Y), -1)
	_place_player(Vector2(260, FLOOR_Y), 1)
	await _wait_player_ready()
	before = _player.get_health().current_health
	_go(&"Charge")
	for f: int in 200:
		await _frames(1)
		if _player.get_health().current_health < before:
			break
	_check(_player.get_health().current_health <= before - _boss.charge_damage,
		"parado no chão a investida machuca (%d de dano)" % (before - _player.get_health().current_health))
	await _wait_state(&"Idle", 240)
	await _clear_rocks()


## Começando no chão ao pé do andaime do meio no meio do aviso da investida,
## o herói sobe a tempo e a investida passa por baixo sem machucar.
func _test_climb_escapes_charge() -> void:
	await _reset_boss(Vector2(620, FLOOR_Y), -1)
	_place_player(Vector2(MID_SCAFFOLD_X, FLOOR_Y), 1)
	await _wait_player_ready()
	var before: int = _player.get_health().current_health
	_go(&"Charge")
	await _frames(int(_boss.charge_telegraph_time * 30.0))
	var low: bool = await _jump_onto(STEP_LOW_Y)
	var top: bool = await _jump_onto(STEP_TOP_Y)
	_check(low and top, "fugir subindo: o herói chega ao degrau de cima do andaime do meio")
	await _wait_state(&"Stunned", 240)
	_check(_boss.global_position.x < MID_SCAFFOLD_X, "fugir subindo: a investida passa por baixo do andaime")
	_check(_player.get_health().current_health == before, "fugir subindo: o herói não leva dano")
	await _wait_state(&"Idle", 240)
	await _clear_rocks()


## Em cima do degrau de cima do andaime (hero_platform), a investida passa por
## baixo; no degrau de baixo ela ainda pega.
func _test_step_dodges_charge() -> void:
	await _reset_boss(Vector2(600, FLOOR_Y), -1)
	_place_player(Vector2(STEP_X, STEP_TOP_Y), 1)
	await _wait_player_ready()
	_check(_player.is_on_floor() and absf(_player.global_position.y - STEP_TOP_Y) < 1.0, "o herói fica em pé no degrau de cima")
	var before: int = _player.get_health().current_health
	_go(&"Charge")
	await _wait_state(&"Stunned", 200)
	_check(_boss.global_position.x < STEP_X, "degrau: o chefe passou por baixo do degrau")
	_check(_player.get_health().current_health == before, "no degrau de cima a investida não pega o herói")
	await _wait_state(&"Idle", 240)
	await _clear_rocks()

	await _reset_boss(Vector2(600, FLOOR_Y), -1)
	_place_player(Vector2(STEP_X + 40.0, STEP_LOW_Y), 1)
	await _wait_player_ready()
	before = _player.get_health().current_health
	_go(&"Charge")
	for f: int in 200:
		await _frames(1)
		if _player.get_health().current_health < before:
			break
	_check(_player.get_health().current_health < before, "no degrau de baixo a investida ainda pega o herói")
	await _wait_state(&"Idle", 240)
	await _clear_rocks()


## Ondas do pouso: duas, uma para cada lado; machucam no chão e não pegam quem pula.
func _test_waves() -> void:
	await _reset_boss(Vector2(320, FLOOR_Y), -1)
	_boss.set_physics_process(false)
	_place_player(Vector2(200, FLOOR_Y), 1)
	await _wait_player_ready()
	var before: int = _player.get_health().current_health
	var waves: Array[Projectile] = _boss.spawn_quake_waves()
	_check(waves.size() == 2 and waves[0].direction != waves[1].direction, "pouso: duas ondas, uma para cada lado")
	_check(waves.all(func(w: Projectile) -> bool: return w.is_in_group(Boss.PROJECTILE_GROUP)),
		"as ondas entram no grupo boss_projectile")
	await _frames(6)
	await _hold(&"jump", 24)
	await _frames(60)
	_check(_player.get_health().current_health == before, "pulando, a onda passa por baixo do herói")
	_place_player(Vector2(200, FLOOR_Y), 1)
	await _frames(2)
	_boss.spawn_quake_waves()
	await _frames(50)
	_check(_player.get_health().current_health < before, "no chão, a onda acerta o herói")
	_boss.set_physics_process(true)
	await _frames(60)


## O salto de verdade: sobe, pousa e solta as duas ondas.
func _test_leap() -> void:
	_player.get_health().invulnerable = true
	await _reset_boss(Vector2(460, FLOOR_Y), -1)
	_place_player(Vector2(300, FLOOR_Y), 1)
	await _frames(2)
	_go(&"Leap")
	_check(_pose() == BossRhino.POSE_CROUCH, "salto: abaixa o corpo no aviso (%s)" % _pose())
	var went_up: bool = false
	var waves: int = 0
	for f: int in 200:
		await _frames(1)
		went_up = went_up or _boss.global_position.y < FLOOR_Y - 40.0
		waves = maxi(waves, _quakes().size())
		if waves >= 2:
			break
	_check(went_up, "salto: sobe bem alto")
	_check(waves == 2, "salto: ao pousar solta duas ondas (%d)" % waves)
	await _wait_state(&"Idle", 120)
	_check(_state() == &"Idle", "salto: volta ao parado")
	_player.get_health().invulnerable = false
	await _frames(60)


## Pedras do teto: caem onde foi marcado, ficam como obstáculo e somem.
func _test_rocks() -> void:
	_player.get_health().invulnerable = true
	await _reset_boss(Vector2(460, FLOOR_Y), -1)
	_place_player(Vector2(250, FLOOR_Y), 1)
	await _frames(2)
	_go(&"Rocks")
	await _frames(int(_boss.drill_telegraph_time * 60.0) + 2)
	_check(_pose() == BossRhino.POSE_DRILL, "pedras: crava a broca no chão (%s)" % _pose())
	var rocks: Array = _rocks()
	_check(rocks.size() == _boss.rock_count, "pedras: %d marcas (%d)" % [_boss.rock_count, rocks.size()])
	if rocks.is_empty():
		return
	_check(absf((rocks[0] as RhinoRock).get_mark().x - _player.global_position.x) < 1.0, "pedras: a primeira marca fica no herói")
	var marks: Array[Vector2] = []
	for rock: RhinoRock in rocks:
		marks.append(rock.get_mark())
		_check(not rock.is_falling() and not rock.get_body().visible, "pedras: primeiro só a marca (a pedra ainda não caiu)")
	var spread_ok: bool = true
	for i: int in marks.size():
		for j: int in range(i + 1, marks.size()):
			spread_ok = spread_ok and absf(marks[i].x - marks[j].x) >= _boss.rock_spacing
	_check(spread_ok, "pedras: marcas afastadas entre si")
	var all_landed: bool = false
	for f: int in 180:
		await _frames(1)
		all_landed = rocks.all(func(r: RhinoRock) -> bool: return is_instance_valid(r) and r.is_resting())
		if all_landed:
			break
	_check(all_landed, "pedras: todas caem")
	var on_mark: bool = true
	for i: int in rocks.size():
		var body: StaticBody2D = (rocks[i] as RhinoRock).get_body()
		on_mark = on_mark and absf(body.global_position.x - marks[i].x) < 0.5 \
			and absf(body.global_position.y + (rocks[i] as RhinoRock).half_width - marks[i].y) < 0.5
	_check(on_mark, "pedras: cada uma cai exatamente onde foi marcada")
	# a pedra longe do herói vira obstáculo sólido (camada world)
	_place_player(Vector2(80, FLOOR_Y), 1)
	await _frames(3)
	var solid: bool = rocks.all(func(r: RhinoRock) -> bool: return r.get_body().collision_layer == 1)
	_check(solid, "pedras: no chão viram obstáculo")
	var rest: float = (rocks[0] as RhinoRock).rest_time
	await _frames(int(rest * 60.0) + 10)
	_check(_rocks().is_empty(), "pedras: somem depois de alguns segundos")
	_player.get_health().invulnerable = false
	await _wait_state(&"Idle", 60)
	await _frames(30)


## Furioso: duas investidas seguidas (vira no meio) e mais pedras.
func _test_enraged_charge() -> void:
	_player.get_health().invulnerable = true
	_boss.health.current_health = _boss.health.max_health / 2
	_check(_boss.is_enraged(), "metade da vida: furioso")
	await _reset_boss(Vector2(320, FLOOR_Y), -1)
	_place_player(Vector2(200, FLOOR_Y), 1)
	await _frames(2)
	_go(&"Charge")
	var runs: int = 0
	var was_running: bool = false
	var facings: Array[int] = []
	for f: int in 400:
		await _frames(1)
		var running: bool = _pose() == BossRhino.POSE_RUN
		if running and not was_running:
			runs += 1
			facings.append(_boss.facing)
			# o herói vai para o outro lado para a 2ª investida virar
			_place_player(Vector2(500 if _boss.facing < 0 else 140, FLOOR_Y), 1)
		was_running = running
		if _state() == &"Stunned":
			break
	_check(runs == 2, "furioso: duas investidas seguidas (%d)" % runs)
	_check(facings.size() == 2 and facings[0] != facings[1], "furioso: vira no meio (%s)" % str(facings))
	_check(_state() == &"Stunned", "furioso: depois da 2ª fica tonto")
	await _wait_state(&"Idle", 200)
	await _clear_rocks()
	_go(&"Rocks")
	await _frames(int(_boss.drill_telegraph_time * 60.0) + 2)
	_check(_rocks().size() == _boss.enraged_rock_count,
		"furioso: mais pedras (%d, normal %d)" % [_rocks().size(), _boss.rock_count])
	await _wait_state(&"Idle", 200)
	_player.get_health().invulnerable = false


## Vitória: sem dano por contato na morte, projéteis somem, portas abrem e o
## GameState marca o chefe.
func _test_victory() -> void:
	_check(not _arena.exit_hint.visible, "antes da vitória a mensagem fica escondida")
	var door: SceneDoor = _arena.get_node("DoorToMine") as SceneDoor
	_check(not door.active, "durante a luta a porta de volta fica fechada")
	_boss.spawn_quake_waves()
	_boss.drop_rocks(2)
	await _frames(1)
	_check(not get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).is_empty(), "antes da derrota há ondas e pedras do chefe")
	_boss.health.take_damage(999, _player.global_position)
	await _frames(2)
	_check(get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).is_empty(), "na derrota, ondas e pedras somem")
	_check(not _boss.contact_hitbox.active, "na derrota, encostar no chefe não machuca")
	var max_explosions: int = 0
	for i: int in 40:
		await _frames(1)
		max_explosions = maxi(max_explosions, _arena.get_children().filter(func(n: Node) -> bool: return n is Explosion).size())
	_check(max_explosions >= 2, "na derrota saem explosões em sequência")
	for i: int in 300:
		if not is_instance_valid(_boss):
			break
		await _frames(1)
	_check(not is_instance_valid(_boss), "o chefe some depois da derrota")
	_check(_arena.exit_hint.visible, "vencer mostra a mensagem de vitória")
	_check(door.active, "vencer abre a porta de volta para a mina")
	_check(door.target_entry == &"from_rhino", "a porta leva à entrada from_rhino da mina")
	_check(GameState.is_boss_defeated(&"rhino"), "o GameState marca o Rinoceronte como derrotado")
	_check(GameState.is_form_unlocked(load("res://data/forms/rhino_form.tres")), "vencer libera a Forma Rinoceronte")


## Cavar: crava as brocas, afunda e some (sem levar nem dar dano), vai por
## baixo da terra até o herói, o chão treme e ele sai rasgando para cima.
## `dodge`: o herói sai de cima durante o tremor e não leva dano.
func _test_burrow(dodge: bool) -> void:
	await _clear_rocks()
	await _reset_boss(Vector2(460, FLOOR_Y), -1)
	_place_player(Vector2(250, FLOOR_Y), 1)
	await _wait_player_ready()
	var tag: String = "cavar (desvia)" if dodge else "cavar"
	_go(&"Burrow")
	await _frames(int(_boss.burrow_telegraph_time * 60.0) + 2)
	_check(_pose() == BossRhino.POSE_DIG, "%s: afunda no chão girando as brocas (%s)" % [tag, _pose()])
	for f: int in 60:
		if _boss.is_underground():
			break
		await _frames(1)
	await _frames(2)
	_check(_boss.is_underground(), "%s: some embaixo da terra" % tag)
	var hurt_shape: CollisionShape2D = _boss.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
	_check(hurt_shape.disabled and not _boss.get_node("Visual").visible,
		"%s: embaixo da terra não aparece nem leva dano" % tag)
	var start_x: float = _boss.global_position.x
	var moved: bool = false
	for f: int in 180:
		await _frames(1)
		moved = moved or absf(_boss.global_position.x - start_x) > 40.0
		if moved and _boss.velocity.x == 0.0:
			break
	_check(moved, "%s: anda por baixo da terra até o herói" % tag)
	_check(absf(_boss.global_position.x - _player.global_position.x) <= _boss.burrow_arrive_distance + 6.0,
		"%s: para embaixo do herói (%.0f px)" % [tag, absf(_boss.global_position.x - _player.global_position.x)])
	_check(_boss.is_underground(), "%s: avisa (chão tremendo) antes de sair" % tag)
	var before: int = _player.get_health().current_health
	if dodge:
		_place_player(Vector2(_player.global_position.x - 120.0, FLOOR_Y), -1)
	var went_up: bool = false
	for f: int in 120:
		await _frames(1)
		went_up = went_up or (not _boss.is_underground() and _boss.global_position.y < FLOOR_Y - 30.0)
		if went_up:
			break
	_check(went_up, "%s: sai do chão pulando para cima" % tag)
	await _frames(5)
	if dodge:
		_check(_player.get_health().current_health == before, "cavar: quem sai de cima no tremor não leva dano")
	else:
		_check(_player.get_health().current_health <= before - _boss.emerge_damage,
			"cavar: quem fica em cima leva dano ao sair do chão (%d -> %d)" % [before, _player.get_health().current_health])
	await _wait_state(&"Idle", 180)
	_check(_state() == &"Idle", "%s: pousa, levanta e volta ao parado" % tag)
	_check(_boss.contact_hitbox.damage == 0, "%s: de volta ao parado, encostar não machuca" % tag)
	await _frames(30)


## Tamanho na tela: brutamontes (mais da metade da tela em pé), mas abaixo de
## MAX_SCREEN_HEIGHT_RATIO, e bem maior que o herói.
func _check_size() -> void:
	var sprite: AnimatedSprite2D = _boss.get_node("Visual/Sprite") as AnimatedSprite2D
	var screen_h: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	for pose: StringName in [BossRhino.POSE_IDLE, BossRhino.POSE_CHARGE, BossRhino.POSE_LEAP]:
		var used: Rect2i = sprite.sprite_frames.get_frame_texture(pose, 0).get_image().get_used_rect()
		_check(used.size.y < screen_h * MAX_SCREEN_HEIGHT_RATIO,
			"tamanho (%s): %d px de altura, menos de %d%% da tela" % [pose, used.size.y, roundi(MAX_SCREEN_HEIGHT_RATIO * 100.0)])
	var idle_h: int = sprite.sprite_frames.get_frame_texture(BossRhino.POSE_IDLE, 0).get_image().get_used_rect().size.y
	_check(idle_h > HERO_SPRITE_HEIGHT * MIN_HERO_RATIO, "o chefe é bem maior que o herói (%d px)" % idle_h)


func _reset_boss(position: Vector2, facing: int) -> void:
	_go(&"Idle")
	_boss.global_position = position
	_boss.velocity = Vector2.ZERO
	_boss.set_facing(facing)
	await _frames(2)
	_boss.global_position = position
	_boss.set_facing(facing)


func _go(state: StringName) -> void:
	_machine.transition_to(state)


func _state() -> StringName:
	return _machine.current_state.name


func _wait_state(state: StringName, max_frames: int) -> void:
	for f: int in max_frames:
		if is_instance_valid(_boss) and _state() == state:
			return
		await _frames(1)


## Espera o herói ficar pronto para levar dano de novo (vida cheia, sem a
## piscada de invencibilidade).
func _wait_player_ready() -> void:
	var health: HealthComponent = _player.get_health()
	health.set_current(health.max_health)
	for f: int in 120:
		if not health.is_invincible() and _player.is_on_floor():
			break
		await _frames(1)
	await _frames(2)


func _clear_rocks() -> void:
	for rock: Node in _rocks():
		rock.queue_free()
	await _frames(1)


func _rocks() -> Array:
	return get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).filter(func(n: Node) -> bool: return n is RhinoRock)


func _quakes() -> Array:
	return get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).filter(func(n: Node) -> bool: return n is TigerQuake)


func _count_glints() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is BossGlint).size()


func _pose() -> StringName:
	return (_boss.get_node("Visual/Sprite") as AnimatedSprite2D).animation


## Pula (segurando o botão) e espera pousar num degrau na altura `top_y`.
## Devolve se pousou lá.
func _jump_onto(top_y: float) -> bool:
	Input.action_press(&"jump")
	await _frames(20)
	Input.action_release(&"jump")
	for f: int in 60:
		if _player.is_on_floor():
			break
		await _frames(1)
	return _player.is_on_floor() and absf(_player.global_position.y - top_y) < 1.0


func _place_player(position: Vector2, facing: int) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(facing)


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
