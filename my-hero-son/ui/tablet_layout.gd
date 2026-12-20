extends RefCounted
## A janela pertence ao Xogot. Adapte a superfície do jogo ao espaço que ele entregar.
## --ipad reproduz o mesmo caminho no Godot desktop, sem mudar o project.godot.

const BASE := Vector2i(640, 360)
const MAX_HEIGHT := 512
## Faixa para os polegares em salas mais baixas que a janela, em unidades do jogo.
const FLOOR_MARGIN := 68


static func _ios() -> bool:
	return OS.has_feature("ios") or OS.get_name() == "iOS"


static func enabled() -> bool:
	return _ios() or "--ipad" in OS.get_cmdline_user_args()


static func configure(window: Window) -> void:
	if not enabled():
		return
	var fit := _fit.bind(window)
	if not window.size_changed.is_connected(fit):
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		_fit(window)
		window.size_changed.connect(fit)


static func _fit(window: Window) -> void:
	if window.size.x <= 0:
		return
	# Preservar toda a largura das arenas. A altura extra mostra mais cenário.
	# Em janelas muito estreitas ou ultralargas não revelar portas fora da sala.
	var height := float(BASE.x) * window.size.y / window.size.x
	var target := Vector2i(BASE.x, MAX_HEIGHT) if height > MAX_HEIGHT else BASE
	var aspect := Window.CONTENT_SCALE_ASPECT_EXPAND if height >= BASE.y and height <= MAX_HEIGHT \
			else Window.CONTENT_SCALE_ASPECT_KEEP
	if window.content_scale_size != target:
		window.content_scale_size = target
	if window.content_scale_aspect != aspect:
		window.content_scale_aspect = aspect


static func safe_rect(view: Viewport) -> Rect2:
	var bounds := view.get_visible_rect()
	if not _ios():
		return bounds
	var safe := DisplayServer.get_display_safe_area()
	if not safe.has_area():
		return bounds
	# A área segura vem em pixels da tela. O HUD trabalha em unidades da janela.
	var screen := view.get_screen_transform()
	var inner := bounds.intersection(screen.affine_inverse() * Rect2(safe))
	return inner if inner.has_area() else bounds
