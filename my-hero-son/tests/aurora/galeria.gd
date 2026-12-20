extends Node2D
## Comparação na escala da campanha. Alterna os grupos e espelha a cada volta.

const BASE: FormData = preload("res://data/forms/base_form.tres")
const POSES := [
	"idle", "run", "jump", "fall", "wall_jump", "wall_slide", "hurt", "dash",
	"shoot", "shoot_run", "shoot_air", "shoot_wall", "slash_1", "slash_2", "slash_3", "slash_air"
]
const TITLES := [
	"Parado", "Corrida", "Salto", "Queda", "Salto na parede", "Na parede", "Dano", "Dash",
	"Tiro", "Tiro correndo", "Tiro aéreo", "Tiro na parede", "Corte 1", "Corte 2", "Corte 3", "Giro aéreo"
]
const PAGE_TIME := 3.0
# A segunda linha reserva o diâmetro do giro sem mudar a escala do herói.
const ROW_SPLIT := 162
const CENTERS := [79, 237, 395, 557]
var _elapsed := 0.0
var _cards: Array[AnimatedSprite2D] = []
var _labels: Array[Label] = []


func _ready() -> void:
	for i in POSES.size():
		var top := i / 4 % 2 == 0
		var origin := Vector2(CENTERS[i % 4], 110 if top else 304)
		var pose := AnimatedSprite2D.new()
		pose.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pose.sprite_frames = BASE.sprite_frames
		pose.animation = POSES[i]
		pose.position = origin
		if POSES[i] == "slash_air":
			pose.position.y -= 22
		pose.scale = Vector2.ONE / BASE.sprite_density
		pose.offset = Vector2(0, -32 * BASE.sprite_density)
		add_child(pose)
		_cards.append(pose)
		var label := Label.new()
		label.text = TITLES[i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size = Vector2(160, 20)
		label.position = Vector2(origin.x - 80, 132 if top else 340)
		label.add_theme_font_size_override("font_size", 11)
		add_child(label)
		_labels.append(label)
	_update_poses()


func _process(delta: float) -> void:
	_elapsed += delta
	_update_poses()


func _update_poses() -> void:
	var page := int(_elapsed / PAGE_TIME)
	var time := fmod(_elapsed, PAGE_TIME)
	for i in _cards.size():
		var pose := _cards[i]
		pose.visible = page % 2 == i / 8
		_labels[i].visible = pose.visible
		if not pose.visible:
			continue
		pose.flip_h = page % 4 >= 2
		# A ponta do sabre e a cauda dos jatos precisam de espaço em lados opostos.
		var shift := 0
		if pose.animation == &"dash":
			shift = 18
		elif pose.animation == &"slash_air":
			shift = 8
		elif pose.animation.begins_with("slash_"):
			shift = -17
		pose.position.x = CENTERS[i % 4] + (-shift if pose.flip_h else shift)
		var fps := BASE.sprite_frames.get_animation_speed(pose.animation)
		pose.frame = int(time * fps) % BASE.sprite_frames.get_frame_count(pose.animation)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("101729"))
	for i in 8:
		var top := i < 4
		var center := Vector2(CENTERS[i % 4], 110 if top else 304)
		var corner := Vector2((i % 4) * 158, 0 if top else ROW_SPLIT)
		var size := Vector2(166 if i % 4 == 3 else 158, ROW_SPLIT if top else 360 - ROW_SPLIT)
		draw_rect(Rect2(corner + Vector2.ONE, size - Vector2(2, 2)), Color("27324c"))
		draw_line(center - Vector2(64, 0), center + Vector2(64, 0), Color("536381"))
