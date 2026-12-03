@tool
extends EditorPlugin

## Adiciona o item "Atualizar do GitHub (Dev)" em Projeto > Ferramentas.

const MENU_NAME: String = "Atualizar do GitHub (Dev)"
## preload pelo caminho (e não pelo class_name): funciona mesmo na primeira
## abertura de um projeto recém-clonado, antes de o Godot registrar as classes.
const Updater: GDScript = preload("res://addons/github_updater/github_updater.gd")


func _enter_tree() -> void:
	add_tool_menu_item(MENU_NAME, _on_update)
	print("GitHub Updater ligado: use Projeto > Ferramentas > %s" % MENU_NAME)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU_NAME)


func _on_update() -> void:
	print("Baixando a branch Dev do GitHub... (o editor pode travar alguns segundos)")
	var summary: String = Updater.update_project()
	print(summary)
	EditorInterface.get_resource_filesystem().scan()
	var dialog := AcceptDialog.new()
	dialog.title = "GitHub"
	dialog.dialog_text = summary.substr(0, 1500) + "\n\nSe algo parecer estranho, use Projeto > Recarregar Projeto Atual."
	EditorInterface.get_base_control().add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.popup_centered()
