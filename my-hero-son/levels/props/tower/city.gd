extends Sprite2D

## Uma única vista para o percurso inteiro. A cada transição o próximo
## setor começa no recorte em que o anterior terminou.
@export_range(1, 6) var section := 1
@export var room_height := 0.0


func _ready() -> void:
	texture = preload("res://assets/sprites/vertice/cidade.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	process_priority = 100
	_process(0.0)
	# O pai ajusta o zoom depois do _ready dos filhos. Na volta do
	# checkpoint já há imagem sob o fade antes do primeiro _process.
	if section == 6:
		_process.call_deferred(0.0)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	var center := camera.get_screen_center_position()
	var view := get_viewport_rect().size / camera.zoom
	var climb := clampf((room_height - center.y - view.y * 0.5) / maxf(1, room_height - view.y), 0, 1)
	var altitude := minf(1, (section - 1 + climb) / 5.0)
	# A aproximação gradual desloca o primeiro plano da pintura mais
	# depressa que as torres do horizonte, sem esticar a imagem.
	var width := maxf(view.x + 48, lerpf(948, 1060, altitude))
	# No heliponto o plano abre para 768 px. Revela a avenida sob a lua.
	if section == 6:
		width = view.x + 64.0
	var ratio := maxf(width / texture.get_width(), view.y / texture.get_height())
	scale = Vector2.ONE * ratio
	var margin := (texture.get_size() * ratio - view) * 0.5
	# A cúpula iluminada fica na janela esquerda do saguão.
	var shift := lerpf(0.98, -0.26, altitude) * margin.x - (center.x - 320) * 0.10
	position = center + Vector2(clampf(shift, -margin.x, margin.x), margin.y * (2 * altitude - 1))
