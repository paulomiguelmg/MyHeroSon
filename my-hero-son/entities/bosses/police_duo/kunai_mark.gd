class_name KunaiMark
extends Node2D

## Durante a preparação, as lâminas ficam suspensas sobre a faixa
## atingida. Cada grupo real ocupa o lugar delas quando começa a cair.
var height := 0.0
var release := 0.0
var count := 1
var duration: float = 0.5

var _time: float = 0.0


static func create(mark_duration: float) -> KunaiMark:
	var mark: KunaiMark = KunaiMark.new()
	mark.duration = mark_duration
	mark.z_index = 4
	return mark


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _time >= release:
		return
	var pull := smoothstep(0.0, release, _time)
	for i in count:
		var x := (i - (count - 1) * .5) * Kunai.CLUSTER_GAP
		draw_set_transform(Vector2(x, -height + 16.0 * (1.0 - pull)), PI * .5)
		Kunai.draw_blade(self, true, false)
	draw_set_transform(Vector2.ZERO)
