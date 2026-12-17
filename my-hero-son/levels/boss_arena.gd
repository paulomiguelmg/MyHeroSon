class_name BossArena
extends Room

## Sala de chefe: prende a câmera na arena, liga o chefe ao herói e abre as
## portas na vitória. Se o chefe já foi derrotado (GameState), a sala começa
## aberta. A entrada da arena (RoomEntry com `is_checkpoint`) é o ponto de
## retorno: morrer na arena recomeça a luta na entrada, com a vida cheia
## (é o que o jogador espera de um chefe), e não no checkpoint da fase.

## Todos os chefes da luta caíram (emitido uma vez, ao abrir a arena).
signal all_bosses_defeated

@export var boss: Boss
## Outros chefes da mesma luta (ex.: a dupla). A arena só abre e grava a
## vitória quando `boss` e todos os extras caem.
@export var extra_bosses: Array[Boss] = []
@export var exit_hint: CanvasItem
## Porta para a próxima sala, ligada só depois da vitória (opcional).
@export var exit_door: SceneDoor
## Outras portas que só abrem depois da vitória (ex.: a volta para a sala
## anterior; durante a luta ninguém foge da arena).
@export var doors_after_victory: Array[SceneDoor] = []
## Entrada onde o herói recomeça a luta ao morrer.
@export var retry_entry: StringName = &"start"
## Limites da câmera durante a luta e depois da vitória (x, y, largura, altura).
@export var fight_camera_limits: Rect2i = Rect2i(0, -90, 640, 360)
@export var open_camera_limits: Rect2i = Rect2i(0, -90, 936, 360)
## Em arenas largas, a câmera puxa para o lado do chefe (0 = não puxa;
## 0.5 = metade do caminho) para os dois aparecerem na tela.
@export_range(0.0, 1.0) var camera_boss_pull: float = 0.0
## Quanto (px) a câmera pode se afastar do herói ao puxar.
@export var camera_boss_pull_max: float = 150.0
## Rapidez com que a câmera acompanha o puxão (maior = mais rápido).
@export var camera_pull_speed: float = 4.0

var _bosses: Array[Boss] = []
var _alive: Array[Boss] = []
## Chefes que caíram e só gravam quando o último cair (id e Forma de prêmio).
var _to_save: Array[Dictionary] = []

@onready var _camera: Camera2D = player.get_node("Camera2D") as Camera2D


func _ready() -> void:
	super._ready()
	exit_hint.visible = false
	_set_doors_active(false)
	_bosses = get_bosses()
	if _is_all_defeated():
		for each: Boss in _bosses:
			each.queue_free()
		_open_exit()
		return
	_alive = _bosses.duplicate()
	for each: Boss in _bosses:
		each.target = player
		each.defeated.connect(_on_boss_down.bind(each))


## O chefe principal mais os extras.
func get_bosses() -> Array[Boss]:
	var all: Array[Boss] = [boss]
	for extra: Boss in extra_bosses:
		if extra != null and not all.has(extra):
			all.append(extra)
	return all


## A luta já foi vencida (todos os chefes gravados no GameState). Vale ao
## abrir a sala (os chefes ainda existem); depois use `all_bosses_defeated`.
func is_all_defeated() -> bool:
	return _is_all_defeated()


func get_start_camera_limits() -> Rect2i:
	return open_camera_limits if _is_all_defeated() else fight_camera_limits


## Morrer na arena: recomeça a luta na entrada da arena, com a vida cheia.
func get_respawn_arrival() -> RoomArrival:
	var arrival: RoomArrival = RoomArrival.to_entry(scene_file_path, retry_entry)
	arrival.form_id = player.form.id
	return arrival


func _process(delta: float) -> void:
	if camera_boss_pull <= 0.0:
		return
	var goal: float = 0.0
	if is_instance_valid(boss):
		var gap: float = (boss.global_position.x - player.global_position.x) * camera_boss_pull
		goal = clampf(gap, -camera_boss_pull_max, camera_boss_pull_max)
		# o deslocamento não respeita os limites da câmera: a tela não pode
		# passar das paredes da arena
		var half_width: float = get_viewport_rect().size.x / 2.0
		var left: float = _camera.limit_left + half_width
		var right: float = _camera.limit_right - half_width
		var base: float = clampf(_camera.global_position.x, left, right)
		goal = clampf(goal, left - base, right - base)
	_camera.offset.x = lerpf(_camera.offset.x, goal, minf(camera_pull_speed * delta, 1.0))


func _is_all_defeated() -> bool:
	for each: Boss in get_bosses():
		if not GameState.is_boss_defeated(each.boss_id):
			return false
	return true


## Um chefe caiu: avisa os vivos; quando o último cai, grava todos e abre.
func _on_boss_down(fallen: Boss) -> void:
	_alive.erase(fallen)
	# guarda o que gravar agora: o chefe some (queue_free) logo depois do sinal
	if not fallen.persist_defeat:
		_to_save.append({"id": fallen.boss_id, "form": fallen.reward_form})
	for survivor: Boss in _alive:
		survivor.on_partner_defeated()
	if not _alive.is_empty():
		return
	for record: Dictionary in _to_save:
		GameState.mark_boss_defeated(record["id"])
		GameState.unlock_form(record["form"])
	GameState.autosave()
	_open_exit()
	all_bosses_defeated.emit()


func _open_exit() -> void:
	_set_camera_limits(open_camera_limits)
	exit_hint.visible = true
	_set_doors_active(true)


func _set_doors_active(value: bool) -> void:
	if exit_door:
		exit_door.active = value
	for door: SceneDoor in doors_after_victory:
		door.active = value
