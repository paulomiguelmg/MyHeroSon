class_name SubbossEncounter
extends Node

## Luta de subchefe dentro de uma sala comum (não é arena de chefe).
## Quando o herói entra em `trigger_area`, as paredes (`gates`) fecham, a
## câmera se prende na área da luta e o chefe acorda (recebe o alvo).
## Na vitória as paredes abrem, a câmera volta aos limites da sala e fica a
## marca `defeated_flag` no GameState: voltando à sala, o chefe não aparece
## e a passagem fica aberta. Morrer na luta volta ao checkpoint (regra da Room).

@export var boss: Boss
@export var gates: Array[VineGate] = []
## Marca gravada na vitória (ex.: &"subboss_jungle_mother").
@export var defeated_flag: StringName = &""
## Área (mundo) que liga a luta quando os pés do herói entram nela.
@export var trigger_area: Rect2 = Rect2()
## Limites da câmera durante a luta (x, y, largura, altura).
@export var fight_camera_limits: Rect2i = Rect2i()
## Tempo (s) que a câmera leva para se ajustar aos limites novos.
@export var camera_blend_time: float = 0.6

var _started: bool = false
var _player: Player


func _ready() -> void:
	if GameState.has_flag(defeated_flag):
		if is_instance_valid(boss):
			boss.queue_free()
		for gate: VineGate in gates:
			gate.set_open_instant()
		set_physics_process(false)
		return
	boss.defeated.connect(_on_boss_defeated)


func _physics_process(_delta: float) -> void:
	if _started:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if _player and trigger_area.has_point(_player.global_position):
		start()


## Fecha as saídas e acorda o chefe.
func start() -> void:
	if _started:
		return
	_started = true
	if _player == null:
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	for gate: VineGate in gates:
		gate.close()
	_blend_camera_limits(fight_camera_limits)
	boss.target = _player


func is_started() -> bool:
	return _started


func _on_boss_defeated() -> void:
	GameState.set_flag(defeated_flag)
	GameState.autosave()
	for gate: VineGate in gates:
		gate.open()
	var room: Room = get_parent() as Room
	if room:
		_blend_camera_limits(room.camera_limits)


## Muda os limites da câmera sem pular: começa pelo que já está na tela e
## desliza até os limites novos.
func _blend_camera_limits(limits: Rect2i) -> void:
	if _player == null or limits.size == Vector2i.ZERO:
		return
	var camera: Camera2D = _player.get_node("Camera2D") as Camera2D
	var half: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var center: Vector2 = camera.get_screen_center_position()
	camera.limit_left = int(center.x - half.x)
	camera.limit_right = int(center.x + half.x)
	var room := get_parent() as Room
	if room:
		room.set_vertical_limits(limits)
	else:
		camera.limit_top = limits.position.y
		camera.limit_bottom = limits.end.y
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(camera, "limit_left", limits.position.x, camera_blend_time)
	tween.tween_property(camera, "limit_right", limits.end.x, camera_blend_time)
