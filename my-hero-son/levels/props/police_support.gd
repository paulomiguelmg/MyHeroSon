class_name PoliceSupport
extends Node2D

## Apoio dos policiais salvos na arena da dupla (Central da Polícia).
## Entram na luta todos os policiais com a marca de salvo no GameState
## (`rescued_hostage_count`, inclusive de visitas anteriores), um em cada
## `spots` (atrás das grades ao fundo), a cada tentativa da luta:
## - com 1 ou mais: de tempos em tempos um policial joga uma cura
##   (HealthDrop) em arco perto do herói; mais policiais = mais curas
##   (`drop_interval / quantidade`);
## - com `guard_break_min_officers` (3) ou mais: a cada
##   `guard_break_interval` um policial atira no porco e abre a guarda dele
##   por `guard_break_time` (`BossSamuraiPig.break_guard`). É só um atalho:
##   a luta é vencível sem reféns.
## Os policiais não machucam ninguém e não são alvo (sem hitbox nem hurtbox).
## Depois da vitória ficam comemorando (pulinhos). Placeholder por código.

## Um policial jogou uma cura.
signal drop_thrown(drop: HealthDrop)
## Um policial atirou e abriu a guarda do porco.
signal guard_broken

const SHOT_SOUND: StringName = &"shoot_small"
const TRACER_COLOR: Color = Color(1.0, 0.9, 0.45)
## Altura (px acima dos pés) da mão do policial (de onde sai a cura e o tiro).
const HAND_HEIGHT: float = 24.0
## Altura (px acima dos pés) do peito do porco, alvo do tiro.
const PIG_CHEST_HEIGHT: float = 56.0

## Arena da luta (vitória, herói, chefes).
@export var arena: BossArena
## O porco, alvo do tiro que abre a guarda.
@export var pig: BossSamuraiPig
## Onde cada policial salvo fica (atrás das grades ao fundo). Um por refém.
@export var spots: Array[Marker2D] = []
@export var drop_scene: PackedScene = preload("res://levels/props/health_drop.tscn")
## Tempo (s) entre curas com 1 policial (dividido pela quantidade).
@export var drop_interval: float = 9.0
## Tempo (s) entre tiros na guarda do porco e quanto (s) ela fica aberta.
@export var guard_break_interval: float = 7.0
@export var guard_break_time: float = 1.5
## Policiais necessários para atirar na guarda.
@export var guard_break_min_officers: int = 3
## Espera (s) antes do primeiro apoio (a apresentação dos chefes).
@export var start_delay: float = 2.0
## Arco da cura: tempo (s) de voo até a altura dos pés do herói, distância
## máxima (px) do herói onde ela cai e limites (x) da arena para não cair
## dentro da parede.
@export var throw_time: float = 0.9
@export var drop_spread: float = 40.0
@export var drop_min_x: float = 32.0
@export var drop_max_x: float = 608.0
## Com a arena ligada, a faixa vem dos limites da luta
## (`fight_camera_limits`) menos esta margem (px) de cada lado (paredes);
## `drop_min_x`/`drop_max_x` ficam só para quando não há arena.
@export var drop_wall_margin: float = 32.0
## Curas ao mesmo tempo na arena: com essa quantidade, não joga outra.
@export var max_drops_alive: int = 2
## Risco do tiro: duração (s) e espessura (px).
@export var tracer_time: float = 0.15
@export var tracer_width: float = 2.0

var _officers: Array[PoliceOfficer] = []
var _active: bool = false
var _celebrating: bool = false
var _drop_timer: float = 0.0
var _guard_timer: float = 0.0
## Próximo policial a agir (revezam).
var _next_officer: int = 0
## Curas jogadas que ainda existem.
var _drops_alive: Array[HealthDrop] = []


func _ready() -> void:
	var count: int = mini(GameState.rescued_hostage_count(), spots.size())
	for i: int in count:
		var officer := PoliceOfficer.new()
		officer.position = to_local(spots[i].global_position)
		add_child(officer)
		_officers.append(officer)
	if arena and arena.is_all_defeated():
		celebrate()
		return
	if arena:
		arena.all_bosses_defeated.connect(celebrate)
	_active = count > 0
	if _active:
		_drop_timer = start_delay + get_drop_interval()
		_guard_timer = start_delay + guard_break_interval


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_drop_timer -= delta
	if _drop_timer <= 0.0:
		_drop_timer += get_drop_interval()
		throw_drop()
	if _officers.size() >= guard_break_min_officers:
		_guard_timer -= delta
		if _guard_timer <= 0.0:
			_guard_timer += guard_break_interval
			shoot_guard()


func get_officer_count() -> int:
	return _officers.size()


## Tempo (s) entre curas com os policiais de agora.
func get_drop_interval() -> float:
	return drop_interval / maxf(float(_officers.size()), 1.0)


func is_celebrating() -> bool:
	return _celebrating


## Um policial joga uma cura em arco, para cair perto do herói.
func throw_drop() -> HealthDrop:
	var player: Player = _get_player()
	if player == null or drop_scene == null or _officers.is_empty():
		return null
	var alive: Array[HealthDrop] = []
	# Variant: uma cura já liberada não passa por uma variável tipada
	for each: Variant in _drops_alive:
		if is_instance_valid(each) and not (each as HealthDrop).is_queued_for_deletion():
			alive.append(each as HealthDrop)
	_drops_alive = alive
	if _drops_alive.size() >= max_drops_alive:
		return null
	var officer: PoliceOfficer = _take_officer()
	officer.hop()
	var start: Vector2 = officer.global_position + Vector2(0.0, -HAND_HEIGHT)
	var target_x: float = player.global_position.x + randf_range(-drop_spread, drop_spread)
	var range_x: Vector2 = get_drop_range()
	var target: Vector2 = Vector2(clampf(target_x, range_x.x, range_x.y), player.global_position.y)
	var drop: HealthDrop = drop_scene.instantiate() as HealthDrop
	drop.target_floor_y = target.y
	# arco: chega ao x do alvo em `throw_time`, na altura dos pés do herói
	var gravity: float = drop.fall_gravity
	# A cura aplica a gravidade antes de mover a cada passo (Euler semi-implícito).
	var gravity_speed := 0.5 * gravity * (throw_time + 1.0 / Engine.physics_ticks_per_second)
	drop.velocity = (target - start) / throw_time - Vector2.DOWN * gravity_speed
	drop.global_position = start
	_add_to_arena(drop)
	_drops_alive.append(drop)
	drop_thrown.emit(drop)
	return drop


## Um policial atira no porco e abre a guarda dele.
func shoot_guard() -> void:
	# em duelo o porco não tem guarda: nada a abrir
	if not is_instance_valid(pig) or pig.health.is_dead() or pig.is_dueling() or _officers.is_empty():
		return
	var officer: PoliceOfficer = _take_officer()
	officer.hop()
	var from: Vector2 = officer.global_position + Vector2(0.0, -HAND_HEIGHT)
	var to: Vector2 = pig.global_position + Vector2(0.0, -PIG_CHEST_HEIGHT)
	var tracer := Line2D.new()
	tracer.global_position = from
	tracer.points = PackedVector2Array([Vector2.ZERO, to - from])
	tracer.width = tracer_width
	tracer.default_color = TRACER_COLOR
	tracer.z_index = 5
	_add_to_arena(tracer)
	var fade: Tween = tracer.create_tween()
	fade.tween_property(tracer, "modulate:a", 0.0, tracer_time)
	fade.tween_callback(tracer.queue_free)
	Audio.play(SHOT_SOUND, from)
	pig.break_guard(guard_break_time)
	guard_broken.emit()


## Faixa de x (mínimo, máximo) onde a cura pode cair: os limites da luta
## da arena menos a margem das paredes; sem arena, `drop_min_x`/`drop_max_x`.
func get_drop_range() -> Vector2:
	if arena and arena.fight_camera_limits.size.x > 0:
		var limits: Rect2i = arena.fight_camera_limits
		return Vector2(limits.position.x + drop_wall_margin, limits.end.x - drop_wall_margin)
	return Vector2(drop_min_x, drop_max_x)


## Vitória: param de ajudar e comemoram.
func celebrate() -> void:
	_active = false
	_celebrating = true
	for officer: PoliceOfficer in _officers:
		officer.set_cheering(true)


func _take_officer() -> PoliceOfficer:
	var officer: PoliceOfficer = _officers[_next_officer % _officers.size()]
	_next_officer += 1
	return officer


func _get_player() -> Player:
	if arena and is_instance_valid(arena.player):
		return arena.player
	return get_tree().get_first_node_in_group(Player.GROUP) as Player


## Cura e risco do tiro vão para a arena (na frente do cenário).
func _add_to_arena(node: Node2D) -> void:
	var parent: Node = arena if arena else get_parent()
	var position_before: Vector2 = node.global_position
	parent.add_child(node)
	node.global_position = position_before
