class_name Headquarters
extends Room

## O QG não substitui o último farol. As viagens usam entradas já existentes.
const BAY_X := 96.0
const MAP_X := 307.0
const REACH := 75.0
const ROUTES := [
	["Cidade   /   Avenida", "city", &"start"],
	["Cassino   /   Recepção", "jungle", &"from_city_06"],
	["Central de polícia", "police", &"from_city"],
	["Minas", "mine", &"from_city_05"],
	["Base aérea", "airbase", &"from_city"],
	["Torre", "tower", &"from_tiger"],
]
const MODULES: Array[String] = [
	"Padrão|3 tiros    /    1,20 s",
	"Carga rápida|2 tiros    /    0,90 s",
	"Rajada|4 tiros    /    1,50 s",
]

var _workbench: bool = false
var _destinations: Array[RoomArrival] = []
@onready var _panel: StationPanel = $Stations
@onready var _buster: BusterComponent = $Player/Buster
@onready var _pause: PauseMenu = $Hud/PauseMenu
@onready var _target: TrainingTarget = $Target


func _ready() -> void:
	super()
	Audio.stop_music()
	_panel.activated.connect(_open_station)
	_panel.selected.connect(_select)
	_pause.toggled.connect(_on_pause)


func _physics_process(_delta: float) -> void:
	var title := ""
	if player.is_on_floor() and not player.is_attack_locked():
		if absf(player.position.x - BAY_X) < REACH:
			title = "Pai   /   Equipamento"
		elif absf(player.position.x - MAP_X) < REACH:
			title = "Mãe   /   Missões"
	_panel.offer(title)


func _on_pause(opened: bool) -> void:
	if opened:
		_panel.prompt.hide()


func _open_station() -> void:
	_workbench = absf(player.position.x - BAY_X) < REACH
	if _workbench:
		var module := MODULES[GameState.buster_mode].get_slice("|", 0)
		_panel.present("Buster   /   Forma Base", "Equipado: " + module + "   ·   Tiros simultâneos e carga máxima", MODULES, GameState.buster_mode)
		return
	_destinations.clear()
	var choices: Array[String] = []
	if not GameState.checkpoint_scene.is_empty() and GameState.checkpoint_scene != scene_file_path:
		_destinations.append(RoomArrival.to_entry(GameState.checkpoint_scene, GameState.checkpoint_entry))
		choices.append("Último checkpoint|Retomar")
	for route: Array in ROUTES:
		var path := "res://levels/rooms/room_%s_01.tscn" % route[1]
		if route[1] != "city" and not GameState.is_room_visited(path):
			continue
		if GameState.is_checkpoint(path, route[2]):
			choices[0] = route[0] + "|Retomar"
			continue
		_destinations.append(RoomArrival.to_entry(path, route[2]))
		choices.append(route[0])
	choices.append("Desafio de precisão|Treino   /   15 s")
	_panel.present("Mapa de missões", "Apoio do QG  ·  Uma entrega de cura por saída.", choices)


func _select(index: int) -> void:
	if _workbench:
		GameState.equip_buster(index as GameState.BusterMode)
		_buster.refresh_equipment()
		EventBus.hud_message.emit("Buster   /   " + MODULES[index].get_slice("|", 0))
		return
	if index == _destinations.size():
		_target.arm_challenge()
		player.set_facing(1)
		return
	var arrival := _destinations[index]
	arrival.form_id = player.form.id
	arrival.from_hq = true
	arrival.hq_kit_available = true
	RoomTransition.go(get_tree(), arrival)


func get_respawn_arrival() -> RoomArrival:
	var arrival := RoomArrival.to_entry(scene_file_path, &"start")
	arrival.form_id = player.form.id
	return arrival
