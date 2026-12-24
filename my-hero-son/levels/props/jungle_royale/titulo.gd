extends CanvasLayer

## Identidade visual independente das chaves de sala e de salvamento.
const TITLES := {
	"room_jungle_01": "Recepção",
	"room_jungle_02": "Salão de Apostas",
	"room_jungle_03": "Sala VIP",
	"room_jungle_04": "Jardim Imperial",
	"room_jungle_05": "Cofre",
}


func _ready() -> void:
	var room := get_parent().scene_file_path.get_file().get_basename()
	if not TITLES.has(room):
		return
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("071c2df0")
	style.border_color = Color("deb876")
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	var title := Label.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	font.font_weight = 700
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("ffe6b5"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "%s   ·   %s" % [room.right(2), TITLES[room]]
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(title)
	card.custom_minimum_size.x = 194
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	var margin := 72 if Room.TABLET.enabled() else 24
	card.offset_top -= margin
	card.offset_bottom -= margin
	card.modulate.a = 0
	var tween := create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.22)
	tween.tween_interval(1.5)
	tween.tween_property(card, "modulate:a", 0.0, 0.42)
	tween.tween_callback(card.queue_free)
