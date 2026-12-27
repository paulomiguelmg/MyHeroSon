extends Node

## Teste automático do áudio (autoload Audio):
##   godot --headless --path my-hero-son res://tests/test_audio.tscn
## Confere: todos os sons pedidos existem, carregam e têm duração curta; os
## loops (carga, wall-slide) vêm em loop do WAV; tocar (com e sem posição)
## não dá erro sem placa de som; o limite de vozes corta o mais antigo; loops
## presos a um nó começam, mudam de altura, param e somem com o nó; a música
## toca e para; o volume de Efeitos e Música muda o bus, muta no 0 e é gravado;
## o menu de pausa muda o volume com esquerda/direita; e, no jogo, segurar o
## tiro liga o zumbido da carga e soltar desliga e toca o tiro médio.

const PAUSE_MENU_SCENE: PackedScene = preload("res://ui/menus/pause_menu.tscn")
const ROOM_SCENE: PackedScene = preload("res://levels/rooms/room_city_01.tscn")
## Opções de volume só deste teste (nunca as do dono).
const TEST_SETTINGS_PATH: String = "user://test_audio_settings.cfg"
## Sons que o jogo precisa ter (o pedido do dono).
const REQUIRED_SOUNDS: Array[StringName] = [
	&"reel_stop", &"jackpot_pulse", &"card_snap", &"tray_return",
	&"jump", &"land", &"land_heavy", &"dash", &"aurora_jet", &"wall_slide", &"wall_jump", &"hurt", &"death",
	&"shoot_small", &"shoot_medium", &"shoot_large", &"charge_loop", &"charge_level1",
	&"charge_level2", &"slash", &"slash_hit", &"aurora_on", &"aurora_off", &"aurora_hum", &"punch", &"punch_hit", &"slam", &"form_change",
	&"form_denied", &"footstep_1", &"footstep_2",
	&"hit_enemy", &"shield_block", &"enemy_explode", &"enemy_shoot", &"boss_hit",
	&"boss_explode", &"boss_warn", &"quake", &"boss_roar",
	&"checkpoint", &"capsule", &"door", &"block_break", &"menu_move", &"menu_confirm",
	&"menu_back", &"pause",
	&"sniper_shot", &"horn_hit", &"swoop_hit",
]
const LOOP_SOUNDS: Array[StringName] = [&"charge_loop", &"wall_slide", &"aurora_hum"]
## Sons "de uma vez" ficam curtos (s); nenhum som passa disso.
const MAX_LENGTH: float = 2.5
const MIN_LENGTH: float = 0.03
const SETTLE_FRAMES: int = 30

var _failures: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Audio.settings_path = TEST_SETTINGS_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	Audio.reload_settings()
	_test_library()
	_test_play_and_voices()
	await _test_loops()
	_test_music()
	_test_volume()
	await _test_pause_menu_volume()
	await _test_charge_in_game()
	# devolve o arquivo e os volumes do dono
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	Audio.settings_path = Audio.DEFAULT_SETTINGS_PATH
	Audio.reload_settings()
	get_tree().paused = false
	# Regressão: o executor precisa liberar vozes ativas mesmo no último quadro.
	Audio.play(&"jump")
	Audio.play(&"hit_enemy", Vector2.ZERO)
	Audio.start_loop(&"charge_loop", self)
	_check(Audio.get_voice_count(&"jump") > 0 and Audio.is_loop_playing(&"charge_loop", self),
			"saída com efeito e loop em andamento")
	TestExit.finish(get_tree(), _failures)


## Sons pedidos pelos golpes (data/attacks), armas (data/weapons) e passos
## das Formas (data/forms) que faltam.
func _missing_data_sounds() -> Array[String]:
	var missing: Array[String] = []
	for dir_path: String in ["res://data/attacks", "res://data/weapons", "res://data/forms"]:
		for file: String in DirAccess.get_files_at(dir_path):
			if not file.ends_with(".tres"):
				continue
			var res: Resource = load(dir_path.path_join(file))
			var ids: Array[StringName] = []
			if res is MeleeAttackData:
				ids = [(res as MeleeAttackData).swing_sound, (res as MeleeAttackData).hit_sound]
			elif res is BusterData:
				ids = (res as BusterData).shot_sounds
			elif res is FormData:
				ids = (res as FormData).footstep_sounds
			for id: StringName in ids:
				if id != &"" and not Audio.has_sound(id):
					missing.append("%s: %s" % [file, id])
	return missing


func _test_library() -> void:
	_check(AudioServer.get_bus_index(Audio.SFX_BUS) != -1, "buses: existe o bus SFX")
	_check(AudioServer.get_bus_index(Audio.MUSIC_BUS) != -1, "buses: existe o bus Music")
	var missing: Array[StringName] = []
	for id: StringName in REQUIRED_SOUNDS:
		if not Audio.has_sound(id):
			missing.append(id)
	_check(missing.is_empty(), "biblioteca: todos os sons pedidos existem %s" % str(missing))
	_check(_missing_data_sounds().is_empty(),
			"biblioteca: golpes e armas das Formas usam sons que existem %s" % str(_missing_data_sounds()))
	var bad: Array[String] = []
	for id: StringName in Audio.get_sound_ids():
		var sound: SfxData = Audio.get_sound(id)
		var stream: AudioStream = sound.stream
		if stream == null:
			bad.append("%s (sem arquivo)" % id)
			continue
		var length: float = stream.get_length()
		if length < MIN_LENGTH or length > MAX_LENGTH:
			bad.append("%s (%.2f s)" % [id, length])
		if sound.max_voices < 1:
			bad.append("%s (max_voices %d)" % [id, sound.max_voices])
	_check(bad.is_empty(), "biblioteca: todo som carrega e é curto %s" % str(bad))
	for id: StringName in LOOP_SOUNDS:
		var wav: AudioStreamWAV = Audio.get_sound(id).stream as AudioStreamWAV
		_check(wav != null and wav.loop_mode != AudioStreamWAV.LOOP_DISABLED,
			"biblioteca: %s vem em loop do WAV (bloco smpl)" % id)
		_check(Audio.get_sound(id).loop, "biblioteca: %s marcado como loop" % id)


func _test_play_and_voices() -> void:
	for id: StringName in Audio.get_sound_ids():
		Audio.play(id)
		Audio.play(id, Vector2(100.0, 50.0))
	_check(true, "tocar: todos os sons, com e sem posição, sem erro")
	for id: StringName in Audio.get_sound_ids():
		Audio.stop(id)
	var shot: SfxData = Audio.get_sound(&"shoot_small")
	for i: int in shot.max_voices + 3:
		Audio.play(&"shoot_small")
	var voices: int = Audio.get_voice_count(&"shoot_small")
	_check(voices >= 1 and voices <= shot.max_voices,
		"vozes: %d tiros seguidos tocam no máximo %d juntos (%d)" % [shot.max_voices + 3, shot.max_voices, voices])
	Audio.stop(&"shoot_small")
	_check(Audio.get_voice_count(&"shoot_small") == 0, "vozes: stop corta todas")
	# Mais sons que o pool: ninguém quebra, o pool corta os mais antigos.
	for i: int in Audio.POOL_SIZE_2D + 6:
		Audio.play(&"hit_enemy", Vector2(i * 10.0, 0.0))
	_check(Audio.get_voice_count(&"hit_enemy") <= Audio.get_sound(&"hit_enemy").max_voices,
		"vozes: pool cheio continua respeitando o limite")
	Audio.stop(&"hit_enemy")


func _test_loops() -> void:
	var host: Node = Node.new()
	add_child(host)
	Audio.start_loop(&"charge_loop", host, 0.9)
	_check(Audio.is_loop_playing(&"charge_loop", host), "loop: começa preso ao nó")
	var player: AudioStreamPlayer = host.get_child(0) as AudioStreamPlayer
	_check(player != null and player.bus == Audio.SFX_BUS, "loop: player filho do nó, no bus SFX")
	Audio.start_loop(&"charge_loop", host, 1.0)
	_check(host.get_child_count() == 1, "loop: chamar de novo não cria outro player")
	Audio.set_loop_pitch(&"charge_loop", host, 1.5)
	_check(player != null and is_equal_approx(player.pitch_scale, 1.5), "loop: muda de altura")
	Audio.stop_loop(&"charge_loop", host)
	_check(not Audio.is_loop_playing(&"charge_loop", host), "loop: para")
	Audio.start_loop(&"wall_slide", host)
	host.queue_free()
	await get_tree().process_frame
	_check(not is_instance_valid(player), "loop: some junto com o nó")


func _test_music() -> void:
	Audio.play_music(Audio.get_sound(&"checkpoint").stream, 0.0)
	_check(Audio.is_music_playing(), "música: play_music toca")
	Audio.stop_music(0.0)
	_check(not Audio.is_music_playing(), "música: stop_music para")


func _test_volume() -> void:
	_check(Audio.get_volume(Audio.SFX_BUS) == Audio.DEFAULT_VOLUME, "volume: sem arquivo, vale o padrão")
	var sfx_index: int = AudioServer.get_bus_index(Audio.SFX_BUS)
	var music_index: int = AudioServer.get_bus_index(Audio.MUSIC_BUS)
	Audio.set_volume(Audio.SFX_BUS, 5)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(sfx_index), linear_to_db(0.5))
		and not AudioServer.is_bus_mute(sfx_index), "volume: Efeitos 5 = metade da amplitude no bus SFX")
	Audio.set_volume(Audio.MUSIC_BUS, 0)
	_check(AudioServer.is_bus_mute(music_index), "volume: Música 0 muta o bus Music")
	Audio.set_volume(Audio.SFX_BUS, 99)
	_check(Audio.get_volume(Audio.SFX_BUS) == Audio.MAX_VOLUME, "volume: limitado a %d" % Audio.MAX_VOLUME)
	Audio.set_volume(Audio.SFX_BUS, 3)
	# Volta ao padrão sem gravar e recarrega do arquivo: o 3 e o 0 voltam.
	Audio.set_volume(Audio.SFX_BUS, Audio.DEFAULT_VOLUME, false)
	Audio.reload_settings()
	_check(Audio.get_volume(Audio.SFX_BUS) == 3 and Audio.get_volume(Audio.MUSIC_BUS) == 0,
		"volume: gravado em user:// e lido de volta")
	_check(FileAccess.file_exists(TEST_SETTINGS_PATH), "volume: arquivo de opções separado do save")
	Audio.set_volume(Audio.MUSIC_BUS, Audio.DEFAULT_VOLUME)


func _test_pause_menu_volume() -> void:
	var menu: PauseMenu = PAUSE_MENU_SCENE.instantiate() as PauseMenu
	add_child(menu)
	await _frames(2)
	menu.open()
	await _frames(2)
	var sfx_button: Button = menu.get_node("Center/Panel/Content/Menu/SfxVolume") as Button
	var title_button: Button = menu.get_node("Center/Panel/Content/Menu/Title") as Button
	sfx_button.grab_focus()
	var before: int = Audio.get_volume(Audio.SFX_BUS)
	await _press(&"move_right")
	_check(Audio.get_volume(Audio.SFX_BUS) == before + 1, "pausa: direita aumenta os Efeitos")
	await _press(&"move_left")
	await _press(&"move_left")
	_check(Audio.get_volume(Audio.SFX_BUS) == before - 1, "pausa: esquerda diminui os Efeitos")
	_check(sfx_button.text.contains(str(before - 1)), "pausa: o botão mostra o volume (%s)" % sfx_button.text)
	_check(sfx_button.has_focus(), "pausa: esquerda/direita não tiram o foco")
	await _press(&"move_down")
	await _press(&"move_down")
	_check(title_button.has_focus(), "pausa: Voltar ao título continua sendo o último")
	menu.close()
	await _frames(10)
	menu.queue_free()
	await _frames(2)
	get_tree().paused = false


func _test_charge_in_game() -> void:
	var room: Room = ROOM_SCENE.instantiate() as Room
	add_child(room)
	await _physics_frames(SETTLE_FRAMES)
	var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	var buster: BusterComponent = player.get_node("Buster") as BusterComponent
	Audio.stop(&"shoot_medium")
	Input.action_press(&"shoot")
	await _physics_frames(3)
	_check(Audio.get_voice_count(&"shoot_small") >= 1, "jogo: apertar o tiro toca o tiro pequeno")
	await _seconds(0.6)
	_check(buster.get_charge_level() >= 1, "jogo: segurando, a carga chega ao nível 1")
	_check(Audio.is_loop_playing(BusterComponent.CHARGE_LOOP_SOUND, buster), "jogo: segurando, o zumbido da carga toca")
	Input.action_release(&"shoot")
	await _physics_frames(3)
	_check(not Audio.is_loop_playing(BusterComponent.CHARGE_LOOP_SOUND, buster), "jogo: soltar desliga o zumbido")
	_check(Audio.get_voice_count(&"shoot_medium") >= 1, "jogo: soltar no nível 1 toca o tiro médio")
	# Pulo toca o som de pulo (estado Jump).
	Audio.stop(&"jump")
	Input.action_press(&"jump")
	await _physics_frames(3)
	Input.action_release(&"jump")
	_check(Audio.get_voice_count(&"jump") >= 1, "jogo: pular toca o pulo")
	await _seconds(1.0)
	room.queue_free()
	await _frames(2)


func _press(action: StringName) -> void:
	var down: InputEventAction = InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(2)
	var up: InputEventAction = InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _seconds(duration: float) -> void:
	await get_tree().create_timer(duration).timeout


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASSOU: " + label)
	else:
		_failures += 1
		print("FALHOU: " + label)
