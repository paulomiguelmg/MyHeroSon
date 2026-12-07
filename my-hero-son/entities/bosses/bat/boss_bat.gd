class_name BossBat
extends Boss

## Chefe Morcego: robô humanoide com asas mecânicas que fica voando.
## - Paira de lado para o herói (nunca bem em cima, para dar para atirar
##   pulando ou de cima de um degrau) e sobe e desce de leve.
## - Onda sonora: leque de ondas que atravessam paredes e plataformas.
## - Rasante: guincha (aviso), trava a mira e mergulha em diagonal; volta
##   a subir em "V". A cada poucos rasantes ele pousa e fica um tempo no
##   chão, vulnerável.
## - Furioso: solta um enxame de morceguinhos que perseguem o herói.
## A origem do Morcego é o centro do corpo (ele voa; os pés não importam).
## Arte: robô-morcego fêmea (PixelLab). Poses: `hover` (asas batendo),
## `dive` (mergulho, asas fechadas), `landed` (agachada no chão) e
## `scream` (asas bem abertas, grito sônico).

const TELEGRAPH_COLOR: Color = Color(1.0, 0.4, 0.4)
## Altura (px) do peito do herói acima dos pés (alvo das ondas e do rasante).
const TARGET_CHEST_HEIGHT: float = 26.0
## Grupo dos morceguinhos (somem quando o chefe é derrotado).
const MINION_GROUP: StringName = &"bat_minion"
## Velocidade da animação das asas na hora do enxame (1 = normal).
const WING_FLAP_FAST_SCALE: float = 2.5
const POSE_HOVER: StringName = &"hover"
const POSE_DIVE: StringName = &"dive"
const POSE_LANDED: StringName = &"landed"
## Chegada: freia depois do mergulho e abre as asas (toca uma vez).
const POSE_ARRIVE: StringName = &"arrive"
## Grito sônico (leque de ondas): asas bem abertas, boca brilhando.
const POSE_SCREAM: StringName = &"scream"
## Cor rosa da energia dela (olhos, núcleo, rastro e avisos).
const GLINT_COLOR: Color = Color(1.0, 0.35, 0.7)
const SPARK_COLOR: Color = Color(1.0, 0.75, 0.9)
## Rastro do mergulho: cópias da pose que somem (cor e tempo em s).
const AFTERIMAGE_COLOR: Color = Color(1.0, 0.4, 0.75, 0.55)
const AFTERIMAGE_TIME: float = 0.22
const DIVE_SIGHT_COLOR: Color = Color(1.0, 0.35, 0.7, 0.6)
const DIVE_SIGHT_LOCK_COLOR: Color = Color(1.0, 0.85, 0.95, 0.9)

@export_group("Voo")
## Altura (y global, centro do corpo) em que ele paira.
@export var hover_y: float = 110.0
## Sobe e desce de leve enquanto paira (px e voltas por segundo).
@export var hover_bob_amplitude: float = 8.0
@export var hover_bob_speed: float = 0.6
## Distância (px) na horizontal que ele mantém do herói.
@export var hover_offset: float = 150.0
@export var hover_speed: float = 130.0
## Até onde ele pode ir na horizontal (bordas da arena, com folga).
@export var arena_min_x: float = 56.0
@export var arena_max_x: float = 584.0
## Y global do chão da arena (onde ele pousa).
@export var floor_y: float = 248.0

@export_group("Comportamento")
@export var idle_time: float = 1.1
@export var enraged_idle_time: float = 0.7
@export var intro_time: float = 0.4
## Chegada como míssil: entra na diagonal pelo alto, de asas fechadas, e para
## na altura de voo. Distância (px, na horizontal e na vertical) e velocidade.
@export var intro_dive_distance: float = 230.0
@export var intro_dive_speed: float = 520.0
## Intervalo (s) entre as cópias do rastro de míssil.
@export var afterimage_interval: float = 0.035
## Tremor ao frear na chegada e ao pousar (px, s).
@export var arrive_shake_strength: float = 2.5
@export var arrive_shake_time: float = 0.3

@export_group("Avisos")
## Olhos e boca (olhando para a direita, em volta da origem no tronco),
## onde brilham os avisos de ataque.
@export var eyes_point: Vector2 = Vector2(0, -27)
@export var mouth_point: Vector2 = Vector2(4, -10)

@export_group("Onda sonora")
@export var wave_scene: PackedScene
@export var wave_telegraph_time: float = 0.45
## Ângulos (graus) do leque em relação à direção do herói.
@export var wave_spread: Array[float] = [-22.0, 0.0, 22.0]
@export var enraged_wave_spread: Array[float] = [-36.0, -18.0, 0.0, 18.0, 36.0]
@export var wave_recover_time: float = 0.4

@export_group("Rasante")
@export var dive_telegraph_time: float = 0.5
## Fim do aviso (s) com a mira já travada (a linha fica clara e para de
## seguir o herói): quem sai da linha nessa hora escapa.
@export var dive_lock_time: float = 0.18
@export var dive_speed: float = 420.0
## A cada quantos rasantes ele pousa (e fica vulnerável no chão).
@export var dives_per_landing: int = 2
## Tempo (s) parado no chão depois de pousar.
@export var landed_time: float = 1.4
## Segurança: tempo máximo (s) de cada metade do rasante.
@export var dive_max_time: float = 1.5

@export_group("Enxame (furioso)")
@export var minion_scene: PackedScene
@export var swarm_size: int = 3
## Máximo de morceguinhos vivos ao mesmo tempo.
@export var max_minions: int = 5
@export var swarm_telegraph_time: float = 0.6

## Rasantes que faltam para o próximo pouso.
var dives_until_landing: int = 0

var _bob_phase: float = 0.0
var _afterimage_timer: float = 0.0

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _dive_sight: Line2D = $DiveSight
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	flash_target = _visual
	shake_target = _visual
	hide_dive_sight()
	dives_until_landing = dives_per_landing
	for child: Node in _state_machine.get_children():
		var state: BossBatState = child as BossBatState
		if state:
			state.boss = self
	set_facing(facing)
	_state_label.visible = show_state_label
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	move_and_slide()


## Troca a pose (animação) do sprite: POSE_HOVER, POSE_DIVE ou POSE_LANDED.
func play_pose(pose: StringName) -> void:
	if _sprite.animation != pose and _sprite.sprite_frames.has_animation(pose):
		_sprite.play(pose)


func get_pose() -> StringName:
	return _sprite.animation


## A pose atual terminou de tocar (para poses que não repetem, como a chegada).
func is_pose_finished() -> bool:
	return not _sprite.is_playing()


## Rastro de míssil: chame a cada quadro enquanto ela mergulha. Deixa
## cópias rosadas da pose atual que somem.
func update_afterimages(delta: float) -> void:
	_afterimage_timer -= delta
	if _afterimage_timer > 0.0:
		return
	_afterimage_timer = afterimage_interval
	var texture: Texture2D = _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	var ghost := Sprite2D.new()
	ghost.texture = texture
	ghost.offset = _sprite.offset
	ghost.scale = _visual.scale
	ghost.modulate = AFTERIMAGE_COLOR
	ghost.global_position = _sprite.global_position
	get_parent().add_child(ghost)
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, AFTERIMAGE_TIME)
	tween.tween_callback(ghost.queue_free)


## Linha da mira do rasante (do corpo até `point`). `locked` = travada.
func show_dive_sight(point: Vector2, locked: bool) -> void:
	_dive_sight.points = PackedVector2Array([Vector2.ZERO, to_local(point)])
	_dive_sight.default_color = DIVE_SIGHT_LOCK_COLOR if locked else DIVE_SIGHT_COLOR
	_dive_sight.visible = true


func hide_dive_sight() -> void:
	_dive_sight.visible = false


## Impacto forte (chegada, pouso): tremor no corpo e na tela.
func heavy_impact() -> void:
	shake(arrive_shake_strength, arrive_shake_time)
	request_screen_shake(arrive_shake_strength, arrive_shake_time)


## Ponto onde ele quer pairar agora: ao lado do herói, na altura de voo.
func get_hover_point(delta: float) -> Vector2:
	_bob_phase = fmod(_bob_phase + hover_bob_speed * delta, 1.0)
	var bob: float = sin(_bob_phase * TAU) * hover_bob_amplitude
	if target == null:
		return Vector2(global_position.x, hover_y + bob)
	var side: float = signf(global_position.x - target.global_position.x)
	if side == 0.0:
		side = -float(facing)
	var x: float = target.global_position.x + side * hover_offset
	# Encostado numa borda: passa para o outro lado do herói.
	if x < arena_min_x or x > arena_max_x:
		x = target.global_position.x - side * hover_offset
	return Vector2(clampf(x, arena_min_x, arena_max_x), hover_y + bob)


## Voa em linha reta até `point` (sem passar dele).
func fly_toward(point: Vector2, speed: float, delta: float) -> void:
	var to_point: Vector2 = point - global_position
	var step: float = speed * delta
	if to_point.length() <= step:
		velocity = to_point / delta
	else:
		velocity = to_point.normalized() * speed


## Peito do herói (alvo das ondas e do rasante).
func get_target_point() -> Vector2:
	if target == null:
		return global_position + Vector2(facing * 100.0, 100.0)
	return target.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT)


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction


## Aviso visual de ataque: fica avermelhado.
func set_telegraph(on: bool) -> void:
	_visual.self_modulate = TELEGRAPH_COLOR if on else Color.WHITE
	for child: Node in _visual.get_children():
		(child as CanvasItem).self_modulate = _visual.self_modulate


## Asas batendo rápido (preparando o enxame) ou no ritmo normal.
func set_fast_flap(on: bool) -> void:
	_sprite.speed_scale = WING_FLAP_FAST_SCALE if on else 1.0


func set_visual_visible(on: bool) -> void:
	_visual.visible = on


## Leque de ondas sonoras na direção do herói.
func emit_sonic_waves() -> void:
	var base: Vector2 = (get_target_point() - global_position).normalized()
	var spread: Array[float] = enraged_wave_spread if is_enraged() else wave_spread
	for angle: float in spread:
		var wave: Projectile = wave_scene.instantiate() as Projectile
		var direction: Vector2 = base.rotated(deg_to_rad(angle))
		wave.aim_direction = direction
		wave.direction = int(signf(direction.x)) if direction.x != 0.0 else facing
		wave.rotation = direction.angle()
		wave.global_position = global_position + direction * 20.0
		add_projectile(wave)


## Solta morceguinhos em volta do corpo (respeitando o máximo vivo).
func spawn_swarm() -> void:
	var alive: int = get_tree().get_nodes_in_group(MINION_GROUP).size()
	var count: int = mini(swarm_size, max_minions - alive)
	for i: int in count:
		var minion: Node2D = minion_scene.instantiate() as Node2D
		var angle: float = PI + PI * (float(i) + 0.5) / float(count)
		minion.global_position = global_position + Vector2.from_angle(angle) * 36.0
		minion.set(&"target", target)
		minion.add_to_group(MINION_GROUP)
		get_parent().add_child(minion)


func count_minions() -> int:
	return get_tree().get_nodes_in_group(MINION_GROUP).size()


## Na derrota, os morceguinhos estouram junto.
func clear_minions() -> void:
	for minion: Node in get_tree().get_nodes_in_group(MINION_GROUP):
		if minion.has_method(&"burst"):
			minion.call(&"burst")
		else:
			minion.queue_free()


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)


func _on_died() -> void:
	_state_machine.transition_to(BossBatState.DEAD)
