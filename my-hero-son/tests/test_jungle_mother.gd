extends Node

## Teste automático da Planta-mãe (subchefe da Selva, na room_jungle_04):
##   godot --headless --path my-hero-son res://tests/test_jungle_mother.tscn
## Confere:
## - a luta começa ao entrar no meio da clareira (paredes de cipós fecham);
## - fechada ela não leva dano; abre depois do ataque e aí leva;
## - o cipó rasteiro machuca quem está no chão e não pega quem pula;
## - os cipós do alto caem na coluna onde caíram as folhas;
## - a chuva de sementes solta de 3 a 5 sementes;
## - furiosa, invoca cuspidoras com limite de vivas;
## - morrer na luta volta ao farol `clearing` (fora da luta);
## - a vitória abre a passagem, some com as cuspidoras e grava a marca;
## - voltando à sala, a luta não acontece de novo.

const ROOM_PATH: String = "res://levels/rooms/room_jungle_04.tscn"
const FLAG: StringName = &"subboss_jungle_mother"
const TEST_SAVE_PATH: String = "user://test_jungle_mother_save.json"
const FLOOR_Y: float = 272.0
## Onde o herói fica para ligar a luta e para os ataques (x).
const TRIGGER_X: float = 600.0
const HERO_X: float = 700.0
const INTRO_TIMEOUT: int = 240
const STATE_TIMEOUT: int = 600
const DEFEAT_TIMEOUT: int = 400
const SETTLE_FRAMES: int = 10
## Distância (px) da ponta do cipó em que o "jogador" pula.
const JUMP_TRIGGER_DISTANCE: float = 70.0
const JUMP_HOLD_FRAMES: int = 20
const PLAYER_LAYER_HITBOX: int = 8
const ENEMY_HURTBOX_MASK: int = 64

var _failures: int = 0
var _room: Room
var _player: Player
var _boss: BossJungleMother
var _machine: StateMachine
var _encounter: SubbossEncounter
var _hero_hits: int = 0


func _ready() -> void:
	GameState.save_path = TEST_SAVE_PATH
	GameState.delete_save()
	GameState.reset()
	await _run()
	Input.action_release(&"jump")
	GameState.delete_save()
	GameState.reset()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	await _open()
	await _test_start()
	await _test_shield()
	await _test_sweep()
	await _test_drop()
	await _test_seeds()
	await _test_summon()
	await _test_spitter_deaths()
	_test_respawn()
	await _test_victory()
	await _close()
	await _test_return()
	await _test_simultaneous_death()
	await _test_weapon_and_exit(&"shoot", 94.0)
	await _test_weapon_and_exit(&"melee", 32.0)


func _test_weapon_and_exit(action: StringName, distance: float) -> void:
	GameState.reset()
	await _open()
	_player.get_health().invulnerable = true
	# Deixa livres os pontos de broto em X 624 e 774.
	await _place(Vector2(540, FLOOR_Y))
	await _wait_state(BossMotherState.IDLE, INTRO_TIMEOUT)
	_boss.health.set_current(_boss.health.max_health / 2)
	_boss.summon_spitters()
	var flower := _find_spitter()
	if not is_instance_valid(flower):
		_check(false, "invocada ausente para %s" % action)
		await _close()
		return
	var point := flower.global_position
	await _place(point - Vector2(distance, 0))
	flower.health.set_current(1)
	for frame in 150:
		if flower.is_open():
			break
		await get_tree().physics_frame
	Input.action_press(action)
	await _physics_frames(14)
	Input.action_release(action)
	await _physics_frames(20)
	_check(not is_instance_valid(flower), "invocada derrotada com %s da Forma Base" % action)
	var other := _find_spitter()
	if is_instance_valid(other):
		var shot := _launch_spitter_seed(other)
		_check(is_instance_valid(shot) and not shot.is_burst(), "projétil no ar ao sair")
		await _close()
		_check(not is_instance_valid(shot), "remoção do projétil com a sala")
	else:
		_check(false, "faltou a segunda invocada para testar a saída")
		await _close()


func _test_start() -> void:
	_check(_boss != null, "a clareira tem a Planta-mãe")
	_check(_room.get_node_or_null("SoldierWalker1") == null and _room.get_node_or_null("SoldierWalker2") == null,
		"os soldados saíram da clareira")
	for gate: VineGate in _encounter.gates:
		_check(not gate.is_closed(), "%s aberta antes da luta" % gate.name)
	# farol na entrada, fora da luta
	var checkpoint: Checkpoint = _room.get_node("Checkpoint") as Checkpoint
	_check(checkpoint.entry_id == &"clearing", "farol `clearing` na clareira")
	_check(not _encounter.trigger_area.has_point(checkpoint.global_position)
		and checkpoint.global_position.x < _encounter.gates[0].global_position.x,
		"o farol fica fora da luta, antes da parede de cipós")
	await _place(checkpoint.global_position)
	await _physics_frames(SETTLE_FRAMES)
	_check(not _encounter.is_started(), "no farol a luta ainda não começa")
	await _place(Vector2(TRIGGER_X, FLOOR_Y))
	_check(_encounter.is_started(), "entrar no meio da clareira liga a luta")
	await _physics_frames(SETTLE_FRAMES * 3)
	for gate: VineGate in _encounter.gates:
		_check(gate.is_closed(), "%s fecha a saída" % gate.name)
	_check(await _wait_state(BossMotherState.IDLE, INTRO_TIMEOUT), "depois da apresentação a luta começa")


func _test_shield() -> void:
	_machine.transition_to(BossMotherState.IDLE)
	var before: int = _boss.health.current_health
	await _hit_core()
	_check(_boss.health.current_health == before, "fechada, o tiro no núcleo não faz dano")
	await _hit_at(_boss.global_position + Vector2(0.0, -20.0))
	_check(_boss.health.current_health == before, "o tronco nunca leva dano")
	_machine.transition_to(BossMotherState.SEEDS)
	_check(await _wait_state(BossMotherState.OPEN, STATE_TIMEOUT), "depois do ataque ela abre")
	await _physics_frames(int(_boss.half_open_time * 60.0) + 2)
	_check(_boss.is_exposed(), "aberta, o núcleo fica exposto")
	await _hit_core()
	_check(_boss.health.current_health < before, "aberta, o tiro no núcleo faz dano")
	_check(await _wait_state(BossMotherState.IDLE, STATE_TIMEOUT) and not _boss.is_exposed(),
		"depois da janela ela fecha de novo")
	_boss.health.set_current(_boss.health.max_health)
	_clear_projectiles()


func _test_sweep() -> void:
	# no chão: o cipó pega
	await _ready_hero()
	_machine.transition_to(BossMotherState.SWEEP)
	await _wait_state(BossMotherState.OPEN, STATE_TIMEOUT)
	_check(_hero_hits > 0, "cipó rasteiro machuca quem fica no chão")
	_machine.transition_to(BossMotherState.IDLE)
	# pulando na hora: não pega
	await _ready_hero()
	_machine.transition_to(BossMotherState.SWEEP)
	var sweep: MotherVineSweep = null
	var jumped: bool = false
	for frame: int in STATE_TIMEOUT:
		await get_tree().physics_frame
		if sweep == null:
			sweep = _find_projectile(MotherVineSweep) as MotherVineSweep
			continue
		if not is_instance_valid(sweep) or sweep.is_finished():
			break
		var gap: float = absf(sweep.get_tip_position().x - _player.global_position.x)
		if not jumped and gap < JUMP_TRIGGER_DISTANCE:
			jumped = true
			Input.action_press(&"jump")
			for i: int in JUMP_HOLD_FRAMES:
				await get_tree().physics_frame
			Input.action_release(&"jump")
	_check(jumped and _hero_hits == 0, "quem pula por cima do cipó rasteiro não apanha")
	_machine.transition_to(BossMotherState.IDLE)
	await _physics_frames(SETTLE_FRAMES)


func _test_drop() -> void:
	await _ready_hero()
	_machine.transition_to(BossMotherState.DROP)
	await get_tree().physics_frame
	var drops: Array[MotherVineDrop] = []
	for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
		if node is MotherVineDrop:
			drops.append(node as MotherVineDrop)
	_check(drops.size() >= 2 and drops.size() <= 3, "caem %d cipós do alto (2 ou 3)" % drops.size())
	var marked: Array[float] = []
	var on_hero: bool = false
	for drop: MotherVineDrop in drops:
		marked.append(drop.global_position.x)
		_check(drop.is_warning(), "cada cipó começa com a queda das folhas")
		on_hero = on_hero or absf(drop.global_position.x - _player.global_position.x) < 1.0
	_check(on_hero, "um cipó é marcado em cima do herói")
	var fell_on_mark: bool = true
	for frame: int in STATE_TIMEOUT:
		await get_tree().physics_frame
		var falling: int = 0
		for i: int in drops.size():
			var drop: MotherVineDrop = drops[i]
			if is_instance_valid(drop) and drop.hitbox.active:
				falling += 1
				fell_on_mark = fell_on_mark and absf(drop.hitbox.global_position.x - marked[i]) < 1.0
		if falling > 0 and _hero_hits > 0:
			break
	_check(fell_on_mark, "os cipós caem exatamente onde a marca avisou")
	_check(_hero_hits > 0, "o cipó do alto machuca quem fica na marca")
	_machine.transition_to(BossMotherState.IDLE)
	_clear_projectiles()
	await _physics_frames(SETTLE_FRAMES)


func _test_seeds() -> void:
	await _ready_hero()
	_player.get_health().invulnerable = true
	_machine.transition_to(BossMotherState.SEEDS)
	var most: int = 0
	for frame: int in STATE_TIMEOUT:
		await get_tree().physics_frame
		var count: int = 0
		for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
			if node is SpitterSeed:
				count += 1
		most = maxi(most, count)
		if _machine.current_state.name == BossMotherState.OPEN:
			break
	_check(most >= _boss.seed_count_min and most <= _boss.seed_count_max,
		"chuva de sementes: %d sementes no ar (3 a 5)" % most)
	_machine.transition_to(BossMotherState.IDLE)
	_clear_projectiles()


func _test_summon() -> void:
	_player.get_health().invulnerable = true
	_check(not _boss.wants_summon(), "com a vida cheia ela não invoca")
	_boss.health.set_current(_boss.health.max_health / 2)
	_check(_boss.is_enraged() and _boss.wants_summon(), "na metade da vida fica furiosa e quer invocar")
	_machine.transition_to(BossMotherState.IDLE)
	_check(await _wait_state(BossMotherState.SUMMON, STATE_TIMEOUT), "furiosa, o 1º ataque é invocar")
	await _wait_state(BossMotherState.OPEN, STATE_TIMEOUT)
	var born: int = _count_spitters()
	_check(born >= 1 and born <= _boss.max_spitters, "nasceram %d cuspidoras" % born)
	_boss.summon_spitters()
	_boss.summon_spitters()
	await get_tree().physics_frame
	_check(_count_spitters() <= _boss.max_spitters and _boss.get_spitter_count() <= _boss.max_spitters,
		"nunca mais que %d cuspidoras vivas" % _boss.max_spitters)
	_check(_boss.scaled_time(1.0) < 1.0, "furiosa, os ataques ficam mais rápidos")


## Mata uma invocada pela vida real e verifica a vaga após liberar o nó.
func _test_spitter_deaths() -> void:
	var spitter: JungleSpitter = _find_spitter()
	_check(is_instance_valid(spitter), "há cuspidora para matar durante a luta")
	if not is_instance_valid(spitter):
		return
	var before: int = _boss.get_spitter_count()
	spitter.health.take_damage(spitter.health.max_health, spitter.global_position)
	await _physics_frames(3)
	_check(not is_instance_valid(spitter), "cuspidora morta foi liberada")
	_check(_boss.get_spitter_count() == before - 1, "morte libera uma vaga de invocação")
	_boss.summon_spitters()
	spitter = _find_spitter()
	_check(is_instance_valid(spitter), "há cuspidora para testar semente no ar")
	if not is_instance_valid(spitter):
		return
	var shot: SpitterSeed = _launch_spitter_seed(spitter)
	_check(is_instance_valid(shot) and not shot.is_burst(), "cuspidora lançou semente no ar")
	spitter.health.take_damage(spitter.health.max_health, spitter.global_position)
	await _physics_frames(3)
	_check(not is_instance_valid(spitter), "cuspidora morre mesmo com semente no ar")
	_check(is_instance_valid(shot), "semente continua independente da cuspidora morta")
	_boss.summon_spitters()


func _find_spitter() -> JungleSpitter:
	for child: Node in _room.get_children():
		if child is JungleSpitter and not child.is_queued_for_deletion():
			return child as JungleSpitter
	return null


## Usa o lançamento real da cuspidora, sem depender do tempo da IA.
func _launch_spitter_seed(spitter: JungleSpitter) -> SpitterSeed:
	spitter._last_target = _player.global_position
	spitter._spit()
	for i: int in range(_room.get_child_count() - 1, -1, -1):
		var child: Node = _room.get_child(i)
		if child is SpitterSeed and not child.is_queued_for_deletion():
			return child as SpitterSeed
	return null


func _test_simultaneous_death() -> void:
	GameState.reset()
	await _open()
	_player.get_health().invulnerable = true
	await _place(Vector2(TRIGGER_X, FLOOR_Y))
	_check(await _wait_state(BossMotherState.IDLE, INTRO_TIMEOUT), "nova luta para mortes simultâneas")
	_boss.health.set_current(_boss.health.max_health / 2)
	_boss.summon_spitters()
	var spitter: JungleSpitter = _find_spitter()
	_check(is_instance_valid(spitter), "há invocada para mortes no mesmo quadro")
	if is_instance_valid(spitter):
		spitter.health.take_damage(spitter.health.max_health, spitter.global_position)
		_boss.health.take_damage(_boss.health.max_health, _boss.global_position)
		await _physics_frames(3)
		_check(not is_instance_valid(spitter) and _boss.get_spitter_count() == 0,
			"mortes no mesmo quadro limpam as invocadas")
	await _close()


func _test_respawn() -> void:
	var arrival: RoomArrival = _room.get_respawn_arrival()
	_check(arrival.scene_path == ROOM_PATH and arrival.entry_id == &"clearing",
		"morrer na luta volta ao farol da clareira")


func _test_victory() -> void:
	GameState.autosave_enabled = true
	_player.get_health().invulnerable = true
	_machine.transition_to(BossMotherState.IDLE)
	_boss.summon_spitters()
	var spitter: JungleSpitter = _find_spitter()
	_check(is_instance_valid(spitter), "vitória começa com cuspidora viva")
	var shot: SpitterSeed = null
	if is_instance_valid(spitter):
		shot = _launch_spitter_seed(spitter)
	_check(is_instance_valid(shot) and not shot.is_burst(), "vitória começa com semente no ar")
	_check(is_instance_valid(shot) and shot.is_in_group(Boss.PROJECTILE_GROUP)
		and not shot.has_meta(Boss.PROJECTILE_OWNER_META), "a invocada lança um projétil do grupo sem dono direto")
	_boss.health.set_current(1)
	_boss.health.take_damage(1, _boss.global_position)
	await _physics_frames(3)
	_check(not is_instance_valid(shot), "derrota da mãe remove sementes das invocadas")
	var gone: bool = false
	for frame: int in DEFEAT_TIMEOUT:
		await get_tree().physics_frame
		if not is_instance_valid(_boss):
			gone = true
			break
	_check(gone, "derrotada, ela explode e some")
	await _physics_frames(SETTLE_FRAMES * 4)
	_check(_count_spitters() == 0, "as cuspidoras dela somem junto")
	for gate: VineGate in _encounter.gates:
		_check(not gate.is_closed(), "%s abre na vitória" % gate.name)
	_check(GameState.has_flag(FLAG), "a vitória grava a marca %s" % FLAG)


func _test_return() -> void:
	GameState.reset()
	_check(GameState.load_game() and GameState.has_flag(FLAG), "save da Rainha persiste após recarregar")
	await _open()
	await _physics_frames(2)
	_check(not is_instance_valid(_boss) or _boss.is_queued_for_deletion(), "voltando, a Planta-mãe não está mais lá")
	await _place(Vector2(TRIGGER_X, FLOOR_Y))
	await _physics_frames(SETTLE_FRAMES)
	_check(not _encounter.is_started(), "voltando, a luta não começa de novo")
	for gate: VineGate in _encounter.gates:
		_check(not gate.is_closed(), "voltando, %s continua aberta" % gate.name)
	await _close()


# ---------------------------------------------------------------------------
# Apoio
# ---------------------------------------------------------------------------
func _open() -> void:
	_room = (load(ROOM_PATH) as PackedScene).instantiate() as Room
	add_child(_room)
	_player = _room.player
	_boss = _room.get_node_or_null("JungleMother") as BossJungleMother
	_machine = _boss.get_node("StateMachine") as StateMachine if _boss else null
	_encounter = _room.get_node("MotherEncounter") as SubbossEncounter
	_player.get_health().damaged.connect(func(_a: int, _p: Vector2) -> void: _hero_hits += 1)
	await _physics_frames(2)


func _close() -> void:
	_room.queue_free()
	await _physics_frames(2)


func _place(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	await _physics_frames(SETTLE_FRAMES)


## Herói parado no chão, com vida cheia, sem invencibilidade sobrando.
func _ready_hero() -> void:
	var health: HealthComponent = _player.get_health()
	health.invulnerable = false
	health.set_current(health.max_health)
	await _physics_frames(int(health.invincibility_time * 60.0) + 30)
	await _place(Vector2(HERO_X, FLOOR_Y))
	# enquanto o herói se arrumava, ela pode ter atacado sozinha: limpa tudo
	_machine.transition_to(BossMotherState.IDLE)
	_clear_projectiles()
	await get_tree().physics_frame
	_hero_hits = 0


func _wait_state(state: StringName, timeout: int) -> bool:
	for frame: int in timeout:
		if is_instance_valid(_boss) and _machine.current_state.name == state:
			return true
		await get_tree().physics_frame
	return false


func _hit_core() -> void:
	await _hit_at(_boss.to_world_point(_boss.core_offset))


## Um golpe do herói (1 de dano) por 2 quadros em `point`.
func _hit_at(point: Vector2) -> void:
	var hitbox := HitboxComponent.new()
	hitbox.collision_layer = PLAYER_LAYER_HITBOX
	hitbox.collision_mask = ENEMY_HURTBOX_MASK
	hitbox.damage = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(6, 6)
	shape.shape = rect
	hitbox.add_child(shape)
	hitbox.global_position = point
	_room.add_child(hitbox)
	await _physics_frames(3)
	hitbox.queue_free()
	await get_tree().physics_frame


func _find_projectile(type: Variant) -> Node:
	for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
		if is_instance_of(node, type):
			return node
	return null


func _clear_projectiles() -> void:
	for node: Node in get_tree().get_nodes_in_group(Boss.PROJECTILE_GROUP):
		node.queue_free()


func _count_spitters() -> int:
	var count: int = 0
	for child: Node in _room.get_children():
		if child is JungleSpitter and not child.is_queued_for_deletion():
			count += 1
	return count


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASSOU: " + label)
	else:
		_failures += 1
		print("FALHOU: " + label)
