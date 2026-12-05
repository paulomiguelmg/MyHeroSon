@tool
extends Node

## Botão no Inspetor para atualizar o projeto (alternativa ao menu do plugin).
## Abra a cena update_button.tscn, clique no nó "AtualizarDoGitHub" e
## aperte o botão "Atualizar do GitHub (Dev)" no Inspetor.

const Updater: GDScript = preload("res://addons/github_updater/github_updater.gd")

@export_tool_button("Atualizar do GitHub (Dev)", "Reload") var update_action: Callable = _update
## Resultado da última atualização (só leitura).
@export_multiline var last_result: String = ""


func _update() -> void:
	if not Engine.is_editor_hint():
		return
	print("Baixando a branch Dev do GitHub...")
	last_result = Updater.update_project()
	print(last_result)
	notify_property_list_changed()
	EditorInterface.get_resource_filesystem().scan()
