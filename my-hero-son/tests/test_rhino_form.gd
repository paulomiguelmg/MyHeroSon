extends Node

## Teste automático da Forma Rinoceronte (roda sem tela):
##   godot --headless --path my-hero-son res://tests/test_rhino_form.tscn
## Confere: o chefe Rinoceronte libera a Forma; ela é maior e mais pesada
## que a base; a troca é negada num túnel baixo; poses existem; broca no
## lugar do tiro normal (lenta, até 2 na tela, dano 2, atravessa inimigos,
## quebra bloco rachado; carga máxima maior); investida com o chifre
## (dano, empurra inimigo, para na parede com tremor, quebra bloco rachado);
## o vento não empurra a Forma pesada; os cofres da mina abrem com ela.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const WALKER_SCENE: PackedScene = preload("res://entities/enemies/soldier_walker/soldier_walker.tscn")
const BLOCK_SCENE: PackedScene = preload("res://levels/props/breakable_block.tscn")
const WIND_SCENE: PackedScene = preload("res://levels/props/wind_zone.tscn")
const BOSS_SCENE: PackedScene = preload("res://entities/bosses/rhino/boss_rhino.tscn")
const BASE_FORM: FormData = preload("res://data/forms/base_form.tres")
const RHINO_FORM: FormData = preload("res://data/forms/rhino_form.tres")
const MINE_02: String = "res://levels/rooms/room_mine_02.tscn"
const MINE_04: String = "res://levels/rooms/room_mine_04.tscn"
const FLOOR_Y: float = 300.0
## Chão comprido com paredes nas pontas e um túnel baixo à direita
## (54 px de altura: a base cabe, o Rinoceronte não).
const TUNNEL_X: float = 1100.0
const BLOCKS: Array[Rect2] = [
	Rect2(-400, 300, 1800, 40),
	Rect2(-440, -600, 40, 1240),
	Rect2(1400, -600, 40, 1240),
	Rect2(1000, -200, 220, 446),
]
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"dash", &"shoot", &"melee", &"special"]
const REQUIRED_ANIMATIONS: Array[StringName] = [&"idle", &"run", &"jump", &"fall", &"dash",
	&"wall_slide", &"wall_jump", &"hurt", &"charge", &"shoot", &"shoot_air", &"shoot_run", &"shoot_wall",
	&"punch_1", &"punch_2", &"punch_3", &"punch_air"]
## A Forma tem de ser visivelmente maior que o Miguel base (altura e largura
## do desenho parado), mas não um gigante.
const MIN_SIZE_RATIO: float = 1.15
const MAX_HEIGHT_RATIO: float = 1.45

var _failures: int = 0
var _player: Player
var _buster: BusterComponent
var _shakes: int = 0


func _ready() -> void:
	var layout := GreyboxLayout.new()
	layout.blocks = BLOCKS
	add_child(layout)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100, FLOOR_Y)
	add_child(_player)
	_buster = _player.get_node("Buster") as BusterComponent
	EventBus.screen_shake_requested.connect(func(_s: float, _d: float) -> void: _shakes += 1)
	await _frames(10)
	await _run()
	print("RESULTADO: %s" % ("TUDO PASSOU" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var forms: FormComponent = _player.get_form_component()

	# 1. O chefe libera a Forma; ela está na lista do herói; poses e números.
	var boss: Boss = BOSS_SCENE.instantiate() as Boss
	_check(boss.reward_form == RHINO_FORM, "o chefe Rinoceronte libera a Forma Rinoceronte (reward_form)")
	boss.free()
	_check(forms.forms.has(RHINO_FORM), "a Forma Rinoceronte está na lista de Formas do herói")
	_check(RHINO_FORM.sprite_frames.resource_path.ends_with("rhino_form_frames.tres"),
		"o SpriteFrames da Forma é o rhino_form_frames (não o do chefe)")
	for animation: StringName in REQUIRED_ANIMATIONS:
		_check(RHINO_FORM.sprite_frames.has_animation(animation), "a Forma Rinoceronte tem a pose %s" % animation)
	_check(RHINO_FORM.body_size.x > BASE_FORM.body_size.x and RHINO_FORM.body_size.y > BASE_FORM.body_size.y,
		"a colisão é maior que a da base (%s x %s)" % [RHINO_FORM.body_size, BASE_FORM.body_size])
	_check(RHINO_FORM.run_speed < BASE_FORM.run_speed, "corre mais devagar que a base")
	_check(_jump_height(RHINO_FORM) < _jump_height(BASE_FORM),
		"pula mais baixo que a base (%.0f px x %.0f px)" % [_jump_height(RHINO_FORM), _jump_height(BASE_FORM)])
	_check(RHINO_FORM.gravity > BASE_FORM.gravity, "é mais pesada (gravidade maior)")
	_check(RHINO_FORM.max_air_dashes == 0, "não tem dash no ar")
	_check(RHINO_FORM.abilities.has(&"break_blocks") and RHINO_FORM.abilities.has(&"heavy"),
		"tem as tags break_blocks e heavy")
	_check(RHINO_FORM.special_hint != "", "a pausa mostra o especial (%s)" % RHINO_FORM.special_hint)
	_check_art_size()

	# 2. Troca negada num túnel baixo (a base cabe, o Rinoceronte não).
	await _place(Vector2(TUNNEL_X + 110.0, FLOOR_Y))
	_check(_player.is_on_floor() and _player.form == BASE_FORM, "a base cabe no túnel baixo")
	var denied: Array[int] = [0]
	var on_denied: Callable = func(_form: FormData) -> void: denied[0] += 1
	forms.form_change_denied.connect(on_denied)
	_check(not forms.switch_to(RHINO_FORM), "no túnel baixo a troca para o Rinoceronte é negada")
	_check(denied[0] == 1 and _player.form == BASE_FORM, "a troca negada avisa e o herói continua na base")
	forms.form_change_denied.disconnect(on_denied)
	await _place(Vector2(100, FLOOR_Y))
	_check(forms.switch_to(RHINO_FORM), "fora do túnel a troca funciona")
	await _frames(5)
	var shape: RectangleShape2D = (_player.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	_check(shape.size == RHINO_FORM.body_size, "a colisão do herói vira %s" % RHINO_FORM.body_size)

	# 3. Broca: tiro lento, até 2 na tela, dano 2.
	await _place(Vector2(100, FLOOR_Y))
	for i: int in 3:
		await _tap(&"shoot")
		await _frames(roundi(RHINO_FORM.buster.fire_cooldown * 60.0) + 1)
	var drills: Array[Node] = _drills()
	_check(drills.size() == RHINO_FORM.buster.max_small_shots,
		"no máximo %d brocas na tela (%d)" % [RHINO_FORM.buster.max_small_shots, drills.size()])
	_check(not drills.is_empty() and (drills[0] as Projectile).speed < 300.0,
		"a broca é lenta (%.0f px/s)" % ((drills[0] as Projectile).speed if not drills.is_empty() else 0.0))
	await _frames(90)
	await _place(Vector2(100, FLOOR_Y))
	var first: SoldierWalker = _spawn_walker(240.0)
	var second: SoldierWalker = _spawn_walker(290.0)
	await _frames(2)
	var before: Array[int] = [first.health.current_health, second.health.current_health]
	await _tap(&"shoot")
	await _frames(70)
	_check(before[0] - first.health.current_health == RHINO_FORM.buster.shot_damage[0],
		"a broca tira %d de vida" % RHINO_FORM.buster.shot_damage[0])
	_check(second.health.current_health < before[1], "a broca atravessa e acerta o segundo inimigo da fila")
	_free_walkers()
	_check(RHINO_FORM.buster.shot_damage[2] >= 5, "a broca grande (carga máxima) tira %d" % RHINO_FORM.buster.shot_damage[2])

	# 4. A broca quebra bloco rachado.
	await _place(Vector2(100, FLOOR_Y))
	var block: BreakableBlock = _spawn_block(260.0, &"")
	await _frames(2)
	await _tap(&"shoot")
	await _frames(70)
	_check(not is_instance_valid(block), "a broca quebra o bloco rachado")

	# 5. Investida: estado próprio, rápida, intocável, para depois do tempo.
	await _place(Vector2(100, FLOOR_Y))
	var start_x: float = _player.global_position.x
	await _tap(&"special")
	_check(_player.get_state_name() == &"Charge", "o especial no chão começa a investida")
	_check(absf(_player.velocity.x) >= RHINO_FORM.charge_speed - 1.0, "a investida dispara para a frente")
	_check(_player.get_health().invulnerable, "na investida o herói é intocável")
	var sprite: AnimatedSprite2D = _player.get_node("Sprite") as AnimatedSprite2D
	_check(sprite.animation == &"charge", "a investida tem pose própria (%s)" % sprite.animation)
	await _frames(roundi(RHINO_FORM.charge_duration * 60.0) + 4)
	_check(_player.get_state_name() != &"Charge", "a investida acaba sozinha")
	_check(not _player.get_health().invulnerable, "depois da investida o herói volta a levar dano")
	var distance: float = _player.global_position.x - start_x
	_check(distance > RHINO_FORM.run_speed * RHINO_FORM.charge_duration * 1.8,
		"a investida anda bem mais que correr (%.0f px)" % distance)
	# Sem investida no ar.
	await _place(Vector2(100, FLOOR_Y))
	_player.global_position.y = FLOOR_Y - 150.0
	await _frames(2)
	await _tap(&"special")
	_check(_player.get_state_name() != &"Charge", "no ar não há investida")
	await _wait_ground()

	# 6. A investida acerta e empurra um inimigo comum.
	await _place(Vector2(100, FLOOR_Y))
	var walker: SoldierWalker = _spawn_walker(200.0)
	walker.walk_speed = 0.0
	await _frames(5)
	# Vida extra para ele não morrer com a investida (e dar para medir o empurrão).
	walker.health.max_health = 20
	walker.health.set_current(20)
	var walker_x: float = walker.global_position.x
	var walker_hp: int = walker.health.current_health
	await _tap(&"special")
	await _frames(20)
	var pushed: float = walker.global_position.x - walker_x if is_instance_valid(walker) else 999.0
	_check(not is_instance_valid(walker) or walker_hp - walker.health.current_health == RHINO_FORM.charge_damage,
		"a investida tira %d de vida" % RHINO_FORM.charge_damage)
	_check(pushed > 25.0, "a investida empurra o inimigo para trás (%.0f px)" % pushed)
	_check(_player.get_health().current_health == _player.get_health().max_health,
		"o herói não leva dano ao bater no inimigo na investida")
	_free_walkers()
	await _wait_charge_cooldown()

	# 7. Bater na parede para a investida com tremor.
	await _place(Vector2(1300, FLOOR_Y))
	var shakes_before: int = _shakes
	await _tap(&"special")
	await _frames(20)
	_check(_player.get_state_name() != &"Charge", "a investida para ao bater na parede")
	_check(_shakes > shakes_before, "bater na parede treme a tela")
	_check(_player.global_position.x > 1300.0 and _player.global_position.x < 1400.0, "o herói fica encostado na parede")
	await _wait_charge_cooldown()

	# 8. A investida quebra bloco rachado.
	await _place(Vector2(100, FLOOR_Y))
	block = _spawn_block(200.0, &"")
	await _frames(2)
	await _tap(&"special")
	await _frames(30)
	_check(not is_instance_valid(block), "a investida quebra o bloco rachado")
	await _wait_charge_cooldown()
	# A Forma base com dash não quebra.
	_check(forms.switch_to(BASE_FORM), "volta para a base")
	await _place(Vector2(100, FLOOR_Y))
	block = _spawn_block(200.0, &"")
	await _frames(2)
	await _tap(&"dash")
	await _frames(40)
	_check(is_instance_valid(block), "a base (sem a tag) não quebra o bloco no dash")
	if is_instance_valid(block):
		block.queue_free()
	_check(forms.switch_to(RHINO_FORM), "troca para o Rinoceronte de novo")

	# 9. Vento: empurra a base, quase não mexe no Rinoceronte (tag heavy).
	var wind: WindZone = WIND_SCENE.instantiate() as WindZone
	wind.position = Vector2(300, 0)
	wind.size = Vector2(500, 300)
	wind.force = -120.0
	wind.gust_time = 100.0
	wind.calm_time = 0.1
	wind.ramp_time = 0.01
	wind.start_offset = 0.5
	add_child(wind)
	var rhino_drift: float = await _drift_in_wind(Vector2(550, FLOOR_Y))
	_check(forms.switch_to(BASE_FORM), "volta para a base")
	var base_drift: float = await _drift_in_wind(Vector2(550, FLOOR_Y))
	_check(base_drift > 30.0, "o vento empurra a Forma base (%.0f px)" % base_drift)
	_check(rhino_drift < 2.0, "o vento não empurra a Forma Rinoceronte (%.1f px)" % rhino_drift)
	wind.queue_free()
	await _frames(2)

	# 10. Cofres da mina: abrem com a investida (02) e com a broca (04).
	# A arena do teste sai antes, para não se misturar com a sala.
	for child: Node in get_children():
		child.queue_free()
	await _frames(2)
	await _test_vault(MINE_02, &"mine_02_vault", false)
	await _test_vault(MINE_04, &"mine_04_vault", true)


## Altura do pulo cheio da Forma (px).
func _jump_height(form: FormData) -> float:
	return form.jump_velocity * form.jump_velocity / (2.0 * form.gravity)


## Desenho parado do Rinoceronte x Miguel base: maior, mas não gigante.
func _check_art_size() -> void:
	var rhino: Rect2i = _opaque_rect(RHINO_FORM.sprite_frames.get_frame_texture(&"idle", 0))
	var base: Rect2i = _opaque_rect(BASE_FORM.sprite_frames.get_frame_texture(&"idle", 0))
	var rhino_size := Vector2(rhino.size) / RHINO_FORM.sprite_density
	var base_size := Vector2(base.size) / BASE_FORM.sprite_density
	var height_ratio: float = rhino_size.y / base_size.y
	var width_ratio: float = rhino_size.x / base_size.x
	_check(height_ratio >= MIN_SIZE_RATIO and height_ratio <= MAX_HEIGHT_RATIO,
		"o Rinoceronte é mais alto que o Miguel base (%.2fx)" % height_ratio)
	_check(width_ratio >= MIN_SIZE_RATIO, "e bem mais largo, um brutamontes (%.2fx)" % width_ratio)
	# Pés na última linha (mesma origem das outras Formas).
	var image: Image = _frame_image(RHINO_FORM.sprite_frames.get_frame_texture(&"idle", 0))
	_check(rhino.end.y == image.get_height() / 2 + 32, "os pés ficam na linha da origem (%d)" % rhino.end.y)


func _opaque_rect(texture: Texture2D) -> Rect2i:
	return _frame_image(texture).get_used_rect()


func _frame_image(texture: Texture2D) -> Image:
	var atlas: AtlasTexture = texture as AtlasTexture
	var full: Image = atlas.atlas.get_image()
	if full.is_compressed():
		full.decompress()
	return full.get_region(Rect2i(atlas.region))


## Fica parado 60 quadros dentro do vento e devolve quanto andou.
func _drift_in_wind(pos: Vector2) -> float:
	await _place(pos)
	var start: float = _player.global_position.x
	await _frames(60)
	return absf(_player.global_position.x - start)


## Abre a sala da mina, fica ao lado da rocha rachada do cofre e quebra
## (com a broca se `drill`, senão com a investida). Confere a marca.
func _test_vault(path: String, flag: StringName, drill: bool) -> void:
	var room: Room = (load(path) as PackedScene).instantiate() as Room
	add_child(room)
	await _frames(2)
	var player: Player = room.player
	for child: Node in room.get_children():
		if child is SoldierWalker or child is MineMiner or child is MineDigger:
			child.queue_free()
	player.get_health().invulnerable = true
	var block: BreakableBlock = null
	for node: Node in room.find_children("*", "BreakableBlock", true, false):
		if (node as BreakableBlock).persist_id == flag:
			block = node as BreakableBlock
	_check(block != null, "%s tem a rocha rachada do cofre (%s)" % [path.get_file(), flag])
	if block == null:
		room.queue_free()
		return
	# O cofre da 02 fica à direita da rocha; o da 04, à esquerda.
	var side: int = 1 if drill else -1
	var floor_y: float = block.position.y + block.block_size.y
	var x: float = block.position.x + (block.block_size.x + 16.0 if drill else -14.0)
	for action: StringName in ACTIONS:
		Input.action_release(action)
	player.global_position = Vector2(x, floor_y)
	player.velocity = Vector2.ZERO
	await _frames(5)
	_check(player.get_form_component().switch_to(RHINO_FORM), "%s: troca para o Rinoceronte" % path.get_file())
	player.set_facing(-side)
	await _frames(20)
	_check(player.is_on_floor(), "%s: o herói fica de pé ao lado da rocha (%s)" % [path.get_file(), player.global_position])
	await _tap(&"shoot" if drill else &"special")
	await _frames(60)
	_check(not is_instance_valid(block), "%s: a %s abre o cofre" % [path.get_file(), "broca" if drill else "investida"])
	_check(GameState.has_flag(flag), "%s: o GameState grava a rocha quebrada (%s)" % [path.get_file(), flag])
	room.queue_free()
	await _frames(2)


func _wait_charge_cooldown() -> void:
	await _frames(roundi(RHINO_FORM.charge_cooldown * 60.0) + 2)


func _drills() -> Array[Node]:
	var found: Array[Node] = []
	for node: Node in get_children():
		if node is DrillShot and not node.is_queued_for_deletion():
			found.append(node)
	return found


func _free_walkers() -> void:
	for node: Node in get_children():
		if node is SoldierWalker:
			node.queue_free()


func _spawn_walker(x: float) -> SoldierWalker:
	var walker: SoldierWalker = WALKER_SCENE.instantiate() as SoldierWalker
	walker.position = Vector2(x, FLOOR_Y)
	add_child(walker)
	return walker


func _spawn_block(x: float, persist: StringName) -> BreakableBlock:
	var block: BreakableBlock = BLOCK_SCENE.instantiate() as BreakableBlock
	block.block_size = Vector2(16, 96)
	block.persist_id = persist
	block.position = Vector2(x, FLOOR_Y - 96.0)
	add_child(block)
	return block


func _place(position: Vector2) -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for node: Node in get_children():
		if node is Projectile:
			node.queue_free()
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	await _frames(30)


func _wait_ground() -> void:
	for i: int in 300:
		if _player.is_on_floor():
			return
		await _frames(1)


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
