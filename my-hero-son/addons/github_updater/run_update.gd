@tool
extends EditorScript

## Alternativa ao menu: abra este arquivo no editor de scripts e use
## Arquivo > Executar (Ctrl+Shift+X). O resultado aparece na aba Saída.


const Updater: GDScript = preload("res://addons/github_updater/github_updater.gd")


func _run() -> void:
	print("Baixando a branch Dev do GitHub...")
	print(Updater.update_project())
	EditorInterface.get_resource_filesystem().scan()
