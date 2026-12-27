extends Room

## O poço exige saltos de parede em sequência. A serra começa a girar
## até 158 px acima dos pés. Mesmo com 40 px de atraso, restam
## 180 + 64 - 40 - 158 = 46 px até o alto da imagem em 16:9.
func _enter_tree() -> void:
	super._enter_tree()
	# PlayerCamera registra a posição de referência no próprio _ready.
	var camera := get_node("Player/Camera2D") as PlayerCamera
	camera.position.y = -64.0
	camera.up_slack = 24.0
	camera.max_vertical_lag = 40.0
