class_name Room
extends Node2D

## Sala do jogo (uma cena por sala). Ao abrir:
## - põe o herói na entrada da chegada pendente (RoomArrival do GameState),
##   com a Forma, a vida e o movimento que ele tinha na sala anterior;
## - marca a sala como visitada e prende a câmera nos limites da sala já no
##   1º quadro (sem deslizar do lugar errado).
## Quando o herói morre, volta ao último checkpoint com a vida cheia (fade).
## Sem checkpoint (sala aberta direto no editor), recomeça a própria sala.
##
## Para criar uma sala nova: ver "Como criar uma sala" no CLAUDE.md.

const TABLET := preload("res://ui/tablet_layout.gd")

## Espera (s) antes de voltar ao checkpoint quando o herói morre.
@export var restart_delay: float = 1.5
## Limites da câmera do herói (a tela não mostra fora da sala).
## Tamanho zero = câmera livre.
@export var camera_limits: Rect2i = Rect2i()
## Herói da sala. Vazio = procura pelo grupo do Player.
@export var player: Player

var _vertical_limits: Rect2i
var _entry_floor_y: int


func _enter_tree() -> void:
	TABLET.configure(get_window())


func _ready() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	EventBus.player_died.connect(_on_player_died)
	if player:
		# A referência da cena é fixa, mesmo ao entrar por uma porta em outra altura.
		_entry_floor_y = roundi(player.global_position.y)
		_apply_health_bonus()
		var arrival: RoomArrival = GameState.take_arrival(scene_file_path)
		if arrival:
			_place_player(arrival)
			if arrival.hq_kit_available and not self is BossArena and has_node("Hud"):
				player.hq_kit_available = true
				var radio := (load("res://levels/hq/field_support.tscn") as PackedScene).instantiate() as FieldSupport
				$Hud.add_child(radio)
				$Hud.move_child(radio, 0)
				radio.start(player, scene_file_path if arrival.from_hq else "")
	GameState.mark_room_visited(scene_file_path)
	EventBus.room_entered.emit(scene_file_path)
	_set_camera_limits(get_start_camera_limits())
	if TABLET.enabled() and player:
		get_viewport().size_changed.connect(_fit_height)
		_hide_ceiling_tiles()


## Limites da câmera ao entrar na sala (a BossArena troca pelos da luta).
func get_start_camera_limits() -> Rect2i:
	return camera_limits


## Acha a entrada `entry_id` desta sala (null se não existir).
func find_entry(entry_id: StringName) -> RoomEntry:
	for node: Node in get_tree().get_nodes_in_group(RoomEntry.GROUP):
		var entry: RoomEntry = node as RoomEntry
		if entry and entry.entry_id == entry_id and is_ancestor_of(entry):
			return entry
	return null


## Chegada para voltar ao checkpoint depois de morrer (vida cheia, mesma Forma).
func get_respawn_arrival() -> RoomArrival:
	var arrival: RoomArrival
	if GameState.checkpoint_scene.is_empty():
		arrival = RoomArrival.to_entry(scene_file_path, &"")
	else:
		arrival = RoomArrival.to_entry(GameState.checkpoint_scene, GameState.checkpoint_entry)
	if player and player.form:
		arrival.form_id = player.form.id
	return arrival


## Põe o herói na entrada e devolve o estado que ele trazia.
func _place_player(arrival: RoomArrival) -> void:
	var entry: RoomEntry = null
	if not arrival.entry_id.is_empty():
		entry = find_entry(arrival.entry_id)
		if entry == null:
			push_warning("Room: a entrada '%s' não existe em %s." % [arrival.entry_id, scene_file_path])
	if entry:
		player.global_position = entry.global_position
		player.set_facing(entry.facing)
		player.velocity = Vector2.ZERO
		if entry.keep_air_motion:
			player.velocity.y = arrival.velocity.y
			player.is_dash_jumping = arrival.is_dash_jumping
	_restore_form(arrival.form_id)
	if arrival.air_dashes_left >= 0:
		player.air_dashes_left = mini(arrival.air_dashes_left, player.form.max_air_dashes)
	var health: HealthComponent = player.get_health()
	if arrival.health > 0:
		health.set_current(arrival.health)
	# O Player avisa a HUD da vida no fim do quadro (call_deferred); este
	# aviso vem depois e fica valendo.
	EventBus.player_health_changed.emit.call_deferred(health.current_health, health.max_health)
	var camera: PlayerCamera = player.get_node("Camera2D") as PlayerCamera
	camera.snap_to_player()
	if entry and entry.is_checkpoint:
		GameState.set_checkpoint(scene_file_path, entry.entry_id, player.form.id)


## Cápsulas de energia já coletadas aumentam a vida máxima do herói (o
## herói nasce com a vida da cena; o bônus vem do GameState).
func _apply_health_bonus() -> void:
	if GameState.max_health_bonus <= 0:
		return
	var health: HealthComponent = player.get_health()
	health.max_health += GameState.max_health_bonus
	health.set_current(health.max_health)
	EventBus.player_health_changed.emit.call_deferred(health.current_health, health.max_health)


func _restore_form(form_id: StringName) -> void:
	if form_id.is_empty() or player.form.id == form_id:
		return
	var forms: FormComponent = player.get_form_component()
	for form: FormData in forms.forms:
		if form.id == form_id:
			forms.switch_to(form)
			return


func _set_camera_limits(limits: Rect2i) -> void:
	if player == null or limits.size == Vector2i.ZERO:
		return
	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	camera.limit_left = limits.position.x
	camera.limit_right = limits.end.x
	set_vertical_limits(limits)
	camera.reset_smoothing()


func _on_player_died() -> void:
	# timer pausável: com o menu de pausa aberto, a sala espera
	await get_tree().create_timer(restart_delay, false).timeout
	RoomTransition.go(get_tree(), get_respawn_arrival())


func set_vertical_limits(limits: Rect2i) -> void:
	_vertical_limits = limits
	_fit_height()


func _fit_height() -> void:
	if _vertical_limits.size.y <= 0:
		return
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_top = _vertical_limits.position.y
	camera.limit_bottom = _vertical_limits.end.y
	if TABLET.enabled():
		# O espaço que não couber abaixo do piso revela a parte alta da sala.
		var height := ceili(get_viewport_rect().size.y)
		var surplus := maxi(0, height - _vertical_limits.size.y)
		var space_below := camera.limit_bottom - _entry_floor_y
		camera.limit_bottom += clampi(TABLET.FLOOR_MARGIN - space_below, 0, surplus)
		camera.limit_top = mini(camera.limit_top, camera.limit_bottom - height)


func _hide_ceiling_tiles() -> void:
	# A câmera mais alta expõe a fileira de colisão acima do cenário.
	# Recortar só a arte, sem apagar células nem alterar a física.
	var ground := get_node_or_null("Ground") as TileMapLayer
	if not ground or ground.material or camera_limits.size.y >= TABLET.MAX_HEIGHT:
		return
	var clip := ShaderMaterial.new()
	clip.shader = preload("res://ui/tablet_ceiling.gdshader")
	clip.set_shader_parameter(&"room_top", float(camera_limits.position.y))
	ground.material = clip
