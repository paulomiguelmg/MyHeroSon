extends BossArena

## Tigre e Girafa usam a mesma largura durante o duelo e depois de abrir as saídas.
func _ready() -> void:
	_camera.zoom = Vector2.ONE * TABLET.BASE.x / fight_camera_limits.size.x
	super._ready()


func _fit_height() -> void:
	var height := roundi(get_viewport_rect().size.y / _camera.zoom.y)
	var extra := maxi(0, height - _vertical_limits.size.y)
	var margin := roundi(TABLET.FLOOR_MARGIN / _camera.zoom.y) if TABLET.enabled() else 0
	_camera.limit_bottom = _vertical_limits.end.y + clampi(
		margin - (_vertical_limits.end.y - _entry_floor_y), 0, extra
	)
	_camera.limit_top = _camera.limit_bottom - height
