class_name BossEagle
extends Boss

## Chefe Águia: robô-águia que domina o céu da base aérea. Voa com peso
## (acelera e freia aos poucos, inclina o corpo na direção do voo) e ataca
## do alto. Três ataques, todos com antecipação e recuperação:
## - Mergulho de garras: sobe bem acima do herói, ergue as asas (aviso), uma
##   linha e uma marca no chão seguem o herói e travam; ela despenca em linha
##   reta com as garras e fica presa no chão um instante (janela de dano).
## - Penas-lâmina: sobe, ergue as asas (brilho nas pontas) e, numa batida,
##   solta um leque de penas que vêm do alto na direção do herói.
## - Ventania: vai para um lado da arena e bate as asas sem parar; o vento
##   empurra o herói para a borda do outro lado, onde caem penas.
## Furiosa: tempos mais curtos e ataques emendados (dois mergulhos seguidos,
## duas rajadas de penas, ventania que termina num mergulho).
## A origem é o tronco (ela voa). Arte (PixelLab, fiel ao conceito 1 do dono)
## montada por `tools/build_eagle_boss.py`.

const TELEGRAPH_COLOR: Color = Color(1.0, 0.45, 0.4)
## Altura (px) do peito do herói acima dos pés (alvo das penas).
const TARGET_CHEST_HEIGHT: float = 26.0
## Presa no chão, o tronco fica esta altura (px) acima do chão (a pose `stuck`
## corta as garras nessa linha; ver STUCK_GROUND no build_eagle_boss.py).
const STUCK_GROUND: float = 54.0
## Distância (px) do tronco até a ponta das garras na pose do mergulho.
const TALON_DEPTH: float = 61.0
const POSE_HOVER: StringName = &"hover"
const POSE_HOVER_LEAN_FWD: StringName = &"hover_lean_fwd"
const POSE_HOVER_LEAN_BACK: StringName = &"hover_lean_back"
## Ergue as asas (aviso de todos os ataques) e o contrário.
const POSE_WINGS_UP: StringName = &"wings_up"
const POSE_WINGS_SETTLE: StringName = &"wings_settle"
## Mergulho: asas erguidas em "V" e garras abertas para baixo.
const POSE_STRIKE: StringName = &"strike"
## Garras cravadas no chão (presa, se debatendo).
const POSE_STUCK: StringName = &"stuck"
## Batida forte: das asas erguidas até a pose normal.
const POSE_BEAT: StringName = &"beat"
## Bater de asas sem parar (ventania).
const POSE_GUST: StringName = &"gust"
const DUST_COLOR: Color = Color(0.62, 0.62, 0.7, 0.85)
## Dourado das placas das asas (avisos e faíscas) e azul do olho.
const GLINT_COLOR: Color = Color(1.0, 0.8, 0.35)
const EYE_COLOR: Color = Color(0.55, 0.85, 1.0)
const SPARK_COLOR: Color = Color(1.0, 0.88, 0.6)
const AFTERIMAGE_COLOR: Color = Color(1.0, 0.8, 0.4, 0.5)
const AFTERIMAGE_TIME: float = 0.22
const SIGHT_COLOR: Color = Color(1.0, 0.75, 0.3, 0.55)
const SIGHT_LOCK_COLOR: Color = Color(1.0, 0.95, 0.8, 0.95)

@export_group("Voo")
## Altura (y global, tronco) em que ela paira. Do chão o tiro reto do herói
## (y ~213) passa por baixo da hurtbox; de cima do degrau (y ~141) ou
## pulando, acerta.
@export var hover_y: float = 114.0
@export var hover_bob_amplitude: float = 6.0
@export var hover_bob_speed: float = 0.5
## Distância (px) na horizontal que ela mantém do herói.
@export var hover_offset: float = 140.0
@export var hover_speed: float = 140.0
## Aceleração (px/s²) do voo (com peso) e raio (px) em que freia ao chegar.
@export var hover_accel: float = 520.0
@export var hover_arrive_radius: float = 56.0
@export var hover_drift_amplitude: float = 6.0
@export var hover_drift_speed: float = 0.2
## Velocidade (px/s) a partir da qual inclina o corpo, e abaixo da qual endireita.
@export var lean_speed: float = 55.0
@export var lean_release_speed: float = 30.0
@export var turn_dead_zone: float = 12.0
## Freada (px/s²) quando para para atacar.
@export var attack_brake: float = 900.0
## Até onde ela vai na horizontal e o chão da arena (y global).
@export var arena_min_x: float = 64.0
@export var arena_max_x: float = 576.0
@export var floor_y: float = 248.0

@export_group("Comportamento")
@export var idle_time: float = 1.0
@export var enraged_idle_time: float = 0.6
@export var intro_time: float = 0.4
## Chegada: despenca do alto na pose do mergulho e abre as asas na altura de voo.
@export var intro_dive_distance: float = 240.0
@export var intro_dive_speed: float = 520.0
@export var afterimage_interval: float = 0.035
@export var impact_shake_strength: float = 3.0
@export var impact_shake_time: float = 0.3

@export_group("Avisos")
## Pontos do corpo (olhando para a direita, em volta do tronco) onde brilham
## os avisos: olho, garras e pontas das asas.
@export var eye_point: Vector2 = Vector2(-2, -27)
@export var talons_point: Vector2 = Vector2(0, 56)
@export var wing_tip_point: Vector2 = Vector2(46, -30)

@export_group("Mergulho de garras")
## Altura (y global, tronco) de onde ela mira o mergulho.
@export var dive_height: float = 20.0
@export var dive_rise_speed: float = 230.0
@export var dive_rise_max_time: float = 1.3
## Aviso (asas erguidas, linha e marca no chão seguindo o herói). Nos últimos
## `dive_lock_time` a mira trava: quem sai da linha escapa.
@export var dive_telegraph_time: float = 0.75
@export var enraged_dive_telegraph_time: float = 0.55
@export var dive_lock_time: float = 0.25
## Enquanto mira, ela acompanha o herói de lado (px/s), sem passar dele.
@export var dive_track_speed: float = 90.0
@export var dive_speed: float = 560.0
@export var dive_start_ratio: float = 0.35
@export var dive_accel: float = 2600.0
@export var dive_max_time: float = 1.2
## Presa no chão (janela de dano) e, no fim, o aviso de que vai se soltar.
@export var stuck_time: float = 1.6
@export var enraged_stuck_time: float = 1.1
@export var stuck_warn_time: float = 0.35
## Ao se soltar, sobe com este impulso (px/s) durante a batida de asas (s).
@export var pullout_speed: float = 240.0
@export var pullout_time: float = 0.35
## Furiosa: quantos mergulhos seguidos.
@export var enraged_dive_chain: int = 2

@export_group("Penas-lâmina")
@export var feather_scene: PackedScene
## De onde ela solta as penas: alto e um pouco ao lado do herói.
@export var feather_y: float = 34.0
@export var feather_offset: float = 90.0
@export var feather_rise_max_time: float = 1.1
@export var feather_telegraph_time: float = 0.6
@export var enraged_feather_telegraph_time: float = 0.45
## Ângulos (graus) do leque em volta da direção do peito do herói.
@export var feather_spread: Array[float] = [-26.0, -13.0, 0.0, 13.0, 26.0]
@export var feather_recover_time: float = 0.5
## Furiosa: segunda rajada (mirada de novo no herói) depois deste tempo (s).
@export var feather_volley_gap: float = 0.4
## Distância (px) do tronco em que as penas nascem.
@export var feather_spawn_distance: float = 14.0
@export var feather_recoil_speed: float = 60.0

@export_group("Ventania")
@export var wind_scene: PackedScene
## Altura e distância da parede (px) em que ela fica batendo as asas.
@export var gale_y: float = 120.0
@export var gale_wall_margin: float = 40.0
@export var gale_move_max_time: float = 1.4
@export var gale_telegraph_time: float = 0.6
@export var gale_time: float = 2.6
@export var enraged_gale_time: float = 3.0
## Força do vento (px/s). O herói corre a 135: contra o vento ainda anda.
@export var gale_force: float = 90.0
## Penas caindo na faixa da borda para onde o vento empurra (largura em px):
## uma a cada `gale_feather_interval` s; se o herói estiver na faixa, cai
## em cima dele.
@export var gale_zone_width: float = 150.0
@export var gale_feather_interval: float = 0.3
@export var enraged_gale_feather_interval: float = 0.2
@export var gale_feather_speed: float = 170.0
@export var gale_feather_damage: int = 1
## Y global de onde as penas da ventania caem (abaixo do teto).
@export var gale_feather_top: float = -40.0
@export var gale_recover_time: float = 0.45
@export var dust_amount: int = 18

## Ventania ativa (o nó de vento na arena) ou null.
var wind: WindZone

var _bob_phase: float = 0.0
var _drift_phase: float = 0.0
var _afterimage_timer: float = 0.0

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var talon_hitbox: HitboxComponent = $TalonHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _sight: Line2D = $DiveSight
@onready var _mark: Line2D = $DiveMark
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	setup_body_hitbox(contact_hitbox)
	flash_target = _visual
	shake_target = _visual
	talon_hitbox.active = false
	hide_dive_sight()
	for child: Node in _state_machine.get_children():
		var state: BossEagleState = child as BossEagleState
		if state:
			state.boss = self
	set_facing(facing)
	_state_label.visible = show_state_label
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	move_and_slide()


## Troca a pose (animação). `duration` > 0 faz a animação durar esse tempo (s).
func play_pose(pose: StringName, duration: float = 0.0) -> void:
	if not _sprite.sprite_frames.has_animation(pose):
		return
	if _sprite.animation != pose or not _sprite.is_playing():
		_sprite.play(pose)
	_sprite.speed_scale = 1.0
	if duration > 0.0:
		var frames: int = _sprite.sprite_frames.get_frame_count(pose)
		var fps: float = _sprite.sprite_frames.get_animation_speed(pose)
		_sprite.speed_scale = float(frames) / (fps * duration)


## Pose "lógica": as variações inclinadas do pairar contam como POSE_HOVER.
func get_pose() -> StringName:
	if is_hovering_pose():
		return POSE_HOVER
	return _sprite.animation


func is_hovering_pose() -> bool:
	var pose: StringName = _sprite.animation
	return pose == POSE_HOVER or pose == POSE_HOVER_LEAN_FWD or pose == POSE_HOVER_LEAN_BACK


func is_pose_finished() -> bool:
	return not _sprite.is_playing()


func freeze_pose(on: bool) -> void:
	if on:
		_sprite.pause()
	else:
		_sprite.play()


## Pairando, inclina o corpo na direção do voo (mantendo o quadro do bater
## de asas). Também volta a pairar quando uma pose de transição termina.
func update_flight_pose() -> void:
	if not is_hovering_pose():
		if is_pose_finished():
			play_pose(POSE_HOVER)
		return
	var along: float = velocity.x * facing
	var pose: StringName = _sprite.animation
	if along > lean_speed:
		pose = POSE_HOVER_LEAN_FWD
	elif along < -lean_speed:
		pose = POSE_HOVER_LEAN_BACK
	elif absf(along) < lean_release_speed:
		pose = POSE_HOVER
	if pose != _sprite.animation:
		var frame: int = _sprite.frame
		var progress: float = _sprite.frame_progress
		_sprite.play(pose)
		_sprite.set_frame_and_progress(frame, progress)


## Rastro do mergulho: cópias douradas da pose que somem (chamar a cada quadro).
func update_afterimages(delta: float) -> void:
	_afterimage_timer -= delta
	if _afterimage_timer > 0.0:
		return
	_afterimage_timer = afterimage_interval
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	ghost.offset = _sprite.offset
	ghost.scale = _visual.scale
	ghost.modulate = AFTERIMAGE_COLOR
	ghost.global_position = _sprite.global_position
	get_parent().add_child(ghost)
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, AFTERIMAGE_TIME)
	tween.tween_callback(ghost.queue_free)


## Linha da mira do mergulho (do corpo até `point`, no chão) e a marca no
## chão. `locked` = travada (fica clara).
func show_dive_sight(point: Vector2, locked: bool) -> void:
	var color: Color = SIGHT_LOCK_COLOR if locked else SIGHT_COLOR
	_sight.points = PackedVector2Array([to_local(global_position + Vector2(0.0, TALON_DEPTH)), to_local(point)])
	_sight.default_color = color
	_sight.visible = true
	_mark.global_position = point
	_mark.default_color = color
	_mark.visible = true


func hide_dive_sight() -> void:
	_sight.visible = false
	_mark.visible = false


## Impacto forte (garras no chão, chegada): tremor no corpo e na tela.
func heavy_impact() -> void:
	shake(impact_shake_strength, impact_shake_time)
	request_screen_shake(impact_shake_strength, impact_shake_time)


## Poeira no chão em volta de `x`.
func spawn_dust(x: float, amount: int = -1) -> void:
	var dust := CPUParticles2D.new()
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.amount = amount if amount > 0 else dust_amount
	dust.lifetime = 0.55
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(16.0, 1.0)
	dust.direction = Vector2.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 30.0
	dust.initial_velocity_max = 120.0
	dust.gravity = Vector2(0.0, 120.0)
	dust.damping_min = 60.0
	dust.damping_max = 120.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 3.0
	dust.color = DUST_COLOR
	dust.z_index = 4
	dust.global_position = Vector2(x, floor_y - 1.0)
	dust.finished.connect(dust.queue_free)
	get_parent().add_child(dust)
	dust.emitting = true


## Ponto onde ela quer pairar: ao lado do herói, na altura de voo, subindo
## e descendo e com uma deriva lenta.
func get_hover_point(delta: float) -> Vector2:
	_bob_phase = fmod(_bob_phase + hover_bob_speed * delta, 1.0)
	_drift_phase = fmod(_drift_phase + hover_drift_speed * delta, 1.0)
	var bob: float = sin(_bob_phase * TAU) * hover_bob_amplitude
	var drift: float = sin(_drift_phase * TAU) * hover_drift_amplitude
	if target == null:
		return Vector2(global_position.x + drift, hover_y + bob)
	var x: float = target.global_position.x + get_side() * hover_offset
	if x < arena_min_x or x > arena_max_x:
		x = target.global_position.x - get_side() * hover_offset
	return Vector2(clampf(x + drift, arena_min_x, arena_max_x), hover_y + bob)


## De que lado do herói ela está (1 = à direita dele, -1 = à esquerda).
func get_side() -> float:
	if target == null:
		return -float(facing)
	var side: float = signf(global_position.x - target.global_position.x)
	return side if side != 0.0 else -float(facing)


## Voa em linha reta até `point` (sem passar dele).
func fly_toward(point: Vector2, speed: float, delta: float) -> void:
	var to_point: Vector2 = point - global_position
	if to_point.length() <= speed * delta:
		velocity = to_point / delta
	else:
		velocity = to_point.normalized() * speed


## Voa até `point` com peso: acelera aos poucos e freia ao chegar perto.
func steer_toward(point: Vector2, speed: float, delta: float) -> void:
	var to_point: Vector2 = point - global_position
	var distance: float = to_point.length()
	var desired := Vector2.ZERO
	if distance > 0.5:
		desired = to_point / distance * speed * minf(distance / hover_arrive_radius, 1.0)
	velocity = velocity.move_toward(desired, hover_accel * delta)


func brake(delta: float, deceleration: float = -1.0) -> void:
	var amount: float = deceleration if deceleration > 0.0 else attack_brake
	velocity = velocity.move_toward(Vector2.ZERO, amount * delta)


## Vira para o herói só quando ele passa um pouco para o outro lado.
func face_target_lazy() -> void:
	if target == null:
		return
	var dx: float = target.global_position.x - global_position.x
	if absf(dx) > turn_dead_zone:
		set_facing(int(signf(dx)))


func get_target_point() -> Vector2:
	if target == null:
		return global_position + Vector2(facing * 100.0, 100.0)
	return target.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT)


## X do herói dentro da área em que ela voa.
func get_target_x() -> float:
	var x: float = target.global_position.x if target else global_position.x
	return clampf(x, arena_min_x, arena_max_x)


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction


## Aviso visual de ataque: fica avermelhada.
func set_telegraph(on: bool) -> void:
	_visual.self_modulate = TELEGRAPH_COLOR if on else Color.WHITE
	for child: Node in _visual.get_children():
		(child as CanvasItem).self_modulate = _visual.self_modulate


## Brilho nas pontas das duas asas.
func glint_wing_tips() -> void:
	spawn_glint(wing_tip_point, GLINT_COLOR)
	spawn_glint(Vector2(-wing_tip_point.x, wing_tip_point.y), GLINT_COLOR)


## Leque de penas-lâmina na direção do peito do herói.
func throw_feathers() -> void:
	var base: Vector2 = (get_target_point() - global_position).normalized()
	for angle: float in feather_spread:
		var direction: Vector2 = base.rotated(deg_to_rad(angle))
		_spawn_feather(global_position + direction * feather_spawn_distance, direction, -1.0, -1)


## Uma pena caindo reta do alto em `x` (ventania).
func drop_feather(x: float) -> void:
	_spawn_feather(Vector2(x, gale_feather_top), Vector2.DOWN, gale_feather_speed, gale_feather_damage)


## Começa a ventania: um vento (WindZone) do tamanho da arena que empurra na
## direção `push` (1 = para a direita), sumindo depois de `duration` s.
func start_wind(push: int, duration: float) -> void:
	stop_wind()
	wind = wind_scene.instantiate() as WindZone
	wind.position = Vector2(arena_min_x - 48.0, -74.0)
	wind.size = Vector2(arena_max_x - arena_min_x + 96.0, floor_y + 74.0)
	wind.force = push * gale_force
	wind.gust_time = duration
	wind.calm_time = 999.0
	wind.ramp_time = 0.3
	add_projectile(wind)


func stop_wind() -> void:
	if is_instance_valid(wind):
		wind.queue_free()
	wind = null


func _spawn_feather(point: Vector2, direction: Vector2, speed: float, damage: int) -> void:
	var feather: Projectile = feather_scene.instantiate() as Projectile
	feather.aim_direction = direction
	feather.direction = int(signf(direction.x)) if direction.x != 0.0 else facing
	feather.rotation = direction.angle()
	if speed > 0.0:
		feather.speed = speed
	if damage > 0:
		feather.set(&"damage", damage)
	feather.global_position = point
	add_projectile(feather)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)


func _on_died() -> void:
	_state_machine.transition_to(BossEagleState.DEAD)
