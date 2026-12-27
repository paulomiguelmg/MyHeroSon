extends Node

## Audio (autoload): toca os efeitos sonoros e a música do jogo.
##
## - `Audio.play(&"jump")`: som "na cabeça" (menus, sons do herói).
## - `Audio.play(&"enemy_explode", global_position)`: som no mundo; fica mais
##   baixo e vai para a caixa da esquerda/direita conforme a câmera.
## - `Audio.start_loop(&"charge_loop", self)` / `stop_loop(...)`: som contínuo
##   preso a um nó (o player do loop vira filho dele: pausa junto com o jogo e
##   some se o nó sair da cena).
## - `Audio.play_music(stream)`: música (bus Music), já preparada.
##
## Os sons e a mixagem de cada um (volume, limite de vozes, variação de
## altura) vêm da biblioteca `data/audio/sfx_library.tres`, gerada pelo
## `tools/gen_sfx.py`. Nada de caminho de arquivo espalhado pelo jogo: só ids.
##
## Volumes (0 a 10) de Efeitos e Música ficam em `user://settings.cfg`,
## separados do save do jogo. Funciona sem placa de som (testes headless).

signal volume_changed(bus: StringName, level: int)

const LIBRARY_PATH: String = "res://data/audio/sfx_library.tres"
const MASTER_BUS: StringName = &"Master"
const SFX_BUS: StringName = &"SFX"
const MUSIC_BUS: StringName = &"Music"
## Passos do volume no menu (0 = mudo).
const MAX_VOLUME: int = 10
const DEFAULT_VOLUME: int = 8
const DEFAULT_SETTINGS_PATH: String = "user://settings.cfg"
const SETTINGS_SECTION: String = "audio"
## Quantos sons tocam juntos (sem posição / no mundo).
const POOL_SIZE: int = 12
const POOL_SIZE_2D: int = 24
## Distância (px) da câmera em que um som do mundo some (a tela tem 640).
const MAX_DISTANCE_2D: float = 1000.0
## "Sem posição" para o `play` (o padrão).
const NO_POSITION: Vector2 = Vector2.INF
const LOOP_NODE_PREFIX: String = "SfxLoop_"
const VOICE_META: StringName = &"sfx_id"

## Arquivo das opções de volume (os testes trocam para não mexer no do dono).
var settings_path: String = DEFAULT_SETTINGS_PATH

var _sounds: Dictionary[StringName, SfxData] = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_2d: Array[AudioStreamPlayer2D] = []
var _next: int = 0
var _next_2d: int = 0
## Vozes tocando de cada som, da mais antiga para a mais nova.
var _voices: Dictionary[StringName, Array] = {}
var _levels: Dictionary[StringName, int] = {SFX_BUS: DEFAULT_VOLUME, MUSIC_BUS: DEFAULT_VOLUME}
var _music: AudioStreamPlayer
var _music_tween: Tween


func _ready() -> void:
	# Menus tocam com o jogo pausado; cada som escolhe (SfxData.ignore_pause).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	var library: SfxLibrary = load(LIBRARY_PATH) as SfxLibrary
	if library:
		_sounds = library.build_map()
	else:
		push_warning("Audio: biblioteca de sons não encontrada (%s)." % LIBRARY_PATH)
	for i: int in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_pool.append(player)
	for i: int in POOL_SIZE_2D:
		var player_2d: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		player_2d.bus = SFX_BUS
		player_2d.max_distance = MAX_DISTANCE_2D
		add_child(player_2d)
		_pool_2d.append(player_2d)
	_music = AudioStreamPlayer.new()
	_music.bus = MUSIC_BUS
	add_child(_music)
	_load_settings()


func _exit_tree() -> void:
	# Ao fechar o jogo, solta os sons que ainda tocam (senão ficam "vazando").
	for player: Node in _pool + _pool_2d + [_music]:
		player.call(&"stop")
		player.set(&"stream", null)
	_voices.clear()


## O som existe na biblioteca?
func has_sound(id: StringName) -> bool:
	return _sounds.has(id)


func get_sound(id: StringName) -> SfxData:
	return _sounds.get(id) as SfxData


## Todos os ids de som (os testes conferem um por um).
func get_sound_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_sounds.keys())
	return ids


## Toca um som. `at`: posição no mundo (sem ela, toca "na cabeça").
## `pitch_jitter` < 0 usa a variação da biblioteca; 0 = sempre igual.
func play(id: StringName, at: Vector2 = NO_POSITION, pitch_jitter: float = -1.0) -> void:
	var sound: SfxData = _sounds.get(id) as SfxData
	if sound == null or sound.stream == null:
		push_warning("Audio: o som '%s' não existe." % id)
		return
	_limit_voices(id, sound.max_voices - 1)
	var jitter: float = sound.pitch_jitter if pitch_jitter < 0.0 else pitch_jitter
	var player: Node = _take_player(at.is_finite())
	player.set_meta(VOICE_META, id)
	player.process_mode = Node.PROCESS_MODE_ALWAYS if sound.ignore_pause else Node.PROCESS_MODE_PAUSABLE
	# Uma pista de altura fixa não deve avançar o sorteio de ataques.
	var pitch: float = 1.0 if jitter == 0.0 else 1.0 + randf_range(-jitter, jitter)
	if player is AudioStreamPlayer2D:
		var player_2d: AudioStreamPlayer2D = player as AudioStreamPlayer2D
		player_2d.global_position = at
		player_2d.stream = sound.stream
		player_2d.volume_db = sound.volume_db
		player_2d.pitch_scale = pitch
		player_2d.play()
	else:
		var player_1d: AudioStreamPlayer = player as AudioStreamPlayer
		player_1d.stream = sound.stream
		player_1d.volume_db = sound.volume_db
		player_1d.pitch_scale = pitch
		player_1d.play()
	if not _voices.has(id):
		_voices[id] = []
	_voices[id].append(player)


## Quantos deste som estão tocando agora (para testes e depuração).
func get_voice_count(id: StringName) -> int:
	_prune_voices(id)
	return (_voices.get(id, []) as Array).size()


## Para todas as vozes de um som.
func stop(id: StringName) -> void:
	_limit_voices(id, 0)


## Começa (ou continua) um som contínuo preso a `host`.
func start_loop(id: StringName, host: Node, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer = _loop_player(id, host, true)
	if player == null:
		return
	player.pitch_scale = pitch
	if not player.playing:
		player.play()


## Muda a altura de um loop tocando (ex.: a carga subindo de nível).
func set_loop_pitch(id: StringName, host: Node, pitch: float) -> void:
	var player: AudioStreamPlayer = _loop_player(id, host, false)
	if player:
		player.pitch_scale = pitch


func stop_loop(id: StringName, host: Node) -> void:
	var player: AudioStreamPlayer = _loop_player(id, host, false)
	if player and player.playing:
		player.stop()


func is_loop_playing(id: StringName, host: Node) -> bool:
	var player: AudioStreamPlayer = _loop_player(id, host, false)
	return player != null and player.playing


## Toca uma música (bus Music) com fade de entrada. A mesma música já
## tocando continua de onde está.
func play_music(stream: AudioStream, fade_time: float = 0.5) -> void:
	if stream == null:
		stop_music(fade_time)
		return
	if _music.stream == stream and _music.playing:
		return
	_kill_music_tween()
	_music.stream = stream
	_music.volume_db = linear_to_db(0.001) if fade_time > 0.0 else 0.0
	_music.play()
	if fade_time > 0.0:
		_music_tween = create_tween()
		_music_tween.tween_property(_music, "volume_db", 0.0, fade_time)


func stop_music(fade_time: float = 0.5) -> void:
	_kill_music_tween()
	if not _music.playing:
		return
	if fade_time <= 0.0:
		_release_music()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", linear_to_db(0.001), fade_time)
	_music_tween.tween_callback(_release_music)


func is_music_playing() -> bool:
	return _music.playing


## Volume de um bus (SFX ou Music), de 0 a MAX_VOLUME.
func get_volume(bus: StringName) -> int:
	return _levels.get(bus, DEFAULT_VOLUME)


## Muda o volume (0 = mudo) e grava em `settings_path` se `save`.
func set_volume(bus: StringName, level: int, save: bool = true) -> void:
	level = clampi(level, 0, MAX_VOLUME)
	_levels[bus] = level
	_apply_volume(bus)
	if save:
		_save_settings()
	volume_changed.emit(bus, level)


## Recarrega as opções de `settings_path` (os testes usam ao trocar o arquivo).
func reload_settings() -> void:
	_load_settings()


## Escolhe um player livre do pool; se todos estiverem tocando, corta o
## mais antigo (a fila anda em roda).
func _take_player(positional: bool) -> Node:
	var pool: Array = _pool_2d if positional else _pool
	var start: int = _next_2d if positional else _next
	var chosen: int = start
	for offset: int in pool.size():
		var index: int = (start + offset) % pool.size()
		if not pool[index].playing:
			chosen = index
			break
	var next: int = (chosen + 1) % pool.size()
	if positional:
		_next_2d = next
	else:
		_next = next
	var player: Node = pool[chosen]
	player.call(&"stop")
	return player


## Deixa no máximo `keep` vozes do som (corta as mais antigas).
func _limit_voices(id: StringName, keep: int) -> void:
	_prune_voices(id)
	var voices: Array = _voices.get(id, [])
	while voices.size() > maxi(keep, 0):
		var oldest: Node = voices.pop_front()
		oldest.call(&"stop")


## Tira da lista as vozes que acabaram ou que o pool já usou para outro som.
func _prune_voices(id: StringName) -> void:
	if not _voices.has(id):
		return
	var alive: Array = []
	for voice: Node in _voices[id]:
		if voice.get(&"playing") and voice.get_meta(VOICE_META, &"") == id:
			alive.append(voice)
	_voices[id] = alive


func _loop_player(id: StringName, host: Node, create: bool) -> AudioStreamPlayer:
	if host == null or not is_instance_valid(host):
		return null
	var node_name: String = LOOP_NODE_PREFIX + String(id)
	var player: AudioStreamPlayer = host.get_node_or_null(NodePath(node_name)) as AudioStreamPlayer
	if player or not create:
		return player
	var sound: SfxData = _sounds.get(id) as SfxData
	if sound == null or sound.stream == null:
		push_warning("Audio: o som '%s' não existe." % id)
		return null
	player = AudioStreamPlayer.new()
	player.name = node_name
	player.bus = SFX_BUS
	player.stream = _looping(sound.stream)
	player.volume_db = sound.volume_db
	host.add_child(player)
	return player


## O WAV traz o loop no bloco 'smpl' (o Godot detecta ao importar). Se o
## import não pegou, liga o loop aqui numa cópia.
func _looping(stream: AudioStream) -> AudioStream:
	var wav: AudioStreamWAV = stream as AudioStreamWAV
	if wav == null or wav.loop_mode != AudioStreamWAV.LOOP_DISABLED:
		return stream
	var copy: AudioStreamWAV = wav.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(wav.get_length() * wav.mix_rate)
	return copy


## Garante os buses SFX e Music (o default_bus_layout.tres já cria; isto
## cobre um projeto em que ele não foi carregado).
func _ensure_buses() -> void:
	for bus: StringName in [SFX_BUS, MUSIC_BUS]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, MASTER_BUS)


func _apply_volume(bus: StringName) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index == -1:
		return
	var level: int = get_volume(bus)
	AudioServer.set_bus_mute(index, level <= 0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(float(level) / MAX_VOLUME, 0.001)))


func _load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	var loaded: bool = config.load(settings_path) == OK
	for bus: StringName in _levels.keys():
		var level: int = DEFAULT_VOLUME
		if loaded:
			level = int(config.get_value(SETTINGS_SECTION, String(bus).to_lower(), DEFAULT_VOLUME))
		_levels[bus] = clampi(level, 0, MAX_VOLUME)
		_apply_volume(bus)


func _save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(settings_path)  # mantém outras opções que existirem
	for bus: StringName in _levels.keys():
		config.set_value(SETTINGS_SECTION, String(bus).to_lower(), _levels[bus])
	var error: Error = config.save(settings_path)
	if error != OK:
		push_warning("Audio: não deu para gravar as opções (%s, erro %d)." % [settings_path, error])


## Para a música e solta o arquivo (não fica preso na memória).
func _release_music() -> void:
	_music.stop()
	_music.stream = null


func _kill_music_tween() -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null
