class_name FieldSupport
extends PanelContainer

## O rádio acompanha uma saída pelo mapa. A entrega exige chão livre e coleta.
const DROP := preload("res://levels/props/health_drop.tscn")
const GLOW := preload("res://assets/sprites/props/checkpoint_glow.png")
const TABLET := preload("res://ui/tablet_layout.gd")
const BRIEFINGS := {
	"room_city_01": "Espere o Vigia errar o soco. Aí ataque!",
	"room_jungle_01": "A flor mira em você. Continue se movendo.",
	"room_police_01": "Miguel, há reféns na central. Procure por eles.",
	"room_mine_01": "Cuidado com os mineiros. Mantenha distância.",
	"room_airbase_01": "Tem drones na patrulha. Olhe para cima.",
	"room_tower_01": "A torre tem sentinelas. Cuidado com os tiros.",
}
const SURFACES := HealthDrop.WORLD_LAYER | HealthDrop.PLATFORM_LAYER
const DROP_DISTANCE := 48.0

var _hero: Player
var _briefing := ""
var _delay := 0.35
var _fade: Tween
@onready var _sender: Label = $Row/Text/Sender
@onready var _line: Label = $Row/Text/Line
@onready var _portrait: AtlasTexture = $Row/Portrait.texture


func start(hero: Player, departure: String) -> void:
	_hero = hero
	for label: Label in [_sender, _line]:
		label.add_theme_font_override("font", ThemeDB.fallback_font)
		label.add_theme_constant_override("outline_size", 0)
	if not departure.is_empty():
		_briefing = BRIEFINGS.get(departure.get_file().get_basename(), "Estou com você, filho. Temos uma cura de reserva.")
	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)


func _physics_process(delta: float) -> void:
	var health := _hero.get_health()
	if health.is_dead():
		hide()
		set_physics_process(false)
		return
	_delay -= delta
	if _delay > 0.0:
		return
	if health.current_health * 3 <= health.max_health and _hero.is_on_floor() and _hero.can_attack():
		# Não gastar a entrega no vazio, dentro de uma parede ou durante o recuo.
		for side: int in [_hero.facing, -_hero.facing]:
			var point := _landing(side)
			if point.is_finite():
				_dispatch(point)
				return
		_delay = 0.2
	if not _briefing.is_empty():
		_transmit(_briefing, false)
		_briefing = ""


func _landing(side: int) -> Vector2:
	var space := _hero.get_world_2d().direct_space_state
	var origin := _hero.global_position - Vector2(0, 18)
	var target := origin + Vector2(DROP_DISTANCE * side, 0)
	var view := TABLET.safe_rect(get_viewport()).grow(-14)
	if not view.has_point(_hero.get_canvas_transform() * target):
		return Vector2.INF
	var path := PhysicsRayQueryParameters2D.create(origin, target, SURFACES)
	if not space.intersect_ray(path).is_empty():
		return Vector2.INF
	# Precisa haver apoio também no caminho entre o herói e a cápsula.
	var floor_point := Vector2.INF
	for step: int in range(1, 4):
		var sample := origin.lerp(target, step / 3.0)
		var down := PhysicsRayQueryParameters2D.create(sample, sample + Vector2(0, 26), SURFACES)
		var floor_hit := space.intersect_ray(down)
		if floor_hit.is_empty() or floor_hit.normal.y > -0.8:
			return Vector2.INF
		floor_point = floor_hit.position
	var top := floor_point - Vector2(0, 52)
	var clearance := PhysicsRayQueryParameters2D.create(top, target, SURFACES)
	clearance.hit_from_inside = true
	return top if space.intersect_ray(clearance).is_empty() else Vector2.INF


func _dispatch(point: Vector2) -> void:
	_hero.hq_kit_available = false
	set_physics_process(false)
	var kit := DROP.instantiate() as HealthDrop
	var glow := Sprite2D.new()
	glow.texture = GLOW
	glow.show_behind_parent = true
	glow.position.y = -6
	kit.add_child(glow)
	_hero.get_parent().add_child(kit)
	kit.global_position = point
	kit.create_tween().tween_property(glow, "scale", Vector2(0.48, 0.48), 0.4)
	_transmit("Mandei uma cápsula de cura. Força, filho!", true)


func _transmit(line: String, father: bool) -> void:
	if _fade:
		_fade.kill()
	_portrait.region = Rect2(0 if father else 627, 0, 627, 724)
	_sender.text = "PAI   /   OFICINA" if father else "MÃE   /   COMANDO"
	_sender.add_theme_color_override("font_color", StationPanel.AMBER if father else StationPanel.ACCENT)
	_line.text = line
	reset_size()
	_fit()
	show()
	modulate.a = 0
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, 0.15)
	_fade.tween_interval(3.3)
	_fade.tween_property(self, "modulate:a", 0.0, 0.25)
	_fade.tween_callback(hide)


func _fit() -> void:
	var safe := TABLET.safe_rect(get_viewport())
	var hint := get_parent().get_node_or_null("ControlsHint") as Control
	var y := 30 if hint and hint.visible else 5
	position = Vector2(safe.get_center().x - size.x * 0.5, safe.position.y + y).round()
