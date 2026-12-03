@tool
extends EditorScript

## Alternativa ao menu: abra este arquivo no editor de scripts e use
## Arquivo > Executar (Ctrl+Shift+X). O resultado aparece na aba Saída.


func _run() -> void:
	print("Baixando a branch Dev do GitHub...")
	print(GitHubUpdater.update_project())
	EditorInterface.get_resource_filesystem().scan()
