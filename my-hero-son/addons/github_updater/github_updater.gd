@tool
class_name GitHubUpdater
extends RefCounted

## Atualiza o projeto baixando a branch Dev do GitHub (zip) e substituindo
## os arquivos. Feito para o Xogot no iPad, que não faz "pull".
##
## Uso no editor: menu Projeto > Ferramentas > "Atualizar do GitHub (Dev)",
## ou abrir run_update.gd e usar Arquivo > Executar.
##
## ATENÇÃO: substitui os arquivos locais. Mudanças feitas só no iPad se perdem.
## Arquivos apagados no GitHub não são apagados aqui (aparecem na lista do final).

const HOST: String = "codeload.github.com"
const REPO_PATH: String = "/paulomiguelmg/MyHeroSon/zip/refs/heads/"
const BRANCH: String = "Dev"
## Pasta do projeto Godot dentro do repositório.
const PROJECT_SUBDIR: String = "my-hero-son/"
## Pastas que nunca são escritas (cache do Godot e arte só de referência).
const SKIP_PREFIXES: Array[String] = [".godot/", "reference/"]
const ZIP_PATH: String = "user://github_update.zip"
const POLL_DELAY_MS: int = 20
const TIMEOUT_MS: int = 180000
## Configurações do project.godot que o editor guarda na memória. O Xogot
## regrava a versão da memória por cima do arquivo baixado, então elas são
## copiadas para a memória também (ex.: a cena principal).
const SYNCED_SETTINGS: Array[String] = ["application/run/main_scene", "autoload/Audio"]


## Baixa a branch e aplica em res://. Devolve um resumo em texto.
static func update_project() -> String:
	var error: String = download_zip(ZIP_PATH)
	if not error.is_empty():
		return "ERRO no download: " + error
	return apply_zip(ZIP_PATH, "res://")


## Baixa o zip da branch para `save_path`. Devolve "" se deu certo.
static func download_zip(save_path: String) -> String:
	var client := HTTPClient.new()
	var err: Error = client.connect_to_host(HOST, 443, TLSOptions.client())
	if err != OK:
		return "não conectou (%s)" % error_string(err)
	var start: int = Time.get_ticks_msec()
	while client.get_status() in [HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_RESOLVING]:
		client.poll()
		OS.delay_msec(POLL_DELAY_MS)
		if Time.get_ticks_msec() - start > TIMEOUT_MS:
			return "tempo esgotado conectando"
	if client.get_status() != HTTPClient.STATUS_CONNECTED:
		return "sem conexão com %s (status %d)" % [HOST, client.get_status()]
	err = client.request(HTTPClient.METHOD_GET, REPO_PATH + BRANCH, ["User-Agent: GodotUpdater"])
	if err != OK:
		return "pedido falhou (%s)" % error_string(err)
	while client.get_status() == HTTPClient.STATUS_REQUESTING:
		client.poll()
		OS.delay_msec(POLL_DELAY_MS)
	if client.get_response_code() != 200:
		return "GitHub respondeu %d" % client.get_response_code()
	var body := PackedByteArray()
	while client.get_status() == HTTPClient.STATUS_BODY:
		client.poll()
		var chunk: PackedByteArray = client.read_response_body_chunk()
		if chunk.is_empty():
			OS.delay_msec(POLL_DELAY_MS)
		else:
			body.append_array(chunk)
		if Time.get_ticks_msec() - start > TIMEOUT_MS:
			return "tempo esgotado baixando"
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return "não salvou o zip (%s)" % error_string(FileAccess.get_open_error())
	file.store_buffer(body)
	file.close()
	return ""


## Copia os arquivos do projeto que estão no zip para `target_root`.
## Só escreve o que mudou. Devolve um resumo.
static func apply_zip(zip_path: String, target_root: String) -> String:
	var reader := ZIPReader.new()
	if reader.open(zip_path) != OK:
		return "ERRO: zip inválido"
	var changed: Array[String] = []
	var zip_files: Dictionary[String, bool] = {}
	for entry: String in reader.get_files():
		# Entradas ficam como "MyHeroSon-Dev/my-hero-son/pasta/arquivo".
		var slash: int = entry.find("/")
		var in_repo: String = entry.substr(slash + 1)
		if not in_repo.begins_with(PROJECT_SUBDIR) or entry.ends_with("/"):
			continue
		var rel: String = in_repo.substr(PROJECT_SUBDIR.length())
		if rel.is_empty() or _is_skipped(rel):
			continue
		zip_files[rel] = true
		var data: PackedByteArray = reader.read_file(entry)
		var target: String = target_root.path_join(rel)
		if FileAccess.file_exists(target) and FileAccess.get_file_as_bytes(target) == data:
			continue
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		var file := FileAccess.open(target, FileAccess.WRITE)
		if file == null:
			reader.close()
			return "ERRO: não consegui escrever %s" % rel
		file.store_buffer(data)
		file.close()
		changed.append(rel)
	reader.close()
	var extra: Array[String] = []
	_find_extra_files(target_root, "", zip_files, extra)
	var summary: String = "Atualizado da branch %s: %d arquivo(s) mudaram." % [BRANCH, changed.size()]
	summary += sync_project_settings(target_root.path_join("project.godot"))
	for rel: String in changed:
		summary += "\n  + " + rel
	if not extra.is_empty():
		summary += "\nArquivos que não existem mais no GitHub (apague se quiser):"
		for rel: String in extra:
			summary += "\n  - " + rel
	return summary


## Copia para a memória do editor as configurações de SYNCED_SETTINGS do
## project.godot baixado e grava. Sem isso, "Rodar projeto" no Xogot podia
## abrir a cena principal antiga (a arena do Tigre). Devolve um aviso ou "".
static func sync_project_settings(project_file: String) -> String:
	if not Engine.is_editor_hint() or project_file != "res://project.godot":
		return ""
	var config := ConfigFile.new()
	if config.load(project_file) != OK:
		return ""
	var notes: String = ""
	for setting: String in SYNCED_SETTINGS:
		var section: String = setting.get_slice("/", 0)
		var key: String = setting.substr(section.length() + 1)
		if not config.has_section_key(section, key):
			continue
		var value: Variant = config.get_value(section, key)
		if ProjectSettings.get_setting(setting) != value:
			ProjectSettings.set_setting(setting, value)
			notes += "\n  * %s = %s" % [setting, str(value)]
	if notes.is_empty():
		return ""
	ProjectSettings.save()
	return "\nConfigurações do projeto atualizadas:" + notes


static func _is_skipped(rel: String) -> bool:
	for prefix: String in SKIP_PREFIXES:
		if rel.begins_with(prefix):
			return true
	return false


## Lista arquivos locais que não vieram no zip (ignora pastas puladas).
static func _find_extra_files(root: String, rel_dir: String, known: Dictionary[String, bool], out: Array[String]) -> void:
	var dir := DirAccess.open(root.path_join(rel_dir))
	if dir == null:
		return
	for name: String in dir.get_files():
		var rel: String = rel_dir.path_join(name) if not rel_dir.is_empty() else name
		if not known.has(rel):
			out.append(rel)
	for sub: String in dir.get_directories():
		var rel_sub: String = rel_dir.path_join(sub) if not rel_dir.is_empty() else sub
		if not _is_skipped(rel_sub + "/") and not sub.begins_with("."):
			_find_extra_files(root, rel_sub, known, out)
