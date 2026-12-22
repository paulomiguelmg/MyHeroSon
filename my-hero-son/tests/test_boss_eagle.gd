extends Node

## Teste automático da luta contra a Águia (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_boss_eagle.tscn
## Confere: apresentação (despenca do alto e abre as asas), tamanho na tela,
## pairar ao lado do herói, mergulho de garras (aviso, mira que trava, acerta
## quem fica parado, erra quem sai da marca, fica presa no chão e leva tiro do
## chão), penas-lâmina (acertam quem fica parado, o vão do leque salva, ficam
## cravadas no chão), ventania (empurra para a borda onde caem penas; andar
## contra o vento salva), tiro do degrau x do chão, fúria (mergulhos
## seguidos, duas rajadas, ventania que vira mergulho) e vitória.

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_eagle.tscn")
const INTRO_TIMEOUT_FRAMES: int = 400
const FLOOR_Y: float = 248.0
## Degrau da esquerda (pés do herói em cima dele).
const LEFT_STEP: Vector2 = Vector2(136, 176)
const RECOVER_FRAMES: int = 75
## Tamanho máximo dela na tela (fração da altura e da largura) e quanto maior
## que o herói (~60 px de arte) ela precisa ser.
const MAX_SCREEN_HEIGHT_RATIO: float = 0.35
const MAX_SCREEN_WIDTH_RATIO: float = 0.2
const HERO_HEIGHT: float = 60.0
const MIN_HERO_RATIO: float = 1.4
## Altura do peito do herói (onde as penas miram) para achar o vão do leque.
const CHEST_Y: float = FLOOR_Y - BossEagle.TARGET_CHEST_HEIGHT

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _boss: BossEagle


func _ready() -> void:
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_boss = _arena.boss as BossEagle
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	await _test_intro()
	_check_size()
	# Daqui em diante ela só ataca quando o teste mandar.
	_boss.idle_time = 999.0
	_boss.enraged_idle_time = 999.0
	_go(&"Hover")
	_check(_boss.contact_hitbox.body_contact and _boss.contact_hitbox.damage == 1,
		"deslocamento normal do chefe ativa contato de 1 PV")
	await _test_hover()
	await _test_dive_hits()
	await _test_dive_dodge()
	await _test_feathers_hit()
	await _test_feathers_dodge()
	await _test_gale_pushes()
	await _test_gale_resisted()
	await _test_shot_heights()
	await _test_enraged()
	await _test_victory()


## 1. Apresentação: despenca na pose do mergulho com rastro, abre as asas
## (batida) na altura de voo e a luta começa.
func _test_intro() -> void:
	var frames: int = 0
	var saw_strike: bool = false
	var saw_beat: bool = false
	var contact_in_intro: bool = false
	var max_trail: int = 0
	while _state() == &"Intro" and frames < INTRO_TIMEOUT_FRAMES:
		contact_in_intro = contact_in_intro or _boss.contact_hitbox.active
		await _frames(1)
		frames += 1
		max_trail = maxi(max_trail, _arena.get_children().filter(func(n: Node) -> bool: return n is Sprite2D and n.modulate.a < 1.0).size())
		saw_strike = saw_strike or (_boss.get_pose() == BossEagle.POSE_STRIKE and _boss.velocity.length() > 100.0)
		saw_beat = saw_beat or _boss.get_pose() == BossEagle.POSE_BEAT
	_check(saw_strike, "ela chega despencando na pose do mergulho")
	_check(saw_beat, "ao parar ela abre as asas com uma batida")
	_check(max_trail >= 3, "no mergulho da chegada fica um rastro (%d cópias)" % max_trail)
	_check(not contact_in_intro, "na chegada, encostar nela não machuca")
	_check(frames < INTRO_TIMEOUT_FRAMES, "a Águia sai da apresentação")
	_check(not _boss.health.invulnerable, "depois da apresentação ela leva dano")
	_check(absf(_boss.global_position.y - _boss.hover_y) < 12.0,
		"ela chega na altura de voo (y %.0f)" % _boss.global_position.y)


## 2. Pairando: ao lado do herói (nunca em cima) e na altura de voo.
func _test_hover() -> void:
	_boss.contact_hitbox.active = false
	_place_player(Vector2(200, FLOOR_Y))
	await _frames(150)
	var gap: float = absf(_boss.global_position.x - _player.global_position.x)
	_check(absf(gap - _boss.hover_offset) < 14.0, "paira ao lado do herói (distância %.0f)" % gap)
	_check(absf(_boss.global_position.y - _boss.hover_y) <= _boss.hover_bob_amplitude + 3.0,
		"paira na altura de voo (y %.0f)" % _boss.global_position.y)
	_boss.contact_hitbox.active = true


## 3. Mergulho de garras em quem fica parado: aviso, trava, acerta, fica
## presa no chão (janela: o tiro do chão acerta) e se solta voando.
func _test_dive_hits() -> void:
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	var health_before: int = _player.get_health().current_health
	_go(&"TalonDive", {"chain": 1})
	var sight: Line2D = _boss.get_node("DiveSight") as Line2D
	var mark: Line2D = _boss.get_node("DiveMark") as Line2D
	var saw_wings_up: bool = false
	var saw_glint: bool = false
	var saw_sight: bool = false
	var mark_on_hero: bool = false
	var saw_lock: bool = false
	var saw_strike: bool = false
	var highest: float = _boss.global_position.y
	for i: int in 240:
		await _frames(1)
		highest = minf(highest, _boss.global_position.y)
		saw_wings_up = saw_wings_up or _boss.get_pose() == BossEagle.POSE_WINGS_UP
		saw_glint = saw_glint or _count_glints() > 0
		if sight.visible:
			saw_sight = true
			mark_on_hero = mark_on_hero or absf(mark.global_position.x - _player.global_position.x) < 4.0
			saw_lock = saw_lock or sight.default_color == BossEagle.SIGHT_LOCK_COLOR
		saw_strike = saw_strike or _boss.get_pose() == BossEagle.POSE_STRIKE
		if _dive_state().is_stuck():
			break
	_check(highest < _boss.hover_y - 60.0, "antes do mergulho ela sobe bem alto (y %.0f)" % highest)
	_check(saw_wings_up, "no aviso ela ergue as asas (pose wings_up)")
	_check(saw_glint, "no aviso as garras brilham")
	_check(saw_sight and mark_on_hero, "uma linha e uma marca no chão seguem o herói")
	_check(saw_lock, "no fim do aviso a mira trava (linha clara)")
	_check(saw_strike, "ela despenca na pose do mergulho (garras para baixo)")
	_check(_player.get_health().current_health < health_before, "o mergulho de garras acerta o herói parado")
	_check(_dive_state().is_stuck(), "depois do mergulho ela fica presa no chão")
	_check(_boss.get_pose() == BossEagle.POSE_STUCK, "presa, as garras ficam cravadas (pose stuck)")
	_check(absf(_boss.global_position.y - (FLOOR_Y - BossEagle.STUCK_GROUND)) < 2.0,
		"presa, ela fica no chão (tronco em y %.0f)" % _boss.global_position.y)
	_check(not _boss.contact_hitbox.active, "presa, encostar nela não machuca (janela para o golpe)")
	# Janela de dano: do chão o tiro reto acerta.
	await _frames(20)
	_place_player(Vector2(_boss.global_position.x - 120.0, FLOOR_Y))
	var boss_health: int = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(30)
	_check(_boss.health.current_health < boss_health, "presa no chão, o tiro do chão acerta")
	var saw_beat: bool = false
	var rose: bool = false
	for i: int in 200:
		await _frames(1)
		saw_beat = saw_beat or _boss.get_pose() == BossEagle.POSE_BEAT
		rose = rose or _boss.velocity.y < -50.0
		if _state() == &"Hover":
			break
	_check(saw_beat and rose, "ela arranca as garras com uma batida de asas e sobe")
	_check(_state() == &"Hover", "depois do mergulho ela volta a pairar")
	await _frames(RECOVER_FRAMES)


## 4. Sair da marca depois da trava escapa do mergulho.
func _test_dive_dodge() -> void:
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	var sight: Line2D = _boss.get_node("DiveSight") as Line2D
	_go(&"TalonDive", {"chain": 1})
	for i: int in 200:
		await _frames(1)
		if sight.visible and sight.default_color == BossEagle.SIGHT_LOCK_COLOR:
			break
	var locked_x: float = (_boss.get_node("DiveMark") as Line2D).global_position.x
	_place_player(Vector2(locked_x + 130.0, FLOOR_Y))
	var health_before: int = _player.get_health().current_health
	for i: int in 120:
		await _frames(1)
		if _dive_state().is_stuck():
			break
	_check(_dive_state().is_stuck(), "o mergulho termina presa no chão")
	_check(absf(_boss.global_position.x - locked_x) < 6.0, "ela mergulha na marca travada, não no herói")
	_check(_player.get_health().current_health == health_before, "sair da marca depois da trava escapa do mergulho")
	await _wait_state(&"Hover", 200)
	await _frames(RECOVER_FRAMES)


## 5. Penas-lâmina: leque de 5 que acerta quem fica parado.
func _test_feathers_hit() -> void:
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	_clear_projectiles()
	var health_before: int = _player.get_health().current_health
	_go(&"Feathers", {"volleys": 1})
	var saw_wings_up: bool = false
	var max_glints: int = 0
	for i: int in 200:
		await _frames(1)
		saw_wings_up = saw_wings_up or _boss.get_pose() == BossEagle.POSE_WINGS_UP
		max_glints = maxi(max_glints, _count_glints())
		if _feathers().size() > 0:
			break
	_check(saw_wings_up, "antes das penas ela ergue as asas (aviso)")
	_check(max_glints >= 2, "as pontas das duas asas brilham (%d brilhos)" % max_glints)
	_check(_feathers().size() == 5, "solta um leque de 5 penas (%d)" % _feathers().size())
	_check(_boss.get_pose() == BossEagle.POSE_BEAT, "as penas saem numa batida de asas")
	_check(_boss.global_position.y < _boss.hover_y - 40.0, "as penas vêm do alto (y %.0f)" % _boss.global_position.y)
	var saw_stuck: bool = false
	for i: int in 90:
		await _frames(1)
		for feather: EagleFeather in _feathers():
			saw_stuck = saw_stuck or feather.is_stuck()
	_check(_player.get_health().current_health < health_before, "as penas acertam o herói parado")
	_check(saw_stuck, "as penas que erram ficam cravadas no chão")
	await _wait_state(&"Hover", 120)
	await _frames(RECOVER_FRAMES)


## 6. No vão do leque o herói escapa.
func _test_feathers_dodge() -> void:
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	_clear_projectiles()
	_go(&"Feathers", {"volleys": 1})
	for i: int in 200:
		await _frames(1)
		if _feathers().size() > 0:
			break
	# Onde cada pena cruza a altura do peito; o herói vai para o meio de um vão.
	var crossings: Array[float] = []
	for feather: EagleFeather in _feathers():
		var t: float = (CHEST_Y - feather.global_position.y) / feather.aim_direction.y
		crossings.append(feather.global_position.x + feather.aim_direction.x * t)
	crossings.sort()
	var gap_x: float = (crossings[2] + crossings[3]) / 2.0
	_place_player(Vector2(gap_x, FLOOR_Y))
	var health_before: int = _player.get_health().current_health
	await _frames(90)
	_check(_player.get_health().current_health == health_before,
		"no vão do leque (x %.0f, vão de %.0f px) as penas não acertam" % [gap_x, crossings[3] - crossings[2]])
	await _wait_state(&"Hover", 120)
	await _frames(RECOVER_FRAMES)


## 7. Ventania: o herói parado é empurrado para a borda e as penas o acertam.
func _test_gale_pushes() -> void:
	await _hover_at(Vector2(450, _boss.hover_y), Vector2(320, FLOOR_Y))
	_clear_projectiles()
	var health_before: int = _player.get_health().current_health
	_go(&"Gale")
	var gale: Node = _boss.get_node("StateMachine/Gale")
	for i: int in 200:
		await _frames(1)
		if gale.call(&"get_push") != 0:
			break
	var push: int = gale.call(&"get_push")
	_check(push != 0, "a ventania começa")
	_check(is_instance_valid(_boss.wind), "a ventania põe um vento na arena")
	_check(_boss.get_pose() == BossEagle.POSE_GUST, "ela bate as asas sem parar (pose gust)")
	_check(signf(_player.global_position.x - _boss.global_position.x) == float(push),
		"o vento sopra dela para o herói")
	var start_x: float = _player.global_position.x
	var dropped: int = 0
	for i: int in 260:
		await _frames(1)
		dropped = maxi(dropped, _feathers().size())
		if _state() == &"Hover" and _player.get_health().current_health < health_before:
			break
	var moved: float = (_player.global_position.x - start_x) * push
	_check(moved > 80.0, "o vento empurra o herói parado para a borda (%.0f px)" % moved)
	_check(dropped > 0, "na ventania caem penas do alto")
	_check(not is_instance_valid(_boss.wind), "no fim da ventania o vento some")
	for i: int in 120:
		if _player.get_health().current_health < health_before:
			break
		await _frames(1)
	_check(_player.get_health().current_health < health_before, "empurrado para a borda, as penas acertam o herói")
	await _wait_state(&"Hover", 120)
	_clear_projectiles()
	await _frames(RECOVER_FRAMES)


## 8. Andando contra o vento, o herói fica fora da faixa das penas.
func _test_gale_resisted() -> void:
	await _hover_at(Vector2(450, _boss.hover_y), Vector2(320, FLOOR_Y))
	_clear_projectiles()
	_go(&"Gale")
	var gale: Node = _boss.get_node("StateMachine/Gale")
	for i: int in 200:
		await _frames(1)
		if gale.call(&"get_push") != 0:
			break
	var push: int = gale.call(&"get_push")
	_place_player(_player.global_position)
	var health_before: int = _player.get_health().current_health
	var against: StringName = &"move_left" if push > 0 else &"move_right"
	Input.action_press(against)
	for i: int in 260:
		await _frames(1)
		if _state() == &"Hover":
			break
	Input.action_release(against)
	var zone: Vector2 = gale.call(&"get_zone")
	var hero_x: float = _player.global_position.x
	_check(hero_x < zone.x or hero_x > zone.y, "contra o vento o herói fica fora da faixa das penas (x %.0f)" % hero_x)
	await _frames(100)
	_check(_player.get_health().current_health == health_before, "andando contra o vento as penas não acertam")
	_clear_projectiles()
	await _frames(RECOVER_FRAMES)


## 9. Do degrau o tiro reto acerta a Águia pairando; do chão passa por baixo.
func _test_shot_heights() -> void:
	await _hover_at(Vector2(300, _boss.hover_y), LEFT_STEP)
	_check(_player.is_on_floor(), "o herói fica em pé no degrau")
	var boss_health: int = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(30)
	_check(_boss.health.current_health < boss_health, "do degrau, o tiro acerta a Águia no ar")
	await _hover_at(Vector2(300, _boss.hover_y), Vector2(136, FLOOR_Y))
	boss_health = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(30)
	_check(_boss.health.current_health == boss_health, "do chão, sem pular, o tiro passa por baixo")


## 10. Furiosa: mergulhos seguidos com janela menor, duas rajadas de penas e
## ventania que termina em mergulho.
func _test_enraged() -> void:
	_boss.health.current_health = _boss.health.max_health / 2
	_check(_boss.is_enraged(), "com metade da vida ela fica furiosa")
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	_boss.contact_hitbox.active = false
	_go(&"TalonDive")
	var stuck_count: int = 0
	var stuck_frames: int = 0
	var was_stuck: bool = false
	for i: int in 600:
		await _frames(1)
		_place_player(Vector2(200, FLOOR_Y))
		var stuck: bool = _state() == &"TalonDive" and _dive_state().is_stuck()
		if stuck and not was_stuck:
			stuck_count += 1
		if stuck and stuck_count == 1:
			stuck_frames += 1
		was_stuck = stuck
		if _state() == &"Hover":
			break
	_check(stuck_count == _boss.enraged_dive_chain, "furiosa, ela emenda %d mergulhos (%d)" % [_boss.enraged_dive_chain, stuck_count])
	_check(stuck_frames < int(_boss.stuck_time * 60.0) - 10, "furiosa, fica presa menos tempo (%d quadros)" % stuck_frames)
	await _frames(RECOVER_FRAMES)
	# Duas rajadas de penas.
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	_clear_projectiles()
	_go(&"Feathers")
	var thrown: int = 0
	var seen: Array[Node] = []
	for i: int in 300:
		await _frames(1)
		_place_player(Vector2(200, FLOOR_Y))
		for feather: EagleFeather in _feathers():
			if not seen.has(feather):
				seen.append(feather)
				thrown += 1
		if _state() == &"Hover":
			break
	_check(thrown == 2 * _boss.feather_spread.size(), "furiosa, solta duas rajadas de penas (%d penas)" % thrown)
	_clear_projectiles()
	await _frames(RECOVER_FRAMES)
	# Ventania que vira mergulho.
	await _hover_at(Vector2(450, _boss.hover_y), Vector2(320, FLOOR_Y))
	_go(&"Gale")
	var went_to_dive: bool = false
	for i: int in 500:
		await _frames(1)
		_player.get_health().current_health = _player.get_health().max_health
		if _state() == &"TalonDive":
			went_to_dive = true
			break
	_check(went_to_dive, "furiosa, a ventania termina num mergulho de garras")
	await _wait_state(&"Hover", 400)
	_boss.contact_hitbox.active = true
	_clear_projectiles()
	await _frames(RECOVER_FRAMES)


## 11. Vitória no meio da ventania: vento e penas somem, explosões, mensagem,
## porta de volta aberta e o GameState grava.
func _test_victory() -> void:
	await _hover_at(Vector2(450, _boss.hover_y), Vector2(320, FLOOR_Y))
	var door: SceneDoor = _arena.get_node("DoorToAirbase") as SceneDoor
	_check(not door.active, "durante a luta a porta de volta fica fechada")
	_go(&"Gale")
	for i: int in 200:
		await _frames(1)
		if is_instance_valid(_boss.wind) and _feathers().size() > 0:
			break
	_boss.throw_feathers()
	_boss.health.take_damage(_boss.health.current_health, Vector2.ZERO)
	await _frames(3)
	_check(not is_instance_valid(_boss.wind), "na derrota o vento some")
	_check(get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).is_empty(), "na derrota as penas somem")
	var max_explosions: int = 0
	for i: int in 40:
		await _frames(1)
		max_explosions = maxi(max_explosions, _arena.get_children().filter(func(n: Node) -> bool: return n is Explosion).size())
	_check(max_explosions >= 2, "na derrota saem explosões em sequência (%d juntas)" % max_explosions)
	for i: int in 300:
		await _frames(1)
		if _arena.exit_hint.visible:
			break
	_check(_arena.exit_hint.visible, "vencer mostra a mensagem de vitória")
	_check(door.active, "vencer abre a porta de volta para a base aérea")
	_check(GameState.is_boss_defeated(&"eagle"), "o GameState marca a Águia como derrotada")


## Tamanho na tela: pairando e com as asas abertas na horizontal (a pose mais
## larga) ela cabe nos limites e continua bem maior que o herói.
func _check_size() -> void:
	var sprite: AnimatedSprite2D = _boss.get_node("Visual/Sprite") as AnimatedSprite2D
	var screen := Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	for pose: Array in [[BossEagle.POSE_HOVER, 0], [BossEagle.POSE_BEAT, 0], [BossEagle.POSE_BEAT, 1]]:
		var used: Rect2i = sprite.sprite_frames.get_frame_texture(pose[0], pose[1]).get_image().get_used_rect()
		_check(used.size.y < screen.y * MAX_SCREEN_HEIGHT_RATIO,
			"%s/%d: %d px de altura, menos de %d%% da tela" % [pose[0], pose[1], used.size.y, roundi(MAX_SCREEN_HEIGHT_RATIO * 100.0)])
		_check(used.size.x < screen.x * MAX_SCREEN_WIDTH_RATIO,
			"%s/%d: %d px de largura, menos de %d%% da tela" % [pose[0], pose[1], used.size.x, roundi(MAX_SCREEN_WIDTH_RATIO * 100.0)])
		_check(maxi(used.size.x, used.size.y) > HERO_HEIGHT * MIN_HERO_RATIO,
			"%s/%d: ela é bem maior que o herói" % [pose[0], pose[1]])


## Põe a Águia pairando em `boss_point` e o herói em `player_point`, parados.
func _hover_at(boss_point: Vector2, player_point: Vector2) -> void:
	_go(&"Hover")
	_place_player(player_point)
	_boss.global_position = boss_point
	_boss.velocity = Vector2.ZERO
	var offset: float = _boss.hover_offset
	var hover_y: float = _boss.hover_y
	var bob: float = _boss.hover_bob_amplitude
	_boss.hover_offset = absf(boss_point.x - player_point.x)
	_boss.hover_y = boss_point.y
	_boss.hover_bob_amplitude = 0.0
	await _frames(20)
	_boss.global_position = boss_point
	_boss.velocity = Vector2.ZERO
	_boss.hover_offset = offset
	_boss.hover_y = hover_y
	_boss.hover_bob_amplitude = bob
	_boss.face_target()


func _dive_state() -> Node:
	return _boss.get_node("StateMachine/TalonDive")


func _feathers() -> Array[EagleFeather]:
	var out: Array[EagleFeather] = []
	for node: Node in _arena.get_children():
		if node is EagleFeather and not node.is_queued_for_deletion():
			out.append(node as EagleFeather)
	return out


func _clear_projectiles() -> void:
	for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
		if node is Projectile:
			node.queue_free()


func _count_glints() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is BossGlint).size()


func _go(state: StringName, data: Dictionary = {}) -> void:
	_boss.get_node("StateMachine").transition_to(state, data)


func _state() -> StringName:
	return _boss.get_node("StateMachine").current_state.name


func _wait_state(state: StringName, max_frames: int) -> void:
	for i: int in max_frames:
		if _state() == state:
			return
		await _frames(1)


## Põe o herói no lugar com a vida cheia (os testes somam muito dano).
func _place_player(position: Vector2) -> void:
	_player.get_health().current_health = _player.get_health().max_health
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)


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
