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
## `scream` (asas bem abertas, grito sônico). Transições entre elas (para o
## voo não "pular" de pose): `tuck` (recolhe as asas antes do rasante),
## `arrive` (abre as asas freando), `land`/`takeoff` (pouso e decolagem),
## `scream_windup`/`scream_recover` (puxa e solta as asas no grito) e
## `hover_lean_fwd`/`hover_lean_back` (pairar inclinada ao se deslocar).
## Montadas por `tools/build_bat_motion.py`.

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
## Pairar inclinada para a frente / para trás (mesmo bater de asas).
const POSE_HOVER_LEAN_FWD: StringName = &"hover_lean_fwd"
const POSE_HOVER_LEAN_BACK: StringName = &"hover_lean_back"
## Recolhe as asas (pairar -> mergulho): antecipação do rasante.
const POSE_TUCK: StringName = &"tuck"
## Agachada -> pairar (decolagem) e o contrário (pouso). Usam a mesma
## origem da pose `landed` (tronco agachado, pés 15 px abaixo).
const POSE_TAKEOFF: StringName = &"takeoff"
const POSE_LAND: StringName = &"land"
## Puxa as asas e abre no grito / volta a pairar depois dele.
const POSE_SCREAM_WINDUP: StringName = &"scream_windup"
const POSE_SCREAM_RECOVER: StringName = &"scream_recover"
## Na decolagem e no pouso, a pose em pé (`takeoff` no fim, `land` no
## começo) tem o tronco esta distância (px) acima da origem agachada.
const STAND_TORSO_RISE: float = 50.0
## Poeira levantada no chão (pouso, decolagem, queda).
const DUST_COLOR: Color = Color(0.62, 0.6, 0.72, 0.85)
## Cor rosa da energia dela (olhos, núcleo, rastro e avisos).
const GLINT_COLOR: Color = Color(1.0, 0.35, 0.7)
const SPARK_COLOR: Color = Color(1.0, 0.75, 0.9)
## Rastro do mergulho: cópias da pose que somem (cor e tempo em s).
const AFTERIMAGE_COLOR: Color = Color(1.0, 0.4, 0.75, 0.55)
const AFTERIMAGE_TIME: float = 0.22
const DIVE_SIGHT_COLOR: Color = Color(1.0, 0.35, 0.7, 0.6)
const DIVE_SIGHT_LOCK_COLOR: Color = Color(1.0, 0.85, 0.95, 0.9)

@export_group("Voo")
## Altura (y global, centro do corpo) em que ele paira. Regra da luta: do
## chão o tiro reto do herói (~35 px acima dos pés, y 213) passa por baixo
## das botas (65 px abaixo do tronco, mais o sobe e desce); de cima do degrau
## (tiro em y ~141) ou pulando, acerta a hurtbox.
@export var hover_y: float = 120.0
## Sobe e desce de leve enquanto paira (px e voltas por segundo).
@export var hover_bob_amplitude: float = 8.0
@export var hover_bob_speed: float = 0.6
## Distância (px) na horizontal que ele mantém do herói.
@export var hover_offset: float = 130.0
@export var hover_speed: float = 130.0
## Aceleração (px/s²) do voo: ela ganha e perde velocidade aos poucos
## (com peso), em vez de parar ou arrancar seco.
@export var hover_accel: float = 520.0
## Perto do ponto de pairar ela vai freando (raio em px).
@export var hover_arrive_radius: float = 56.0
## Deriva lenta de um lado para o outro enquanto paira (px e voltas/s).
@export var hover_drift_amplitude: float = 6.0
@export var hover_drift_speed: float = 0.23
## Quanto (px) o corpo sobe em cada quadro do bater de asas: sobe na batida
## para baixo e desce quando as asas voltam (só no desenho).
@export var flap_lift: Array[float] = [0.0, 1.0, 1.0, 2.0, 1.0, 1.0]
## Velocidade (px/s) a partir da qual ela inclina o corpo na direção do voo,
## e abaixo da qual volta a ficar reta.
@export var lean_speed: float = 55.0
@export var lean_release_speed: float = 30.0
## O herói precisa passar esta distância (px) do outro lado para ela virar
## (evita ficar virando quando ele está quase embaixo).
@export var turn_dead_zone: float = 12.0
## Freada (px/s²) quando para para atacar (escorrega um pouquinho).
@export var attack_brake: float = 900.0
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
@export var eyes_point: Vector2 = Vector2(0, -17)
@export var mouth_point: Vector2 = Vector2(2, -6)

@export_group("Onda sonora")
@export var wave_scene: PackedScene
@export var wave_telegraph_time: float = 0.45
## Ângulos (graus) do leque em relação à direção do herói.
@export var wave_spread: Array[float] = [-22.0, 0.0, 22.0]
@export var enraged_wave_spread: Array[float] = [-36.0, -18.0, 0.0, 18.0, 36.0]
@export var wave_recover_time: float = 0.4
## Coice do grito: ela é empurrada para trás (px/s, freia com attack_brake).
@export var wave_recoil_speed: float = 70.0
## Distância (px) do tronco em que as ondas nascem.
@export var wave_spawn_distance: float = 12.0

@export_group("Rasante")
@export var dive_telegraph_time: float = 0.5
## Fim do aviso (s) com a mira já travada (a linha fica clara e para de
## seguir o herói): quem sai da linha nessa hora escapa.
@export var dive_lock_time: float = 0.18
@export var dive_speed: float = 420.0
## Dano do corpo durante o mergulho e a subida do rasante.
@export var dive_damage: int = 2
## A cada quantos rasantes ele pousa (e fica vulnerável no chão).
@export var dives_per_landing: int = 2
## Tempo (s) parado no chão depois de pousar.
@export var landed_time: float = 1.4
## Segurança: tempo máximo (s) de cada metade do rasante.
@export var dive_max_time: float = 1.5
## Antecipação: no fim do aviso ela recolhe as asas (tempo em s) e recua de
## leve, para trás e para cima (px/s).
@export var dive_tuck_time: float = 0.3
@export var dive_windup_speed: float = 45.0
## O mergulho começa a esta fração da velocidade e acelera (px/s²).
@export var dive_start_ratio: float = 0.45
@export var dive_accel: float = 2600.0
## No fundo ela faz a curva (px/s²) em vez de inverter seco, abre as asas
## (tempo da pose `arrive`, s) e vai freando ao chegar na altura de voo
## (distância em px; velocidade mínima em fração).
@export var dive_pullup_accel: float = 3000.0
@export var dive_open_time: float = 0.3
@export var dive_exit_brake_distance: float = 70.0
@export_range(0.0, 1.0) var dive_exit_min_ratio: float = 0.3
## O tronco não desce mais que isto (px) acima do chão no rasante: na pose
## do mergulho as botas ficam ~59 px abaixo do tronco, e assim a pose quase
## não entra no chão. O corpo (contato) ainda alcança o peito do herói em pé.
@export var dive_floor_clearance: float = 52.0

@export_group("Pouso e decolagem")
## Rasante de pouso: desce até o tronco ficar esta altura (px) acima do
## chão e assenta (pose `land`), assim a pose do mergulho não entra no chão.
@export var land_dive_height: float = 65.0
## Tempo (s) da pose do pouso (assentando) e da decolagem.
@export var land_time: float = 0.35
@export var takeoff_time: float = 0.6
## Na decolagem, quadro da pose `takeoff` em que as pernas empurram o chão
## (levanta poeira) e o impulso para cima (px/s) ao soltar do chão.
@export var takeoff_push_frame: int = 3
@export var takeoff_impulse: float = 150.0
## Antes de decolar, agacha mais (px) enquanto pisca o aviso.
@export var takeoff_crouch: float = 1.0
@export var dust_amount: int = 16
## Meia largura (px) da faixa de chão de onde sai a poeira.
@export var dust_half_width: float = 14.0

@export_group("Enxame (furioso)")
@export var minion_scene: PackedScene
@export var swarm_size: int = 3
## Máximo de morceguinhos vivos ao mesmo tempo.
@export var max_minions: int = 5
@export var swarm_telegraph_time: float = 0.6
## Distância (px) do tronco em que os morceguinhos aparecem.
@export var swarm_spawn_radius: float = 24.0

## Rasantes que faltam para o próximo pouso.
var dives_until_landing: int = 0
## Deslocamento extra (px, para baixo) do desenho: agachar, assentar.
var sink: float = 0.0

var _bob_phase: float = 0.0
var _drift_phase: float = 0.0
var _afterimage_timer: float = 0.0

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _dive_sight: Line2D = $DiveSight
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	setup_body_hitbox(contact_hitbox)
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


func _process(delta: float) -> void:
	super(delta)
	# Bater de asas: o corpo sobe na batida para baixo (só no desenho).
	var lift: float = 0.0
	if is_hovering_pose() and not flap_lift.is_empty():
		lift = flap_lift[_sprite.frame % flap_lift.size()]
	_sprite.position = Vector2(0.0, roundf(sink - lift))


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	move_and_slide()


## Troca a pose (animação) do sprite: POSE_HOVER, POSE_DIVE, POSE_LANDED...
## `duration` > 0 ajusta a velocidade para a animação durar esse tempo (s).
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


## Quadro atual da pose (para sincronizar efeitos com a animação).
func get_pose_frame() -> int:
	return _sprite.frame


## Congela/solta a animação (na derrota as asas param).
func freeze_pose(on: bool) -> void:
	if on:
		_sprite.pause()
	else:
		_sprite.play()


## Pairando, inclina o corpo na direção em que voa (para a frente ou para
## trás em relação a onde olha), mantendo o quadro do bater de asas. Também
## volta a pairar quando uma pose de transição (abrir asas...) termina.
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


## Poeira no chão em volta de `x` (pouso, decolagem, queda).
func spawn_dust(x: float, amount: int = -1) -> void:
	var dust := CPUParticles2D.new()
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.amount = amount if amount > 0 else dust_amount
	dust.lifetime = 0.55
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(dust_half_width, 1.0)
	dust.direction = Vector2.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 30.0
	dust.initial_velocity_max = 110.0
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


## Ponto onde ele quer pairar agora: ao lado do herói, na altura de voo,
## subindo e descendo e com uma deriva lenta de lado.
func get_hover_point(delta: float) -> Vector2:
	_bob_phase = fmod(_bob_phase + hover_bob_speed * delta, 1.0)
	_drift_phase = fmod(_drift_phase + hover_drift_speed * delta, 1.0)
	var bob: float = sin(_bob_phase * TAU) * hover_bob_amplitude
	var drift: float = sin(_drift_phase * TAU) * hover_drift_amplitude
	if target == null:
		return Vector2(global_position.x + drift, hover_y + bob)
	var side: float = signf(global_position.x - target.global_position.x)
	if side == 0.0:
		side = -float(facing)
	var x: float = target.global_position.x + side * hover_offset
	# Encostado numa borda: passa para o outro lado do herói.
	if x < arena_min_x or x > arena_max_x:
		x = target.global_position.x - side * hover_offset
	return Vector2(clampf(x + drift, arena_min_x, arena_max_x), hover_y + bob)


## Voa em linha reta até `point` (sem passar dele).
func fly_toward(point: Vector2, speed: float, delta: float) -> void:
	var to_point: Vector2 = point - global_position
	var step: float = speed * delta
	if to_point.length() <= step:
		velocity = to_point / delta
	else:
		velocity = to_point.normalized() * speed


## Voa até `point` com peso: acelera aos poucos (hover_accel) e vai
## freando ao chegar perto (hover_arrive_radius).
func steer_toward(point: Vector2, speed: float, delta: float) -> void:
	var to_point: Vector2 = point - global_position
	var distance: float = to_point.length()
	var desired := Vector2.ZERO
	if distance > 0.5:
		desired = to_point / distance * speed * minf(distance / hover_arrive_radius, 1.0)
	velocity = velocity.move_toward(desired, hover_accel * delta)


## Freia até parar (escorrega um pouco em vez de parar seco).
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
		wave.global_position = global_position + direction * wave_spawn_distance
		add_projectile(wave)


## Solta morceguinhos em volta do corpo (respeitando o máximo vivo).
func spawn_swarm() -> void:
	var alive: int = get_tree().get_nodes_in_group(MINION_GROUP).size()
	var count: int = mini(swarm_size, max_minions - alive)
	for i: int in count:
		var minion: Node2D = minion_scene.instantiate() as Node2D
		var angle: float = PI + PI * (float(i) + 0.5) / float(count)
		minion.global_position = global_position + Vector2.from_angle(angle) * swarm_spawn_radius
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
