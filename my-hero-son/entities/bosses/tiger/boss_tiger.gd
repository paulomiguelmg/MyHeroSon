class_name BossTiger
extends Boss

## Chefe Tigre. Este script é o "corpo": física, visual e atalhos.
## As decisões ficam nos estados (pasta states/), como no Player.
##
## A arte usa poses inteiras do atlas V3 e o deslocamento real.
## O relógio das poses continua sendo o AnimatedSprite2D.

const MUZZLE := Vector2(79, -43)
## A área de dano por contato é um pouco menor que o corpo (mais justo).
const CONTACT_SHRINK: float = 4.0
## Parado: respiração com a cauda balançando (laço).
const POSE_IDLE: StringName = &"idle"
## Virada de lado: abaixa o corpo um instante e vira.
const POSE_TURN: StringName = &"turn"
## Inclina e cai sobre as 4 patas (aviso da investida e do salto) e o contrário.
const POSE_DROP: StringName = &"drop"
const POSE_STAND_UP: StringName = &"stand_up"
## Abaixado sobre as 4 patas (parado) e correndo sobre as 4 patas (laço).
const POSE_CROUCH: StringName = &"crouch"
const POSE_RUN: StringName = &"run"
## No ar, esticado para a frente (salto e queda da apresentação).
const POSE_LEAP: StringName = &"leap"
## Pisão: se ergue com as garras no alto, segura tremendo, bate no chão e levanta.
const POSE_STOMP_RISE: StringName = &"stomp_rise"
const POSE_STOMP_HOLD: StringName = &"stomp_hold"
const POSE_STOMP_SLAM: StringName = &"stomp_slam"
## Levantar depois de bater no chão (pisão e pouso do salto).
const POSE_RECOVER: StringName = &"recover"
## Garra: ergue (aviso), corta e volta.
const POSE_CLAW_WINDUP: StringName = &"claw_windup"
const POSE_CLAW_STRIKE: StringName = &"claw_strike"
const POSE_CLAW_RECOVER: StringName = &"claw_recover"
## Derrota: desaba (o levantar ao contrário).
const POSE_COLLAPSE: StringName = &"collapse"
## Cor do brilho de aviso (âmbar, a cor das garras e da onda).
const GLINT_COLOR: Color = Color(1.0, 0.75, 0.25)
const SPARK_COLOR: Color = Color(1.0, 0.8, 0.45)
## Cor da poeira das faíscas de chão.
const DUST_COLOR: Color = Color(0.7, 0.68, 0.75)
## O recuo de um acerto desloca Miguel cerca de 50 px.
const JUMP_ZONE := 64.0
const JUMP_MEMORY := 1.6

@export_group("Comportamento")
## Pausa (s) entre ataques.
@export var idle_time: float = 0.34
@export var enraged_idle_time: float = 0.22
## Distância (px) em que prefere atacar com as garras.
@export var claw_range: float = 80.0
## Tempo (s) da apresentação depois de pousar (levanta e ruge).
@export var intro_time: float = 1.2
## Tempo (s) do rugido no fim da apresentação (garras no alto).
@export var intro_roar_time: float = 0.55
## Reação (s) antes de virar quando o herói passa para o outro lado.
@export var turn_delay: float = 0.15
## Duração (s) da pose de virada.
@export var turn_time: float = 0.14

@export_group("Postura")
## Colisão em pé e sobre 4 patas (origem nos pés).
@export var standing_body_size: Vector2 = Vector2(40, 100)
@export var all_fours_body_size: Vector2 = Vector2(56, 72)

@export_group("Investida")
@export var dash_telegraph_time: float = 0.5
@export var enraged_dash_telegraph_time: float = 0.35
@export var dash_speed: float = 414.0
## Tempo (s) para chegar à velocidade máxima (arrancada).
@export var dash_accel_time: float = 0.22
## Frenagem (px/s²) quando a corrida acaba sem bater: escorrega soltando poeira.
@export var dash_brake_decel: float = 900.0
@export var dash_damage: int = 3
## Segurança: tempo máximo (s) correndo.
@export var dash_max_time: float = 3.0
## Distância (px) que o corpo anda em um ciclo da corrida (11 quadros).
## A animação acelera junto com a velocidade para as patas não deslizarem.
@export var run_stride: float = 151.0
## Uma nuvem de poeira a cada tantos px de escorregão.
@export var skid_dust_spacing: float = 20.0
## Tempo (s) tonto depois de bater na parede.
@export var stun_time: float = 0.8
@export var stun_bounce_speed: float = 60.0
## Balanço (px) e ritmo (s) do corpo tonto, e estrelinhas sobre a cabeça.
@export var stun_wobble_distance: float = 2.0
@export var stun_wobble_period: float = 0.3
@export var stun_star_point: Vector2 = Vector2(37, -72)

@export_group("Salto")
@export var pounce_telegraph_time: float = 0.35
## Dano do corpo durante o bote (só no ar).
@export var pounce_damage: int = 3
@export var pounce_jump_velocity: float = 520.0
@export var pounce_max_horizontal_speed: float = 460.0
## Segurança: tempo máximo (s) no ar.
@export var pounce_max_time: float = 2.0
## Assentar (s) depois do pouso: janela para o herói bater.
@export var pounce_recover_time: float = 0.45
## Tremor de tela ao pousar (px, s).
@export var pounce_shake_strength: float = 3.0
@export var pounce_shake_time: float = 0.25
@export var shockwave_scene: PackedScene

@export_group("Pisão")
## Onda de energia que corre pelo chão (pule por cima).
@export var quake_wave_scene: PackedScene
## Aviso (s): se ergue com as garras no alto antes de bater.
@export var stomp_telegraph_time: float = 0.55
@export var enraged_stomp_telegraph_time: float = 0.42
## Descida (s) das garras até o chão (o impacto vem no fim).
@export var stomp_slam_time: float = 0.12
## Assentar (s) depois do pisão: janela para o herói bater.
@export var stomp_recover_time: float = 0.6
## Furioso: pausa (s) entre o primeiro impacto e o segundo aviso.
## O intervalo entre as duas ondas precisa dar tempo de pousar de um pulo.
@export var stomp_followup_time: float = 0.3
## Aviso (s) do segundo pisão (furioso), mais curto que o primeiro.
@export var stomp_followup_telegraph_time: float = 0.42
## Onde a onda nasce (px à frente da origem, nas mãos da pose do pisão).
@export var stomp_wave_offset_x: float = 36.0
## Onde brilha o aviso (nas garras erguidas da pose `stomp_rise`).
@export var stomp_glint_point: Vector2 = Vector2(53, -78)
@export var stomp_shake_strength: float = 4.0
@export var stomp_shake_time: float = 0.3

@export_group("Garras")
@export var claw_telegraph_time: float = 0.35
@export var claw_active_time: float = 0.15
@export var claw_recover_time: float = 0.35
@export var claw_lunge_speed: float = 190.0
var _claw_glint: BossGlint

@export_group("Impactos")
## Poeira grande (pisão, pouso, arrancada e frenagem).
@export var dust_scene: PackedScene
## Tremor de tela ao bater na parede na investida (px, s).
@export var wall_hit_shake_strength: float = 4.0
@export var wall_hit_shake_time: float = 0.3

var braced := false
var parrying := false
var parry_flash := 0.0
var warning := false
var aiming := false
var cannon := preload("res://entities/bosses/tiger/cannon.gd").new()
var marked := false
var ambush_aim := false
var mark := Vector2.ZERO
var _jump_origin := 0.0
var _jump_time := 0.0
var _jump_count := 0
var _jumping := false
var _on_all_fours: bool = false
## Animação que entra quando a atual acabar (vazio = nenhuma).
var _queued_pose: StringName = &""

@onready var roar := preload("res://entities/bosses/tiger/roar.gd").new()
@onready var armor = $Visual/Armor
@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var claw_hitbox: HitboxComponent = $ClawHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _sprite_base_position: Vector2 = _sprite.position
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _contact_shape: CollisionShape2D = $ContactHitbox/CollisionShape2D
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	add_child(roar)
	flash_target = armor
	shake_target = _visual
	for child: Node in _state_machine.get_children():
		var state: BossTigerState = child as BossTigerState
		if state:
			state.boss = self
	setup_body_hitbox(contact_hitbox)
	($Hurtbox as GuardHurtbox).guard_check = _parry_shot
	set_claw_active(false)
	_apply_posture()
	set_facing(facing)
	_state_label.visible = show_state_label
	_sprite.animation_finished.connect(_on_animation_finished)
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()
	if get_parent() is BossArena:
		get_parent().ready.connect(_position_for_entry, CONNECT_ONE_SHOT)


## A sala posiciona Miguel depois do _ready dos filhos. O Tigre deve
## começar a queda do lado oposto, inclusive na entrada do Vértice.
func _position_for_entry() -> void:
	if is_queued_for_deletion() or not target:
		return
	var center_x := (get_parent() as BossArena).fight_camera_limits.get_center().x
	if target.global_position.x > center_x and global_position.x > center_x:
		global_position.x = 2 * center_x - global_position.x
		face_target()


func _physics_process(delta: float) -> void:
	_watch_jumps(delta)
	parry_flash = move_toward(parry_flash, 0.0, delta * 7.0)
	_state_machine.physics_update(delta)
	move_and_slide()
	armor.advance(delta)
	if roar.visible:
		roar.align(armor.motion)
	if is_instance_valid(_claw_glint):
		_claw_glint.global_position = _claw_tip()
	_align_claws()
	queue_redraw()


## Observa o início de saltos reais durante o duelo. Não lê comandos,
## não conta o ataque de abertura e esquece a sequência ao mudar de lugar.
func _watch_jumps(delta: float) -> void:
	if not is_instance_valid(target) or last_attack == &"":
		return
	var x := target.global_position.x
	_jump_time -= delta
	if absf(x - _jump_origin) > JUMP_ZONE or _jump_time <= 0.0:
		_jump_count = 0
	var jumping := target.get_state_name() == PlayerState.JUMP
	if jumping and not _jumping:
		if _jump_count == 0:
			_jump_origin = x
		_jump_count = mini(_jump_count + 1, 2)
		_jump_time = JUMP_MEMORY
	_jumping = jumping


func consume_repeated_jumps() -> bool:
	if _jump_count < 2:
		return false
	# O último salto ainda é a referência. Repetir o bote exige outro salto.
	_jump_count = 1
	return true


## A mira e o corpo descrevem a mesma curva, travada ao fincar as garras.
static func ambush_point(start: Vector2, end: Vector2, u: float) -> Vector2:
	return Vector2(lerpf(start.x, end.x, 1.0 - pow(1.0 - u, 3.0)), lerpf(start.y, end.y, u * u))


## As manoplas cobrem a linha baixa de frente. Espada, costas e tiros
## altos continuam livres. A direção vem do projétil, não de Miguel.
func _parry_shot(hit: HitboxComponent) -> bool:
	if not parrying or hit.global_position.y < global_position.y - 56.0:
		return false
	var shot := hit.get_parent() as Projectile
	if not shot:
		return false
	var dx := shot.aim_direction.x if shot.aim_direction != Vector2.ZERO else float(shot.direction)
	if dx * facing >= -0.1:
		return false
	parry_flash = 1.0
	spawn_sparks(to_world_point(Vector2(33, -32)), Vector2(facing, -0.6), SPARK_COLOR, 5)
	return true


func _claw_tip() -> Vector2:
	return to_world_point(armor.claw_tip())


func warn_claw() -> void:
	_claw_glint = BossGlint.create(GLINT_COLOR)
	get_parent().add_child(_claw_glint)
	_claw_glint.global_position = _claw_tip()
	Audio.play(WARN_SOUND, _claw_glint.global_position)


## O corte varre a frente do tronco. As pontas do rastro são só luz.
func _align_claws() -> void:
	if not claw_hitbox.active:
		return
	claw_hitbox.position = armor.strike_center() * Vector2(facing, 1)


func _draw() -> void:
	if parrying:
		# Três lâminas de energia acompanham a proteção do antebraço.
		for i in 3:
			var offset := 4.0 * i
			var a := Vector2((25 + offset) * facing, -8 - offset)
			var b := Vector2((41 + offset) * facing, -30 - offset)
			var c := Vector2((32 + offset) * facing, -53 - offset)
			var blade := PackedVector2Array([a, b, c])
			draw_polyline(blade, Color(1, .36, .04, .38), 4.0, true)
			draw_polyline(blade, SPARK_COLOR.lerp(Color.WHITE, parry_flash), 1.2 + parry_flash, true)
	if marked:
		var end := to_local(mark)
		var amber := Color(1, .63, .13, .65)
		if ambush_aim:
			var start := Vector2(0, -32)
			var count := ceili((absf(end.x) + end.y - start.y) / 16.0)
			for i in count:
				var a := ambush_point(start, end, float(i) / count)
				var b := ambush_point(start, end, (i + .6) / count)
				draw_line(a, b, amber, 1.6, true)
		else:
			draw_dashed_line(Vector2(0, -32), end, amber, 1.6, 9.0)
		for side in [-1, 1]:
			draw_line(end + Vector2(side * 24, -7), end + Vector2(side * 12, -1), GLINT_COLOR, 3.0)
		draw_line(end - Vector2(15, 2), end + Vector2(15, -2), Color.WHITE, 2.0)
	if aiming and warning and armor.barrel >= .95:
		var start := MUZZLE * Vector2(facing, 1)
		var direction := Vector2(facing, 0)
		draw_dashed_line(start, start + direction * 800, Color(1, .65, .15, .56), 1.5, 7.0)


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction
	claw_hitbox.position.x = absf(claw_hitbox.position.x) * direction


## Ativa os avisos visuais da pose atual.
func set_telegraph(on: bool) -> void:
	warning = on


func set_claw_active(on: bool) -> void:
	claw_hitbox.active = on
	if on:
		claw_hitbox.reset_hits()
		Audio.play(&"slash", global_position)


## Em pé (padrão) ou sobre as 4 patas (investida). Troca a colisão; a pose
## fica por conta do estado (para poder ter transição).
func set_on_all_fours(on: bool) -> void:
	if on == _on_all_fours:
		return
	_on_all_fours = on
	_apply_posture()


func is_on_all_fours() -> bool:
	return _on_all_fours


## Pose do sprite (uma das POSE_*). Não reinicia se já estiver tocando.
func set_pose(pose: StringName) -> void:
	_queued_pose = &""
	if _sprite.animation != pose or not _sprite.is_playing():
		_sprite.play(pose)


## Toca `pose` do começo e, quando acabar, emenda `then` (se houver).
## `duration` > 0 ajusta a velocidade para a animação durar esse tempo (s).
func play_pose(pose: StringName, then: StringName = &"", duration: float = 0.0) -> void:
	_sprite.speed_scale = 1.0
	if duration > 0.0:
		var frames: SpriteFrames = _sprite.sprite_frames
		var natural: float = frames.get_frame_count(pose) / frames.get_animation_speed(pose)
		_sprite.speed_scale = natural / duration
	_sprite.play(pose)
	_sprite.frame = 0
	_queued_pose = then


func get_pose() -> StringName:
	return _sprite.animation


## Velocidade da animação (1 = normal). A corrida usa para casar a passada.
func set_pose_speed(scale_value: float) -> void:
	_sprite.speed_scale = scale_value


## Casa a animação de corrida com a velocidade real (patas presas ao chão).
func sync_run_animation(speed: float) -> void:
	var frames: SpriteFrames = _sprite.sprite_frames
	var cycle_fps: float = frames.get_animation_speed(POSE_RUN) / frames.get_frame_count(POSE_RUN)
	# ciclos por segundo pedidos pela velocidade ÷ ciclos por segundo da animação
	_sprite.speed_scale = (absf(speed) / run_stride) / cycle_fps


## Desloca o desenho (px) sem mexer na física (balanço do tonto).
func set_sprite_offset(offset: Vector2) -> void:
	_sprite.position = _sprite_base_position + offset.round()


## Durante a investida o corpo machuca (fora dela, encostar não).
func set_dash_damage(on: bool) -> void:
	set_body_attack(dash_damage if on else 0)


## Durante o bote (no ar) o corpo machuca.
func set_pounce_damage(on: bool) -> void:
	set_body_attack(pounce_damage if on else 0)


func set_visual_visible(on: bool) -> void:
	_visual.visible = on


func spawn_shockwaves() -> void:
	if shockwave_scene == null:
		return
	for direction: int in [-1, 1]:
		var wave: Projectile = shockwave_scene.instantiate() as Projectile
		wave.direction = direction
		wave.global_position = global_position
		add_projectile(wave)


## Pisão: bate no chão. Tremor, poeira, faíscas e a onda que corre pelo chão
## para o lado em que ele olha.
func stomp_impact() -> void:
	request_screen_shake(stomp_shake_strength, stomp_shake_time)
	shake(2.0, 0.15)
	var hands: Vector2 = to_world_point(Vector2(stomp_wave_offset_x, 0.0))
	spawn_dust(hands)
	spawn_sparks(hands + Vector2(0.0, -2.0), Vector2(facing, -1.0), SPARK_COLOR, 10)
	spawn_sparks(hands + Vector2(0.0, -2.0), Vector2(-facing, -1.0), DUST_COLOR, 6)
	spawn_quake_wave()


## Solta a onda de energia pelo chão, das mãos para a frente.
func spawn_quake_wave() -> Projectile:
	if quake_wave_scene == null:
		return null
	var wave: Projectile = quake_wave_scene.instantiate() as Projectile
	wave.direction = facing
	wave.global_position = to_world_point(Vector2(stomp_wave_offset_x, 0.0))
	add_projectile(wave)
	return wave


## Nuvem de poeira grande num ponto do chão (mundo).
func spawn_dust(point: Vector2, direction: int = 0) -> void:
	if dust_scene == null:
		return
	var dust: OneShotEffect = dust_scene.instantiate() as OneShotEffect
	dust.global_position = point
	if direction != 0:
		dust.face(direction)
	get_parent().add_child(dust)


## Pousou de um salto: tremor e poeira nos pés.
func land_impact() -> void:
	request_screen_shake(pounce_shake_strength, pounce_shake_time)
	shake(2.0, 0.12)
	spawn_dust(global_position)
	for side: int in [-1, 1]:
		spawn_sparks(global_position + Vector2(side * 16.0, -2.0), Vector2(side, -0.6), DUST_COLOR, 6)


## Bateu na parede na investida: tremor forte e faíscas na parede.
func wall_impact() -> void:
	request_screen_shake(wall_hit_shake_strength, wall_hit_shake_time)
	spawn_sparks(to_world_point(Vector2(all_fours_body_size.x / 2.0, -36.0)), Vector2(-facing, -0.5), SPARK_COLOR, 12)


func _apply_posture() -> void:
	var size: Vector2 = all_fours_body_size if _on_all_fours else standing_body_size
	# As formas ficam com a base nos pés (origem do chefe).
	for shape_node: CollisionShape2D in [_body_shape, _hurtbox_shape, _contact_shape]:
		var rect: RectangleShape2D = shape_node.shape as RectangleShape2D
		var shrink: float = CONTACT_SHRINK if shape_node == _contact_shape else 0.0
		rect.size = size - Vector2(shrink, shrink)
		shape_node.position = Vector2(0.0, -size.y / 2.0)


func _on_animation_finished() -> void:
	if _queued_pose != &"":
		var next: StringName = _queued_pose
		_queued_pose = &""
		_sprite.speed_scale = 1.0
		_sprite.play(next)


func _on_died() -> void:
	_state_machine.transition_to(BossTigerState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)


## Mede a arena pela colisão na altura dos apoios, acima da porta.
func wall_limit(side: int) -> float:
	# Uma varredura longa com test_move perde precisão no ponto de contato.
	var origin := global_position + Vector2.UP * 120.0
	var query := PhysicsRayQueryParameters2D.create(
		origin, origin + Vector2.RIGHT * side * 1200.0, collision_mask, [get_rid()]
	)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return global_position.x
	var point: Vector2 = hit.position
	return point.x - side * (all_fours_body_size.x * 0.5 + safe_margin)
