class_name BossJungleMother
extends Boss

## Planta-mãe: subchefe da Selva, a "mãe" das plantas cuspidoras. Fica
## enraizada (não anda). O bulbo é um escudo: os tiros batem e soltam faísca
## (`HurtboxComponent.shielded`), como na cuspidora. Depois de cada ataque
## ela abre o bulbo e o núcleo fica exposto por `open_time`: é a hora de bater.
## Ataques: cipó rasteiro (pule), cipós do alto (saia das marcas no chão) e
## chuva de sementes. Furiosa: faz nascer cuspidoras (com limite) e fica
## mais rápida. Origem nos pés (raízes); a arte olha para a direita.
## Quem liga a luta é o SubbossEncounter da sala (preenche `target`).

enum Pose { CLOSED, ATTACK, OPEN }

## Quadros da faixa jungle_mother.png.
const FRAME_CLOSED: int = 0
const FRAME_ATTACK: int = 2
const FRAME_OPEN: int = 3
## Cor do brilho de aviso (a mesma do núcleo).
const GLINT_COLOR: Color = Color(1.0, 0.62, 0.3)
## Cor das folhas/faíscas quando uma cuspidora nasce.
const SPROUT_COLOR: Color = Color(0.45, 0.7, 0.45)
## Brilho do núcleo: pulsa entre estas escalas nesta velocidade (rad/s).
const GLOW_SCALE_MIN: float = 0.85
const GLOW_SCALE_MAX: float = 1.1
const GLOW_PULSE_SPEED: float = 9.0
## Deformação discreta do desenho, sem mexer na colisão nem na origem.
const MOTION_RESPONSE: float = 16.0
const BREATH_AMOUNT: float = 0.025
const ATTACK_SCALE: Vector2 = Vector2(1.045, 0.96)
const OPEN_SCALE: Vector2 = Vector2(0.985, 1.035)
const SEED_RECOIL: float = 0.035
const RECOIL_RECOVERY: float = 0.22

@export var vine_sweep_scene: PackedScene
@export var vine_drop_scene: PackedScene
@export var seed_scene: PackedScene
@export var spitter_scene: PackedScene
## Faísca quando um tiro bate no bulbo fechado ou no tronco.
@export var block_spark_scene: PackedScene

@export_group("Ritmo")
## Apresentação: treme e ruge antes de a luta começar (s).
@export var intro_time: float = 1.4
## Fechada entre um ataque e o próximo (s, dividido pela fúria).
@export var idle_time: float = 1.0
## Bulbo aberto depois de cada ataque: a janela para acertar o núcleo (s).
@export var open_time: float = 1.6
## Quadro do meio ao abrir e ao fechar (s).
@export var half_open_time: float = 0.12
## Ritmo (s) da respiração (troca entre os dois quadros).
@export var breath_time: float = 0.45
## O mesmo ataque no máximo tantas vezes seguidas.
@export var max_repeats: int = 1
## Núcleo (px, olhando para a direita, a partir dos pés).
@export var core_offset: Vector2 = Vector2(-5.0, -78.0)
## Até onde (px) vai a arena na frente dela (cipós e sementes ficam dentro).
@export var arena_reach: float = 470.0
## Tremor de tela (px) do rugido da apresentação e dos ataques.
@export var roar_shake_strength: float = 3.0
@export var attack_shake_strength: float = 1.5

@export_group("Cipó rasteiro")
## Aviso (s): treme e o chão brilha onde o cipó vai sair.
@export var sweep_warn_time: float = 0.7
## De onde o cipó sai (px, na frente dela, nos pés).
@export var sweep_origin: Vector2 = Vector2(40.0, 0.0)
@export var sweep_speed: float = 420.0
## Tempo (s) que ela espera o cipó terminar antes de abrir.
@export var sweep_recover_time: float = 0.35

@export_group("Cipós do alto")
## Quantos cipós caem (furiosa: +1).
@export var drop_count: int = 2
## Distância mínima (px) entre dois cipós.
@export var drop_spacing: float = 88.0
## Cipós não caem a menos disto (px) dela.
@export var drop_min_distance: float = 80.0
## Altura (px) de onde o cipó cai, acima do chão (o teto da clareira).
@export var drop_height: float = 240.0
## Aviso (s): marca no chão antes de o cipó cair.
@export var drop_warn_time: float = 0.9

@export_group("Sementes")
@export var seed_count_min: int = 3
@export var seed_count_max: int = 5
## Distância (px) entre as sementes no chão, em volta do herói.
@export var seed_spread: float = 56.0
## De onde saem as sementes (px, olhando para a direita, a partir dos pés).
@export var seed_mouth: Vector2 = Vector2(20.0, -84.0)
@export var seed_gravity: float = 640.0
## Tempo de voo (s) de cada semente (todas caem quase juntas).
@export var seed_flight_time: float = 1.0
## Intervalo (s) entre uma semente e a próxima.
@export var seed_interval: float = 0.09
## Aviso (s): o núcleo brilha pela fresta antes de cuspir.
@export var seeds_warn_time: float = 0.5

@export_group("Furiosa")
## Máximo de cuspidoras vivas ao mesmo tempo.
@export var max_spitters: int = 2
## Quantas nascem de uma vez (no máximo).
@export var spitters_per_summon: int = 2
## Onde as cuspidoras nascem (px na frente dela, no chão).
@export var spitter_spawn_distances: Array[float] = [170.0, 320.0]
## Não nasce cuspidora a menos disto (px) do herói nem de outra cuspidora.
@export var spawn_clearance: float = 32.0
## Invoca de novo a cada tantos ataques (furiosa e com vaga).
@export var summon_every: int = 3
## Aviso (s) antes de as cuspidoras brotarem.
@export var summon_warn_time: float = 0.8

## Ataques desde a última invocação (o estado Idle usa).
var attacks_since_summon: int = 0

var _pose: Pose = Pose.CLOSED
var _breath_phase: float = 0.0
var _seed_recoil: float = 0.0
var _glow_time: float = 0.0
var _spitter_ids: Array[int] = []
var _summoned_once: bool = false

@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var shell: HurtboxComponent = $Shell
@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _glow: Sprite2D = $Visual/Glow
@onready var _glow_base: Vector2 = _glow.position
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	setup_body_hitbox(contact_hitbox)
	flash_target = _sprite
	shake_target = _visual
	for child: Node in _state_machine.get_children():
		var state: BossMotherState = child as BossMotherState
		if state:
			state.boss = self
	hurtbox.hit_blocked.connect(_on_hit_blocked)
	shell.hit_blocked.connect(_on_hit_blocked)
	set_facing(facing)
	set_exposed(false)
	set_pose(Pose.CLOSED)
	_state_label.visible = show_state_label
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()


func _process(delta: float) -> void:
	super(delta)
	_update_plant_motion(delta)
	if _glow.visible:
		_glow_time += delta
		var pulse: float = (sin(_glow_time * GLOW_PULSE_SPEED) + 1.0) * 0.5
		_glow.scale = Vector2.ONE * lerpf(GLOW_SCALE_MIN, GLOW_SCALE_MAX, pulse)


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	# IDs não mantêm referências a nós que já foram liberados.
	_spitter_ids = _spitter_ids.filter(func(id: int) -> bool: return is_instance_id_valid(id))


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction


func set_pose(pose: Pose) -> void:
	_pose = pose
	_apply_frame()


## Núcleo exposto (leva dano) ou fechado (escudo, faísca).
func set_exposed(on: bool) -> void:
	hurtbox.shielded = not on
	set_glow(on)


func is_exposed() -> bool:
	return not hurtbox.shielded


func set_glow(on: bool) -> void:
	_glow.visible = on
	_glow_time = 0.0


## Aviso de ataque: pose de ataque, tremida e brilho no núcleo.
func telegraph(duration: float) -> void:
	set_pose(Pose.ATTACK)
	shake(1.5, duration)
	spawn_glint(core_offset, GLINT_COLOR)


## Tempo dividido pela fúria (furiosa = ataques mais rápidos).
func scaled_time(time: float) -> float:
	return time / get_speed_multiplier()


## Lança o cipó rasteiro na direção para onde ela olha.
func spawn_vine_sweep() -> MotherVineSweep:
	var sweep: MotherVineSweep = vine_sweep_scene.instantiate() as MotherVineSweep
	sweep.direction = facing
	sweep.speed = sweep_speed * get_speed_multiplier()
	sweep.length = arena_reach - sweep_origin.x
	sweep.global_position = to_world_point(sweep_origin)
	add_projectile(sweep)
	return sweep


## Pontos (x no mundo) onde os cipós do alto vão cair: um em cima do herói e
## os outros espalhados, todos dentro da arena e longe dela.
func pick_drop_points() -> Array[float]:
	var count: int = drop_count + (1 if is_enraged() else 0)
	var near: float = drop_min_distance
	var far: float = arena_reach
	var points: Array[float] = []
	var hero_x: float = target.global_position.x if target else global_position.x + facing * far * 0.5
	var hero_distance: float = clampf((hero_x - global_position.x) * facing, near, far)
	points.append(hero_distance)
	var tries: int = 0
	while points.size() < count and tries < 40:
		tries += 1
		var candidate: float = randf_range(near, far)
		var ok: bool = true
		for p: float in points:
			if absf(p - candidate) < drop_spacing:
				ok = false
				break
		if ok:
			points.append(candidate)
	var result: Array[float] = []
	for d: float in points:
		result.append(global_position.x + d * facing)
	return result


func spawn_vine_drop(world_x: float) -> MotherVineDrop:
	var drop: MotherVineDrop = vine_drop_scene.instantiate() as MotherVineDrop
	drop.height = drop_height
	drop.warn_time = scaled_time(drop_warn_time)
	drop.global_position = Vector2(world_x, global_position.y)
	add_projectile(drop)
	return drop


## Pontos (x no mundo) onde as sementes vão cair, em leque em volta do herói.
func pick_seed_targets() -> Array[float]:
	var count: int = randi_range(seed_count_min, seed_count_max)
	var hero_x: float = target.global_position.x if target else global_position.x + facing * arena_reach * 0.5
	var near: float = global_position.x + facing * drop_min_distance
	var far: float = global_position.x + facing * arena_reach
	var low: float = minf(near, far)
	var high: float = maxf(near, far)
	var start: float = hero_x - seed_spread * (count - 1) * 0.5
	var result: Array[float] = []
	for i: int in count:
		result.append(clampf(start + seed_spread * i + randf_range(-8.0, 8.0), low, high))
	return result


## Cospe uma semente-granada que cai em `world_x` (no chão dela).
func spawn_seed(world_x: float) -> SpitterSeed:
	var shot: SpitterSeed = seed_scene.instantiate() as SpitterSeed
	var from: Vector2 = to_world_point(seed_mouth)
	var to: Vector2 = Vector2(world_x, global_position.y)
	var time: float = seed_flight_time
	shot.fall_gravity = seed_gravity
	shot.velocity = Vector2((to.x - from.x) / time, (to.y - from.y) / time - 0.5 * seed_gravity * time)
	shot.global_position = from
	add_projectile(shot)
	_seed_recoil = SEED_RECOIL
	return shot


## Furiosa, com vaga e na hora de invocar de novo?
func wants_summon() -> bool:
	if health.is_dead() or not is_enraged() or spitter_scene == null or get_spitter_count() >= max_spitters:
		return false
	return not _summoned_once or attacks_since_summon >= summon_every


## Faz brotar cuspidoras (até o limite de vivas). Devolve quantas nasceram.
func summon_spitters() -> int:
	if health.is_dead():
		return 0
	_summoned_once = true
	attacks_since_summon = 0
	var born: int = 0
	for distance: float in spitter_spawn_distances:
		if born >= spitters_per_summon or get_spitter_count() >= max_spitters:
			break
		var point: Vector2 = to_world_point(Vector2(distance, 0.0))
		if _is_spot_taken(point):
			continue
		var spitter: JungleSpitter = spitter_scene.instantiate() as JungleSpitter
		spitter.global_position = point
		get_parent().add_child(spitter)
		spitter.seed_group = PROJECTILE_GROUP
		_spitter_ids.append(spitter.get_instance_id())
		spawn_sparks(point + Vector2(0.0, -4.0), Vector2.UP, SPROUT_COLOR, 14)
		born += 1
	return born


func get_spitter_count() -> int:
	var alive: int = 0
	for id: int in _spitter_ids:
		var s: JungleSpitter = instance_from_id(id) as JungleSpitter if is_instance_id_valid(id) else null
		if is_instance_valid(s) and not s.is_queued_for_deletion() and not s.health.is_dead():
			alive += 1
	return alive


## As cuspidoras dela morrem junto (com um estouro).
func clear_spitters() -> void:
	for id: int in _spitter_ids:
		var s: JungleSpitter = instance_from_id(id) as JungleSpitter if is_instance_id_valid(id) else null
		if is_instance_valid(s) and not s.is_queued_for_deletion():
			_spawn_explosion.call_deferred(s.global_position + Vector2(0.0, -24.0), defeat_explosion_radius)
			s.queue_free()
	_spitter_ids.clear()


func _is_spot_taken(point: Vector2) -> bool:
	# não nasce em cima do herói
	if target and absf(target.global_position.x - point.x) < spawn_clearance:
		return true
	for id: int in _spitter_ids:
		var s: JungleSpitter = instance_from_id(id) as JungleSpitter if is_instance_id_valid(id) else null
		if is_instance_valid(s) and not s.is_queued_for_deletion() and absf(s.global_position.x - point.x) < spawn_clearance:
			return true
	return false


## Respiração contínua e recuperação elástica, com pivô nos pés.
## O brilho acompanha o desenho; a lógica da luta permanece independente.
func _update_plant_motion(delta: float) -> void:
	_breath_phase = fposmod(_breath_phase + delta * PI / maxf(breath_time, 0.01), TAU)
	_seed_recoil = move_toward(_seed_recoil, 0.0, SEED_RECOIL * delta / RECOIL_RECOVERY)
	var breath: float = sin(_breath_phase) * BREATH_AMOUNT
	var desired: Vector2 = Vector2.ONE
	match _pose:
		Pose.ATTACK:
			desired = ATTACK_SCALE
		Pose.OPEN:
			desired = OPEN_SCALE
	if health.is_dead():
		breath = 0.0
		desired = Vector2.ONE
	desired += Vector2(-breath * 0.5 + _seed_recoil, breath - _seed_recoil)
	var weight: float = 1.0 - exp(-MOTION_RESPONSE * delta)
	_sprite.scale = _sprite.scale.lerp(desired, weight)
	_glow.position = _glow_base * _sprite.scale


func _apply_frame() -> void:
	match _pose:
		Pose.CLOSED:
			_sprite.frame = FRAME_CLOSED
		Pose.ATTACK:
			_sprite.frame = FRAME_ATTACK
		Pose.OPEN:
			_sprite.frame = FRAME_OPEN


func _on_hit_blocked(hitbox: HitboxComponent) -> void:
	if block_spark_scene == null:
		return
	var spark: Node2D = block_spark_scene.instantiate() as Node2D
	spark.global_position = hitbox.global_position
	get_parent().add_child.call_deferred(spark)


func _on_died() -> void:
	_state_machine.transition_to(BossMotherState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
