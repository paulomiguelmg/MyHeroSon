extends Node

## Teste automático da luta contra o Morcego (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_boss_bat.tscn
## Confere: apresentação, pairar ao lado do herói, leque de ondas sonoras
## (atravessa degraus e acerta), rasante em "V" (acerta quem fica parado,
## erra quem sai da linha depois da trava, volta a subir), pouso (fica no
## chão e leva tiro do chão), tiro de cima do degrau, enxame furioso
## (persegue, cai com 1 tiro, estoura no herói), vitória e o tamanho dela na
## tela (menorzinha, mas maior que o herói).

const ARENA_SCENE: PackedScene = preload("res://levels/rooms/room_boss_bat.tscn")
const INTRO_TIMEOUT_FRAMES: int = 400
const FLOOR_Y: float = 248.0
## Degrau da esquerda (pés do herói em cima dele).
const LEFT_STEP: Vector2 = Vector2(136, 176)
const RECOVER_FRAMES: int = 75
## Tamanho máximo da chefe na tela (fração da altura e da largura) e quanto
## maior que o herói (~60 px de arte) ela precisa continuar.
const MAX_SCREEN_HEIGHT_RATIO: float = 0.35
const MAX_SCREEN_WIDTH_RATIO: float = 0.2
const HERO_HEIGHT: float = 60.0
const MIN_HERO_RATIO: float = 1.4

var _failures: int = 0
var _arena: BossArena
var _player: Player
var _boss: BossBat


func _ready() -> void:
	GameState.reset()
	_arena = ARENA_SCENE.instantiate() as BossArena
	add_child(_arena)
	_player = _arena.player
	_boss = _arena.boss as BossBat
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	# 1. Apresentação: desce até a altura de voo e a luta começa.
	var frames: int = 0
	var saw_missile: bool = false
	var saw_open: bool = false
	var contact_in_intro: bool = false
	var max_trail: int = 0
	while _state() == &"Intro" and frames < INTRO_TIMEOUT_FRAMES:
		contact_in_intro = contact_in_intro or _boss.contact_hitbox.active
		await _frames(1)
		frames += 1
		max_trail = maxi(max_trail, _arena.get_children().filter(func(n: Node) -> bool: return n is Sprite2D).size())
		saw_missile = saw_missile or (_boss.get_pose() == BossBat.POSE_DIVE and _boss.velocity.length() > 100.0)
		saw_open = saw_open or _boss.get_pose() == BossBat.POSE_ARRIVE
	_check(saw_missile, "ela chega como míssil, de asas fechadas")
	_check(saw_open, "ao parar ela abre as asas (pose arrive)")
	_check(not contact_in_intro, "na chegada, encostar nela não machuca")
	_check(max_trail >= 3, "no mergulho da chegada fica um rastro de míssil (%d cópias)" % max_trail)
	_check(frames < INTRO_TIMEOUT_FRAMES, "o Morcego sai da apresentação")
	_check(not _boss.health.invulnerable, "o Morcego pode levar dano depois da apresentação")
	_check(absf(_boss.global_position.y - _boss.hover_y) < 12.0,
		"ele chega voando na altura de voo (y %.0f)" % _boss.global_position.y)
	_check_size()
	# Daqui em diante ele só ataca quando o teste mandar.
	_boss.idle_time = 999.0
	_boss.enraged_idle_time = 999.0
	# O Pairar já começou com a espera antiga: recomeça com a nova (senão
	# ele pode sortear um ataque no meio do teste).
	_go(&"Hover")
	_check(_boss.contact_hitbox.body_contact and _boss.contact_hitbox.damage == 1,
		"deslocamento normal do chefe ativa contato de 1 PV")
	_boss.contact_hitbox.active = false

	# 2. Pairando: fica ao lado do herói (nunca bem em cima) e na altura de voo.
	_place_player(Vector2(200, FLOOR_Y))
	await _frames(150)
	var gap: float = absf(_boss.global_position.x - _player.global_position.x)
	_check(absf(gap - _boss.hover_offset) < 12.0, "paira ao lado do herói (distância %.0f)" % gap)
	_check(absf(_boss.global_position.y - _boss.hover_y) <= _boss.hover_bob_amplitude + 2.0,
		"paira na altura de voo (y %.0f)" % _boss.global_position.y)

	# 3. Onda sonora: leque de 3 ondas que acerta o herói parado.
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	# Ondas de um ataque anterior (antes de o teste segurar o chefe) atrapalham a contagem.
	_clear_waves()
	var health_before: int = _player.get_health().current_health
	_go(&"Sonic")
	_check(_boss.get_pose() == BossBat.POSE_SCREAM_WINDUP, "antes do grito ela puxa as asas (antecipação)")
	_check(_count_glints() > 0, "no grito a boca brilha (aviso)")
	await _wait_waves()
	_check(_boss.get_pose() == BossBat.POSE_SCREAM, "no grito ela abre bem as asas (pose scream)")
	_check(_count_waves() == 3, "solta um leque de 3 ondas (%d)" % _count_waves())
	await _frames(70)
	_check(_player.get_health().current_health < health_before, "a onda sonora acerta o herói parado")
	await _frames(RECOVER_FRAMES)
	_clear_waves()

	# 4. A onda atravessa o degrau (o herói embaixo dele leva dano).
	await _hover_at(Vector2(136, 60), Vector2(136, FLOOR_Y))
	health_before = _player.get_health().current_health
	_go(&"Sonic")
	await _frames(90)
	_check(_player.get_health().current_health < health_before, "a onda atravessa o degrau")
	await _frames(RECOVER_FRAMES)
	_clear_waves()

	# 5. Rasante: acerta quem fica parado e depois volta a subir.
	_boss.contact_hitbox.active = true
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	health_before = _player.get_health().current_health
	_go(&"Dive", {"land": false})
	var lowest: float = _boss.global_position.y
	var saw_dive_pose: bool = false
	var saw_tuck: bool = false
	var saw_dive_open: bool = false
	var max_speed: float = 0.0
	var first_dive_speed: float = -1.0
	for i: int in 150:
		await _frames(1)
		lowest = maxf(lowest, _boss.global_position.y)
		saw_tuck = saw_tuck or (_boss.get_pose() == BossBat.POSE_TUCK and not saw_dive_pose)
		if _boss.get_pose() == BossBat.POSE_DIVE:
			if not saw_dive_pose:
				first_dive_speed = _boss.velocity.length()
			max_speed = maxf(max_speed, _boss.velocity.length())
		saw_dive_pose = saw_dive_pose or _boss.get_pose() == BossBat.POSE_DIVE
		saw_dive_open = saw_dive_open or (saw_dive_pose and _boss.get_pose() == BossBat.POSE_ARRIVE)
		if _state() == &"Hover":
			break
	_check(saw_tuck, "antes do mergulho ela recolhe as asas (pose tuck)")
	_check(saw_dive_pose, "no mergulho ela fecha as asas (pose dive)")
	_check(first_dive_speed > 0.0 and first_dive_speed < max_speed - 50.0,
		"o mergulho começa mais devagar e acelera (%.0f -> %.0f)" % [first_dive_speed, max_speed])
	_check(saw_dive_open, "na subida ela abre as asas freando (pose arrive)")
	_check(_boss.get_pose() == BossBat.POSE_HOVER, "de volta ao ar, as asas abrem (%s)" % _boss.get_pose())
	_check(_player.get_health().current_health < health_before, "o rasante acerta o herói parado")
	_check(lowest > FLOOR_Y - _boss.dive_floor_clearance - 12.0,
		"o rasante desce até perto do chão (tronco em y %.0f)" % lowest)
	_check(_state() == &"Hover" and _boss.global_position.y <= _boss.hover_y + 2.0,
		"depois do rasante ele volta a subir")
	await _frames(RECOVER_FRAMES)

	# 6. Sair da linha depois da trava escapa do rasante.
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	health_before = _player.get_health().current_health
	_go(&"Dive", {"land": false})
	var sight: Line2D = _boss.get_node("DiveSight") as Line2D
	await _frames(3)
	_check(sight.visible, "no aviso do rasante aparece a linha de mira")
	var sight_end: Vector2 = sight.to_global(sight.points[1])
	_check(sight_end.distance_to(_player.global_position) < 40.0, "a linha de mira aponta para o herói")
	await _frames(int((_boss.dive_telegraph_time - _boss.dive_lock_time) * 60.0) + 2)
	_check(sight.default_color == BossBat.DIVE_SIGHT_LOCK_COLOR, "no fim do aviso a mira trava (linha clara)")
	# Sair da linha já na trava (antes do mergulho) também escapa.
	_place_player(Vector2(560, FLOOR_Y))
	await _frames(int(_boss.dive_lock_time * 60.0) + 2)
	_check(not sight.visible, "mergulhando, a linha de mira some")
	health_before = _player.get_health().current_health
	await _frames(100)
	_check(_player.get_health().current_health == health_before, "sair da linha depois da trava escapa do rasante")
	_boss.contact_hitbox.active = false

	# 7. Pouso: depois de alguns rasantes ele pousa e leva tiro do chão.
	await _hover_at(Vector2(350, _boss.hover_y), Vector2(200, FLOOR_Y))
	_go(&"Dive", {"land": true})
	for i: int in 150:
		await _frames(1)
		if _state() == &"Landed":
			break
	_check(_boss.get_pose() == BossBat.POSE_LAND, "ao pousar ela assenta (pose land)")
	for i: int in 60:
		await _frames(1)
		if _boss.get_pose() == BossBat.POSE_LANDED:
			break
	_check(_state() == &"Landed", "o rasante de pouso termina no chão")
	_check(_boss.is_on_floor(), "pousado, ele encosta no chão (y %.0f)" % _boss.global_position.y)
	_check(_boss.get_pose() == BossBat.POSE_LANDED, "pousada, ela fica agachada (%s)" % _boss.get_pose())
	_place_player(Vector2(_boss.global_position.x - 120.0, FLOOR_Y))
	var boss_health: int = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(30)
	_check(_boss.health.current_health < boss_health, "pousado, o tiro do chão acerta")
	var saw_takeoff: bool = false
	for i: int in 150:
		await _frames(1)
		saw_takeoff = saw_takeoff or _boss.get_pose() == BossBat.POSE_TAKEOFF
		if _state() == &"Hover":
			break
	_check(saw_takeoff, "ela decola empurrando o chão (pose takeoff)")
	_check(_state() == &"Hover", "depois do pouso ele levanta voo")
	_check(_boss.velocity.y < 0.0, "decola com impulso para cima")
	_check(_count_dive_landings_reset(), "a contagem de rasantes até o pouso recomeça")

	# 8. Lá do degrau, o tiro reto acerta o Morcego pairando.
	await _hover_at(Vector2(300, _boss.hover_y), LEFT_STEP)
	_check(_player.is_on_floor(), "o herói fica em pé no degrau")
	boss_health = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(30)
	_check(_boss.health.current_health < boss_health, "do degrau, o tiro acerta o Morcego no ar")
	# ...e do chão, sem pular, o tiro passa por baixo.
	await _hover_at(Vector2(300, _boss.hover_y), Vector2(136, FLOOR_Y))
	boss_health = _boss.health.current_health
	await _tap(&"shoot")
	await _frames(30)
	_check(_boss.health.current_health == boss_health, "do chão, sem pular, o tiro passa por baixo")

	# 9. Furioso: o enxame solta 3 morceguinhos que perseguem o herói.
	_boss.health.current_health = _boss.health.max_health / 2
	_check(_boss.is_enraged(), "com metade da vida ele fica furioso")
	await _hover_at(Vector2(450, _boss.hover_y), Vector2(120, FLOOR_Y))
	_go(&"Swarm")
	await _frames(int(_boss.swarm_telegraph_time * 60.0) + 4)
	var minions: Array[Node] = get_tree().get_nodes_in_group(BossBat.MINION_GROUP)
	_check(minions.size() == 3, "o enxame solta 3 morceguinhos (%d)" % minions.size())
	var first: Node2D = minions[0] as Node2D
	var start_distance: float = first.global_position.distance_to(_player.global_position)
	await _frames(30)
	_check(first.global_position.distance_to(_player.global_position) < start_distance,
		"o morceguinho persegue o herói")
	# Um tiro derruba um morceguinho.
	for minion: Node in minions:
		(minion as Node2D).global_position = Vector2(400 + minions.find(minion) * 60, 120)
	var victim: Node2D = minions[0] as Node2D
	victim.set(&"speed", 0.0)
	victim.set(&"wobble_amplitude", 0.0)
	victim.global_position = _player.global_position + Vector2(80, -36)
	await _tap(&"shoot")
	await _frames(20)
	_check(not is_instance_valid(victim), "um tiro derruba o morceguinho")
	# Encostar estoura e dá dano.
	await _frames(RECOVER_FRAMES)
	var bomber: Node2D = minions[1] as Node2D
	health_before = _player.get_health().current_health
	bomber.global_position = _player.global_position + Vector2(0, -26)
	await _frames(5)
	_check(not is_instance_valid(bomber), "o morceguinho estoura ao encostar")
	_check(_player.get_health().current_health < health_before, "o estouro dá dano no herói")
	await _frames(RECOVER_FRAMES)

	# 10. Vitória: os morceguinhos estouram e a saída aparece.
	_check(_boss.count_minions() > 0, "ainda há morceguinho vivo antes da vitória")
	_place_player(Vector2(120, FLOOR_Y))
	_boss.emit_sonic_waves()
	_boss.health.take_damage(_boss.health.current_health, Vector2.ZERO)
	await _frames(5)
	_check(_boss.count_minions() == 0, "na derrota, os morceguinhos estouram junto")
	_check(get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP).is_empty(), "na derrota, as ondas somem")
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
	_check(GameState.is_boss_defeated(&"bat"), "o GameState marca o Morcego como derrotado")


## Tamanho na tela: em voo (pairando e no grito, de asas bem abertas) ela
## ocupa menos que MAX_SCREEN_HEIGHT_RATIO da altura da tela e
## MAX_SCREEN_WIDTH_RATIO da largura, e continua bem maior que o herói.
func _check_size() -> void:
	var sprite: AnimatedSprite2D = _boss.get_node("Visual/Sprite") as AnimatedSprite2D
	var screen: Vector2 = Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	for pose: StringName in [BossBat.POSE_HOVER, BossBat.POSE_SCREAM]:
		var used: Rect2i = sprite.sprite_frames.get_frame_texture(pose, 0).get_image().get_used_rect()
		_check(used.size.y < screen.y * MAX_SCREEN_HEIGHT_RATIO,
			"em voo (%s) ela tem %d px de altura, menos de %d%% da tela"
			% [pose, used.size.y, roundi(MAX_SCREEN_HEIGHT_RATIO * 100.0)])
		_check(used.size.x < screen.x * MAX_SCREEN_WIDTH_RATIO,
			"em voo (%s) ela tem %d px de largura, menos de %d%% da tela"
			% [pose, used.size.x, roundi(MAX_SCREEN_WIDTH_RATIO * 100.0)])
		var biggest: int = maxi(used.size.x, used.size.y)
		_check(biggest > HERO_HEIGHT * MIN_HERO_RATIO,
			"ela continua bem maior que o herói (%d px)" % biggest)


## Põe o Morcego pairando em `boss_point` e o herói em `player_point`, parados.
func _hover_at(boss_point: Vector2, player_point: Vector2) -> void:
	_go(&"Hover")
	_place_player(player_point)
	_boss.global_position = boss_point
	_boss.velocity = Vector2.ZERO
	var offset: float = _boss.hover_offset
	_boss.hover_offset = absf(boss_point.x - player_point.x)
	var hover_y: float = _boss.hover_y
	var bob: float = _boss.hover_bob_amplitude
	_boss.hover_y = boss_point.y
	_boss.hover_bob_amplitude = 0.0
	await _frames(20)
	_boss.global_position = boss_point
	_boss.hover_offset = offset
	_boss.hover_y = hover_y
	_boss.hover_bob_amplitude = bob
	_boss.face_target()


func _count_dive_landings_reset() -> bool:
	return _boss.dives_until_landing == _boss.dives_per_landing


func _go(state: StringName, data: Dictionary = {}) -> void:
	_boss.get_node("StateMachine").transition_to(state, data)


## Quantos brilhos de aviso (BossGlint) estão na cena agora.
func _count_glints() -> int:
	return _arena.get_children().filter(func(n: Node) -> bool: return n is BossGlint).size()


func _state() -> StringName:
	return _boss.get_node("StateMachine").current_state.name


func _wait_waves() -> void:
	for i: int in 100:
		await _frames(1)
		if _count_waves() > 0:
			return


func _count_waves() -> int:
	var count: int = 0
	for node: Node in _arena.get_children():
		if node is Projectile and node.scene_file_path.ends_with("sonic_wave.tscn"):
			count += 1
	return count


func _clear_waves() -> void:
	for node: Node in _arena.get_children():
		if node is Projectile:
			node.queue_free()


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
