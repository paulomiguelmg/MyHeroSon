extends Node

## GameState (autoload): progresso do jogo que sobrevive à troca de sala
## e ao recomeço da sala: Formas desbloqueadas, chefes derrotados, salas
## visitadas, último checkpoint e a Forma do herói.
##
## Save em `user://` (JSON com número de versão). Grava ao ativar um
## checkpoint e ao vencer um chefe, mas só depois que a tela de título
## começou um jogo (`new_game`/`continue_game`): abrir uma sala direto no
## editor ou rodar os testes nunca apaga o save do dono.
## Na versão web o `user://` vira o IndexedDB do navegador (nada especial).

## Versão do formato do save. Aumente ao mudar o formato (e trate as antigas).
const SAVE_VERSION: int = 2
enum BusterMode { STANDARD, QUICK_CHARGE, BURST }
const DEFAULT_SAVE_PATH: String = "user://save.json"
## Entrada da primeira sala num jogo novo.
const START_ENTRY: StringName = &"start"
## Reféns da Central da Polícia: cada policial salvo vira uma marca com este
## prefixo (ex.: `&"hostage_lobby"`). A arena da dupla conta as marcas.
const HOSTAGE_PREFIX: String = "hostage_"
const ALL_HOSTAGES: int = 5
## Marca de quando os 5 policiais foram salvos. O prêmio ainda vai ser
## decidido pelo dono; por enquanto só a marca fica gravada.
const ALL_RESCUED_FLAG: StringName = &"police_all_rescued"

## Arquivo do save (os testes trocam por um arquivo próprio).
var save_path: String = DEFAULT_SAVE_PATH
## Liga o salvamento automático (a tela de título liga ao começar um jogo).
var autosave_enabled: bool = false
## Último checkpoint: cena da sala e id da entrada (RoomEntry) onde o
## herói volta ao morrer. Vazio = recomeça a sala atual.
var checkpoint_scene: String = ""
var checkpoint_entry: StringName = &""
## Forma do herói no último save/checkpoint (para o "Continuar").
var hero_form_id: StringName = &""
## Vida máxima extra do herói (soma das cápsulas de energia coletadas).
## A Room aplica no herói ao abrir a sala.
var max_health_bonus: int = 0
## Ajuste reversível da oficina, só para o canhão da Forma Base.
var buster_mode: BusterMode = BusterMode.STANDARD
## Um novo jogo só pode substituir a partida anterior depois do primeiro save.
var _has_session_save: bool = false
## Chegada pendente: a próxima sala põe o herói aqui (RoomTransition preenche,
## a Room consome no _ready).
var pending_arrival: RoomArrival

var _unlocked_form_ids: Array[StringName] = []
var _defeated_bosses: Array[StringName] = []
var _visited_rooms: Array[String] = []
## Marcas do mundo que ficam (ex.: bloco quebrado, cápsula coletada).
var _flags: Array[StringName] = []


func unlock_form(form: FormData) -> void:
	if form == null or is_form_unlocked(form):
		return
	_unlocked_form_ids.append(form.id)
	EventBus.form_unlocked.emit(form)


func is_form_unlocked(form: FormData) -> bool:
	return form != null and _unlocked_form_ids.has(form.id)


## Marca o chefe como vencido e salva (vitória é um momento de save).
func mark_boss_defeated(boss_id: StringName) -> void:
	if not _defeated_bosses.has(boss_id):
		_defeated_bosses.append(boss_id)
	autosave()


func is_boss_defeated(boss_id: StringName) -> bool:
	return _defeated_bosses.has(boss_id)


func mark_room_visited(room_path: String) -> void:
	if not room_path.is_empty() and not _visited_rooms.has(room_path):
		_visited_rooms.append(room_path)


func is_room_visited(room_path: String) -> bool:
	return _visited_rooms.has(room_path)


## Marca algo do mundo que deve continuar assim (ex.: `&"capsule_city_secret"`).
func set_flag(flag: StringName) -> void:
	if not flag.is_empty() and not _flags.has(flag):
		_flags.append(flag)


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


## Coleta a cápsula `capsule_id` (aumenta a vida máxima em `amount`) e salva.
## Retorna false se ela já tinha sido coletada.
func collect_capsule(capsule_id: StringName, amount: int) -> bool:
	if has_flag(capsule_id):
		return false
	set_flag(capsule_id)
	max_health_bonus += amount
	autosave()
	return true


## Salva o refém `id` (marca com o prefixo `hostage_`) e grava.
## Com todos salvos, marca também `ALL_RESCUED_FLAG`.
## Retorna false se ele já tinha sido salvo.
func rescue_hostage(id: StringName) -> bool:
	var flag: StringName = hostage_flag(id)
	if flag.is_empty():
		push_warning("GameState: refém sem id (não conta).")
		return false
	if has_flag(flag):
		return false
	set_flag(flag)
	if rescued_hostage_count() >= ALL_HOSTAGES:
		set_flag(ALL_RESCUED_FLAG)
	autosave()
	return true


## Marca do refém `id`: com o prefixo `hostage_` (põe se faltar, ex.:
## `garage` -> `hostage_garage`). Id vazio (ou só o prefixo) = sem marca ("").
func hostage_flag(id: StringName) -> StringName:
	var text: String = String(id)
	if text.is_empty() or text == HOSTAGE_PREFIX:
		return &""
	if not text.begins_with(HOSTAGE_PREFIX):
		text = HOSTAGE_PREFIX + text
	return StringName(text)


## Quantos policiais já foram salvos (marcas com o prefixo `hostage_`).
func rescued_hostage_count() -> int:
	var count: int = 0
	for flag: StringName in _flags:
		if String(flag).begins_with(HOSTAGE_PREFIX):
			count += 1
	return count


## Novo checkpoint (sala + entrada). Avisa quem escuta e salva.
## Retorna false se já era o checkpoint atual (nada muda).
func set_checkpoint(room_path: String, entry_id: StringName, form_id: StringName) -> bool:
	hero_form_id = form_id
	if is_checkpoint(room_path, entry_id):
		return false
	checkpoint_scene = room_path
	checkpoint_entry = entry_id
	EventBus.checkpoint_activated.emit(room_path, entry_id)
	autosave()
	return true


func is_checkpoint(room_path: String, entry_id: StringName) -> bool:
	return checkpoint_scene == room_path and checkpoint_entry == entry_id


## Começa um jogo do zero, a partir da entrada `start` da primeira sala.
## O save antigo só é substituído no próximo checkpoint.
func new_game(first_scene: String) -> void:
	reset()
	autosave_enabled = true
	checkpoint_scene = first_scene
	checkpoint_entry = START_ENTRY
	pending_arrival = RoomArrival.to_entry(first_scene, START_ENTRY)


## Carrega o save e prepara a chegada no último checkpoint.
## Retorna a cena para abrir ("" se não havia save válido).
func continue_game() -> String:
	if not load_game():
		return ""
	autosave_enabled = true
	var arrival: RoomArrival = RoomArrival.to_entry(checkpoint_scene, checkpoint_entry)
	arrival.form_id = hero_form_id
	pending_arrival = arrival
	return checkpoint_scene


## Entrega a chegada pendente para a sala `room_path` (e a esquece).
## Retorna null se não há chegada para essa sala.
func take_arrival(room_path: String) -> RoomArrival:
	var arrival: RoomArrival = pending_arrival
	if arrival == null or arrival.scene_path != room_path:
		return null
	pending_arrival = null
	return arrival


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Salva se um jogo foi começado pela tela de título.
func autosave() -> void:
	if autosave_enabled:
		save_game()


func equip_buster(mode: BusterMode) -> void:
	buster_mode = mode
	if _has_session_save:
		autosave()


## Grava o progresso em `save_path`. Retorna true se deu certo.
func save_game() -> bool:
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"checkpoint_scene": checkpoint_scene,
		"checkpoint_entry": String(checkpoint_entry),
		"hero_form": String(hero_form_id),
		"unlocked_forms": _to_strings(_unlocked_form_ids),
		"defeated_bosses": _to_strings(_defeated_bosses),
		"visited_rooms": _visited_rooms.duplicate(),
		"flags": _to_strings(_flags),
		"max_health_bonus": max_health_bonus,
		"buster_mode": buster_mode,
	}
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("GameState: não deu para salvar em %s (erro %d)." % [save_path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	_has_session_save = true
	return true


## Lê o save de `save_path`. Retorna false (sem mudar nada) se não existe,
## está estragado ou é de uma versão mais nova que este jogo.
func load_game() -> bool:
	if not has_save():
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary:
		push_warning("GameState: save ilegível em %s." % save_path)
		return false
	var data: Dictionary = parsed
	if int(data.get("version", 0)) > SAVE_VERSION:
		push_warning("GameState: save de uma versão mais nova do jogo.")
		return false
	reset()
	checkpoint_scene = str(data.get("checkpoint_scene", ""))
	checkpoint_entry = StringName(str(data.get("checkpoint_entry", "")))
	hero_form_id = StringName(str(data.get("hero_form", "")))
	_unlocked_form_ids = _to_string_names(data.get("unlocked_forms", []))
	_defeated_bosses = _to_string_names(data.get("defeated_bosses", []))
	for room: Variant in data.get("visited_rooms", []):
		_visited_rooms.append(str(room))
	# Campos novos (saves antigos não têm: ficam no padrão).
	_flags = _to_string_names(data.get("flags", []))
	max_health_bonus = int(data.get("max_health_bonus", 0))
	var mode: int = int(data.get("buster_mode", 0))
	_has_session_save = true
	if mode in BusterMode.values():
		buster_mode = mode as BusterMode
	else:
		buster_mode = BusterMode.STANDARD
	return true


func delete_save() -> void:
	_has_session_save = false
	if has_save():
		DirAccess.remove_absolute(save_path)


## Volta tudo ao começo (novo jogo e testes automáticos). Não mexe no
## arquivo de save nem no `save_path`.
func reset() -> void:
	_unlocked_form_ids.clear()
	_defeated_bosses.clear()
	_visited_rooms.clear()
	_flags.clear()
	max_health_bonus = 0
	buster_mode = BusterMode.STANDARD
	_has_session_save = false
	checkpoint_scene = ""
	checkpoint_entry = &""
	hero_form_id = &""
	pending_arrival = null
	autosave_enabled = false


func _to_strings(names: Array[StringName]) -> Array[String]:
	var result: Array[String] = []
	for item: StringName in names:
		result.append(String(item))
	return result


func _to_string_names(values: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if values is Array:
		for item: Variant in values:
			result.append(StringName(str(item)))
	return result
