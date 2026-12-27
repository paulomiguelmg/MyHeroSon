class_name Player
extends CharacterBody2D

## Jogador. Cuida do input "guardado" (jump buffer), do coyote time e da
## Forma atual. A lógica de cada movimento fica nos estados (pasta states/).
##
## Ordem de cada frame de física:
##   1. guarda o aperto de pulo (buffer)
##   2. o estado atual decide a velocidade (ou troca de estado)
##   3. correção de quina (escorrega 1-4 px se só a quina bloqueia)
##   4. move_and_slide()
##   5. atualiza chão/coyote com o resultado do movimento

## Distância (px) usada para detectar parede ao lado.
const WALL_CHECK_DISTANCE: float = 4.0
## Quanto o "olho" do greybox se desloca para indicar a direção.
const EYE_OFFSET: float = 3.0
const EYE_HEIGHT: float = 6.0
## Qual animação do SpriteFrames toca em cada estado.
const STATE_ANIMATIONS: Dictionary[StringName, StringName] = {
	&"Idle": &"idle",
	&"Run": &"run",
	&"Jump": &"jump",
	&"Fall": &"fall",
	&"Dash": &"dash",
	&"WallSlide": &"wall_slide",
	&"WallJump": &"wall_jump",
	&"Hurt": &"hurt",
	&"Swoop": &"swoop",
	&"WallClimb": &"wall_climb",
	&"Glide": &"glide",
	&"Charge": &"charge",
}
## Se a Forma não tiver a animação do estado, usa esta no lugar.
const ANIMATION_FALLBACKS: Dictionary[StringName, StringName] = {
	&"swoop": &"dash",
	&"wall_climb": &"wall_slide",
	&"glide": &"fall",
	&"charge": &"dash",
}
## Pose de tiro de cada estado (o braço vira canhão). Estados fora daqui
## (dash, dano) não mudam de pose ao atirar.
const SHOOT_ANIMATIONS: Dictionary[StringName, StringName] = {
	&"Idle": &"shoot",
	&"Run": &"shoot_run",
	&"Jump": &"shoot_air",
	&"Fall": &"shoot_air",
	&"WallSlide": &"shoot_wall",
	&"WallJump": &"shoot_air",
	&"WallClimb": &"shoot_wall",
}

## Periscópio: animação de subir (pescoço esticando) e de descer.
## Só toca se a Forma tiver essas animações (hoje, a Girafa).
const PERISCOPE_UP: StringName = &"periscope"
const PERISCOPE_DOWN: StringName = &"periscope_down"
## Pose de mira com o rifle (Forma com FormData.sniper), parado no chão.
const RIFLE_AIM: StringName = &"aim"
## Estados em que a pose de mira aparece (parede, dash e dano mantêm a pose própria).
const RIFLE_STATES: Array[StringName] = [PlayerState.IDLE, PlayerState.RUN, PlayerState.JUMP, PlayerState.FALL]

## Cor do "piscar" quando a troca de Forma é negada.
const DENIED_FLASH_COLOR: Color = Color(1.0, 0.25, 0.25)
const DENIED_FLASH_TIME: float = 0.25
## Pisca (s) enquanto está invencível depois de apanhar.
const INVINCIBLE_BLINK_TIME: float = 0.12
const INVINCIBLE_ALPHA: float = 0.3
## Tolerância (s) em que o dash ainda "conta" depois de acabar (ex.: para
## quebrar um bloco logo que o dash termina encostado nele).
const DASH_IMPACT_GRACE: float = 0.1
## Tag de habilidade da escalada (ver FormData.climb_speed).
const WALL_CLIMB_ABILITY: StringName = &"wall_climb"
## Tag de habilidade do planar (ver FormData.glide_fall_speed).
const GLIDE_ABILITY: StringName = &"glide"
## Tremor de tela (força, s) quando o mergulho de garras toca o chão.
const DIVE_LAND_SHAKE: Vector2 = Vector2(2.0, 0.12)
## Pulinho (px/s, para cima) dos inimigos empurrados pela investida.
const CHARGE_KNOCKBACK_LIFT: float = 120.0
## Quanto (px) a área que procura parede lisa encolhe em cima e embaixo,
## para não contar o chão ou o teto encostados como parede.
const WALL_PROBE_INSET: float = 2.0
## Máximo de corpos olhados ao procurar a parede encostada.
const WALL_PROBE_MAX_RESULTS: int = 8
## Sons do herói: dano, morte e a investida batendo.
const HURT_SOUND: StringName = &"hurt"
const DEATH_SOUND: StringName = &"death"
const CHARGE_IMPACT_SOUND: StringName = &"horn_hit"
## Som do corpo acertando alguém (rasante e investida).
const SWOOP_HIT_SOUND: StringName = &"swoop_hit"
## Grupo do herói (inimigos como a torre acham o alvo por ele).
const GROUP: StringName = &"player"
## Cria ações de input que faltarem num project.godot antigo (ex.: Xogot).
const InputDefaults: GDScript = preload("res://entities/player/input_defaults.gd")

@export_group("Tolerâncias")
## Tempo (s) em que ainda dá para pular depois de sair da borda.
@export var coyote_time: float = 0.1
## Tempo (s) em que um aperto de pulo antecipado fica guardado.
@export var jump_buffer_time: float = 0.12
## Tempo (s) em que ainda dá para dar wall-jump depois de soltar a parede
## (ex.: apertou para longe da parede um instante antes do pulo).
@export var wall_coyote_time: float = 0.1
## Correção de quina: ao bater a cabeça (ou o corpo, no ar) só na quina de
## um bloco, o herói escorrega até `corner_correction_px` para passar.
@export var corner_correction_enabled: bool = true
@export_range(0, 8) var corner_correction_px: int = 4
## "Flutuada" no topo do pulo: segurando o pulo, a gravidade fica menor
## enquanto a velocidade vertical estiver perto de zero.
@export var apex_hang_enabled: bool = true
## Abaixo desta velocidade vertical (px/s, para cima ou para baixo) é "topo".
@export var apex_hang_threshold: float = 50.0
## Gravidade no topo (1 = normal).
@export_range(0.1, 1.0) var apex_gravity_multiplier: float = 0.5
## Queda rápida: segurar para baixo caindo aumenta a gravidade e a
## velocidade máxima de queda.
@export var fast_fall_enabled: bool = true
@export var fast_fall_gravity_multiplier: float = 1.5
@export var fast_fall_speed_multiplier: float = 1.3
@export_group("Impacto")
## Congelada curtinha (hit-stop) ao tomar dano e ao acertar. O tempo de
## cada golpe corpo a corpo vem do `MeleeAttackData.hit_stop`.
@export var hit_stop_enabled: bool = true
@export var hit_stop_hurt_time: float = 0.06
## Hit-stop da investida da Forma Rinoceronte ao acertar alguém.
@export var hit_stop_charge_time: float = 0.05
## Velocidade do jogo durante o hit-stop. Não usar 0: algum código divide
## pelo delta (ex.: o Morcego) e quebraria.
@export_range(0.01, 1.0) var hit_stop_time_scale: float = 0.05
## Tremor de tela (px, s) ao tomar dano e no tiro de carga máxima.
@export var hurt_shake: Vector2 = Vector2(4.0, 0.25)
@export var charged_shot_shake: Vector2 = Vector2(2.0, 0.15)
@export_group("Poses de ataque")
## Quanto tempo (s) a pose de tiro fica depois de cada tiro.
@export var shoot_pose_time: float = 0.3
@export_group("")
## Só a primeira Forma vem liberada; as outras dependem do GameState.
@export var require_form_unlocks: bool = false
## Mostra o nome do estado em cima do herói (ajuda a depurar).
@export var show_state_label: bool = false

## Forma atual (quem decide é o FormComponent; o Player só aplica).
var form: FormData
## 1 = olhando para a direita, -1 = para a esquerda.
var facing: int = 1
var air_dashes_left: int = 0
## Uma entrega do QG por saída pelo mapa. Não persiste no save nem na morte.
var hq_kit_available := false
## Verdadeiro durante um dash-jump: no ar, anda na velocidade do dash.
var is_dash_jumping: bool = false
## Ainda pode dar rasante neste pulo (volta ao tocar o chão).
var swoop_ready: bool = true

var _coyote_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_side: int = 0
## Velocidade de queda logo antes de tocar o chão (para a poeira do pouso).
var _fall_speed_before_move: float = 0.0
var _was_on_floor: bool = true
var _hit_stop_active: bool = false
## Hora (ms, tempo real) em que o hit-stop atual acaba.
var _hit_stop_end_msec: int = 0
## Conta os pedidos: só o timer do último pedido devolve a velocidade normal.
var _hit_stop_serial: int = 0
var _jump_buffer_timer: float = 0.0
var _can_cut_jump: bool = false
var _current_state_name: StringName = &""
var _blink_timer: float = 0.0
var _dash_impact_timer: float = 0.0
## Espera até poder dar outra investida (s).
var _charge_cooldown_timer: float = 0.0
## A investida acertou alguém neste golpe (o estado Charge para).
var _charge_impact: bool = false
var _shoot_pose_timer: float = 0.0
## Inclinação do tronco em radianos. A sola, a colisão e o movimento não recuam.
const CANNON_KICK := [0.027, 0.064, 0.128]
const CANNON_RECOVERY := 19.0
var _slash_pose_timer: float = 0.0
## Animação do golpe atual (vem do MeleeAttackData).
var _slash_animation: StringName = &""
var _was_periscope: bool = false
## Tempo que falta da animação do pescoço descendo.
var _periscope_down_timer: float = 0.0

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _body: ColorRect = $Body
@onready var _eye: ColorRect = $Body/Eye
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _sprite_offset: Vector2 = _sprite.offset
@onready var _state_label: Label = $StateLabel
@onready var _state_machine: StateMachine = $StateMachine
@onready var _form_component: FormComponent = $FormComponent
@onready var _health: HealthComponent = $HealthComponent
@onready var _hurtbox: HurtboxComponent = $Hurtbox
@onready var _hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _buster: BusterComponent = $Buster
@onready var _melee: MeleeComponent = $Melee
@onready var _sniper: SniperComponent = $Sniper
@onready var _periscope: PeriscopeComponent = $Periscope
@onready var _swoop_hitbox: HitboxComponent = $SwoopHitbox
@onready var _swoop_shape: CollisionShape2D = $SwoopHitbox/CollisionShape2D
@onready var _movement_fx: MovementFxComponent = $MovementFx
@onready var _sfx: PlayerSfxComponent = $Sfx


func _ready() -> void:
	add_to_group(GROUP)
	_state_label.visible = show_state_label
	InputDefaults.ensure_actions()
	_form_component.require_unlocks = require_form_unlocks
	apply_form(_form_component.get_current_form())
	air_dashes_left = form.max_air_dashes
	_form_component.form_changed.connect(apply_form)
	_form_component.form_change_denied.connect(_on_form_change_denied)
	for child: Node in _state_machine.get_children():
		var state: PlayerState = child as PlayerState
		if state:
			state.player = self
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_died)
	_health.health_changed.connect(_on_health_changed)
	_buster.fired.connect(_on_fired)
	_sniper.fired.connect(_on_fired)
	_melee.swung.connect(_on_swung)
	_melee.cancelled.connect(_on_swing_cancelled)
	_melee.dive_landed.connect(_on_dive_landed)
	_melee.impact.connect(_on_melee_impact)
	_swoop_hitbox.hit_landed.connect(_on_body_hit)
	_movement_fx.player = self
	_movement_fx.sprite = _sprite
	_sfx.player = self
	_sfx.sprite = _sprite
	# O dano do herói soa aqui (hurt), não na hurtbox.
	_hurtbox.hit_sound = &""
	EventBus.player_health_changed.emit.call_deferred(_health.current_health, _health.max_health)


func _physics_process(delta: float) -> void:
	_update_invincibility_blink(delta)
	if _health.is_dead():
		return
	_update_jump_buffer(delta)
	_handle_form_input()
	_state_machine.physics_update(delta)
	_apply_melee_lock()
	_apply_dive()
	_apply_aim_lock()
	_apply_corner_correction(delta)
	_fall_speed_before_move = velocity.y
	move_and_slide()
	if is_dashing() or is_charging():
		_dash_impact_timer = DASH_IMPACT_GRACE
	else:
		_dash_impact_timer = maxf(_dash_impact_timer - delta, 0.0)
	_update_ground_status(delta)
	_wall_coyote_timer = maxf(_wall_coyote_timer - delta, 0.0)
	_charge_cooldown_timer = maxf(_charge_cooldown_timer - delta, 0.0)
	_shoot_pose_timer = maxf(_shoot_pose_timer - delta, 0.0)
	if _sprite.skew != 0.0:
		_sprite.skew *= exp(-CANNON_RECOVERY * delta)
		if absf(_sprite.skew) < 0.0001 or not showing_cannon():
			_sprite.skew = 0.0
	_slash_pose_timer = maxf(_slash_pose_timer - delta, 0.0)
	_update_periscope_pose(delta)
	_update_animation()
	_update_locomotion_animation()
	# Na pose de mira o rifle se materializa na mão; fora dela, some.
	_sniper.show_rifle(_sprite.visible and _sprite.animation == RIFLE_AIM)
	_movement_fx.physics_update(delta)
	_sfx.physics_update(delta)


func _exit_tree() -> void:
	# A sala pode recomeçar no meio de um hit-stop: o jogo volta ao normal.
	if _hit_stop_active:
		Engine.time_scale = 1.0
		_hit_stop_active = false


## Aplica uma Forma: tamanho da colisão, visual e atributos.
func apply_form(new_form: FormData) -> void:
	_sprite.skew = 0.0
	form = new_form
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = form.body_size
	_collision_shape.shape = shape
	_collision_shape.position = Vector2(0.0, -form.body_size.y / 2.0)
	_body.size = form.body_size
	_body.position = Vector2(-form.body_size.x / 2.0, -form.body_size.y)
	_body.color = form.placeholder_color
	var hurt_shape: RectangleShape2D = RectangleShape2D.new()
	hurt_shape.size = form.hurtbox_size
	_hurtbox_shape.shape = hurt_shape
	_hurtbox_shape.position = Vector2(0.0, -form.hurtbox_size.y / 2.0)
	# Com arte: mostra o sprite. Sem arte: mostra o retângulo greybox.
	var has_art: bool = form.sprite_frames != null
	# A origem permanece nos pés, mesmo quando a arte tem resolução maior.
	_sprite.scale = Vector2.ONE / form.sprite_density
	_sprite.offset = _sprite_offset * form.sprite_density
	_sprite.texture_filter = (CanvasItem.TEXTURE_FILTER_LINEAR if form.sprite_density > 1
			else CanvasItem.TEXTURE_FILTER_PARENT_NODE)
	_sprite.visible = has_art
	_body.visible = not has_art
	if has_art:
		_sprite.sprite_frames = form.sprite_frames
	# Trocar de Forma nunca recarrega o dash aéreo (só limita ao novo máximo).
	air_dashes_left = mini(air_dashes_left, form.max_air_dashes)
	_update_facing_visual()
	_update_animation()


## Pode atirar ou golpear agora? (vivo e sem estar tomando dano)
func can_attack() -> bool:
	return not _health.is_dead() and _current_state_name != PlayerState.HURT


## Golpe pesado com recuperação travada (`MeleeAttackData.locks_hero`, ex.:
## a pancada no chão): não anda, não pula, não atira nem troca de Forma.
func is_attack_locked() -> bool:
	return _melee.is_locking_hero()


## Mirando o rifle ou olhando pelo periscópio: no chão o herói não anda
## (esquerda/direita só viram o corpo).
func is_movement_locked() -> bool:
	return _sniper.is_aiming() or _periscope.is_active()


## Olhando pelo pescoço periscópio agora? (a câmera do herói para de
## "olhar à frente" para o periscópio ter o alcance todo)
func is_periscope_active() -> bool:
	return _periscope.is_active()


## A Forma tem rasante e ele está disponível agora?
func can_swoop() -> bool:
	return form.swoop_speed > 0.0 and swoop_ready and can_attack()


## Liga/desliga o dano e a intocabilidade do rasante (o estado Swoop chama).
func set_swoop_active(active: bool) -> void:
	_health.invulnerable = active
	_swoop_hitbox.active = active
	if active:
		_swoop_hitbox.reset_hits()
		_swoop_hitbox.damage = form.swoop_damage
		_swoop_hitbox.hit_sound = SWOOP_HIT_SOUND
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = form.swoop_hitbox_size
		_swoop_shape.shape = shape
		_swoop_shape.position = Vector2(0.0, -form.body_size.y * 0.5)


## A Forma tem investida e ela está disponível agora (no chão, sem espera)?
func can_charge() -> bool:
	return form.charge_speed > 0.0 and is_on_floor() and _charge_cooldown_timer <= 0.0 and can_attack()


## Na investida com o chifre agora?
func is_charging() -> bool:
	return _current_state_name == PlayerState.CHARGE


## Liga/desliga a investida (o estado Charge chama): intocável e o corpo
## dá dano à frente (a mesma área do rasante). Ao acabar, começa a espera.
func set_charge_active(active: bool) -> void:
	_health.invulnerable = active
	_swoop_hitbox.active = active
	_charge_impact = false
	if active:
		_swoop_hitbox.reset_hits()
		_swoop_hitbox.damage = form.charge_damage
		_swoop_hitbox.hit_sound = CHARGE_IMPACT_SOUND
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = form.charge_hitbox_size
		_swoop_shape.shape = shape
		_swoop_shape.position = Vector2(facing * form.body_size.x * 0.5, -form.charge_hitbox_size.y * 0.5)
	else:
		_charge_cooldown_timer = form.charge_cooldown


## A investida acertou alguém desde a última pergunta? (o estado Charge
## para no impacto, como numa parede; o inimigo comum voa para trás).
func take_charge_impact() -> bool:
	var hit: bool = _charge_impact
	_charge_impact = false
	return hit


## A investida bateu numa parede ou em alguém: treme a tela.
func on_charge_hit_wall() -> void:
	EventBus.screen_shake_requested.emit(form.charge_wall_shake.x, form.charge_wall_shake.y)
	Audio.play(CHARGE_IMPACT_SOUND)


func is_dashing() -> bool:
	return _current_state_name == PlayerState.DASH


## Está dando dash (ou investida) agora ou acabou de dar (com uma pequena
## tolerância)? Usado por obstáculos que reagem ao impacto, como o bloco rachado.
func is_dash_impact() -> bool:
	return is_dashing() or is_charging() or _dash_impact_timer > 0.0


## A Forma atual escala paredes (garras cravadas segurando o especial)?
func can_wall_climb() -> bool:
	return form.climb_speed > 0.0 and has_ability(WALL_CLIMB_ABILITY) and can_attack()


## Mergulhando com as garras agora (golpe no ar que manda no movimento)?
func is_diving() -> bool:
	return _melee.is_diving()


## A Forma atual plana (asas abertas segurando o especial no ar)?
func can_glide() -> bool:
	return form.glide_fall_speed > 0.0 and has_ability(GLIDE_ABILITY) and can_attack()


## A Forma atual tem a habilidade (tag) pedida? Portões usam isto.
func has_ability(tag: StringName) -> bool:
	return form != null and form.abilities.has(tag)


func get_health() -> HealthComponent:
	return _health


func get_form_component() -> FormComponent:
	return _form_component


## Nome do estado atual (Idle, Run, Jump...).
func get_state_name() -> StringName:
	return _current_state_name


## Pose de tiro do estado atual (usada para achar a boca do canhão).
func get_shoot_animation() -> StringName:
	return SHOOT_ANIMATIONS.get(_current_state_name, &"shoot")


func showing_cannon() -> bool:
	return _sprite.animation == get_shoot_animation()


## Tinge o herói (pisca da carga do tiro). Branco = cor normal.
func set_charge_tint(color: Color) -> void:
	_sprite.self_modulate = color
	_body.self_modulate = color


## Direção do input horizontal: -1, 0 ou 1 (sem meio-termo, para ser "snappy").
func get_input_direction() -> int:
	return int(signf(Input.get_axis(&"move_left", &"move_right")))


func set_facing(direction: int) -> void:
	if direction != 0 and direction != facing:
		facing = direction
		_update_facing_visual()


func move_horizontally(direction: int, speed: float) -> void:
	velocity.x = direction * speed
	set_facing(direction)


## Velocidade horizontal no ar: a do dash se estiver num dash-jump.
func get_air_speed() -> float:
	return form.dash_speed if is_dash_jumping else form.run_speed


## `max_fall_speed` < 0 = queda livre (com flutuada no topo e queda rápida).
func apply_gravity(delta: float, max_fall_speed: float = -1.0) -> void:
	var limit: float = max_fall_speed
	var gravity_scale: float = 1.0
	if limit < 0.0:
		limit = form.max_fall_speed
		if _is_apex_hang():
			gravity_scale = apex_gravity_multiplier
		elif is_fast_falling():
			gravity_scale = fast_fall_gravity_multiplier
			limit *= fast_fall_speed_multiplier
	velocity.y = minf(velocity.y + form.gravity * gravity_scale * delta, limit)


## Caindo e segurando para baixo (a mira do rifle usa cima/baixo: não conta).
func is_fast_falling() -> bool:
	return fast_fall_enabled and _current_state_name == PlayerState.FALL \
		and velocity.y >= 0.0 and Input.is_action_pressed(&"move_down") \
		and not _sniper.is_aiming()


## Existe um aperto de pulo guardado no buffer?
func wants_jump() -> bool:
	return _jump_buffer_timer > 0.0


func has_coyote_time() -> bool:
	return _coyote_timer > 0.0


## Começa um pulo: aplica a velocidade e consome buffer e coyote time.
func start_jump(vertical_speed: float) -> void:
	velocity.y = -vertical_speed
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_wall_coyote_timer = 0.0
	_can_cut_jump = true


## Pulo de altura variável: soltar o botão corta a subida (uma vez por pulo).
func apply_jump_cut() -> void:
	if _can_cut_jump and velocity.y < 0.0 and not Input.is_action_pressed(&"jump"):
		velocity.y *= form.jump_cut_multiplier
		_can_cut_jump = false


## Tem parede encostada do lado `side` (-1 esquerda, 1 direita)?
func is_touching_wall(side: int) -> bool:
	return test_move(global_transform, Vector2(side * WALL_CHECK_DISTANCE, 0.0))


## Dá para deslizar e dar wall-jump na parede do lado `side`? Precisa
## encostar numa parede que não seja lisa (SmoothWall): na lisa as mãos
## escorregam e só a escalada (garras) segura.
func can_grip_wall(side: int) -> bool:
	if not is_touching_wall(side):
		return false
	var body_shape: RectangleShape2D = _collision_shape.shape as RectangleShape2D
	var probe: RectangleShape2D = RectangleShape2D.new()
	probe.size = body_shape.size - Vector2(0.0, WALL_PROBE_INSET * 2.0)
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = _collision_shape.global_transform.translated(Vector2(side * WALL_CHECK_DISTANCE, 0.0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, WALL_PROBE_MAX_RESULTS):
		var collider: Node = hit.get("collider") as Node
		if collider and not collider.is_in_group(SmoothWall.GROUP):
			return true
	return false


## Lado da parede encostada (-1, 1) ou 0. Prioriza o lado do input.
func get_adjacent_wall() -> int:
	var direction: int = get_input_direction()
	if direction != 0 and is_touching_wall(direction):
		return direction
	if is_touching_wall(facing):
		return facing
	if is_touching_wall(-facing):
		return -facing
	return 0


## Lado da parede para o wall-jump: a encostada agora ou, por um instante
## (`wall_coyote_time`), a que o herói acabou de soltar. 0 = nenhuma.
func get_wall_jump_side() -> int:
	if not form.can_wall_jump:
		return 0
	var side: int = get_adjacent_wall()
	if side != 0 and not can_grip_wall(side) and _current_state_name != PlayerState.WALL_CLIMB:
		side = 0
	if side == 0 and _wall_coyote_timer > 0.0:
		side = _last_wall_side
	return side


## O estado WallSlide avisa a cada frame que está na parede.
func mark_wall_contact(side: int) -> void:
	_last_wall_side = side
	_wall_coyote_timer = wall_coyote_time


## Congela o jogo por um instante (hit-stop). Vários pedidos seguidos
## valem pelo mais longo. Usa tempo real, então funciona com o jogo lento.
func request_hit_stop(duration: float) -> void:
	if not hit_stop_enabled or duration <= 0.0 or not is_inside_tree():
		return
	var end_msec: int = Time.get_ticks_msec() + int(duration * 1000.0)
	if _hit_stop_active and end_msec <= _hit_stop_end_msec:
		return
	_hit_stop_end_msec = end_msec
	_hit_stop_active = true
	_hit_stop_serial += 1
	Engine.time_scale = hit_stop_time_scale
	# process_always, no idle e ignorando a escala de tempo.
	get_tree().create_timer(duration, true, false, true).timeout.connect(
		_on_hit_stop_timeout.bind(_hit_stop_serial))


func _update_jump_buffer(delta: float) -> void:
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _update_ground_status(delta: float) -> void:
	var on_floor: bool = is_on_floor()
	if on_floor and not _was_on_floor:
		_movement_fx.on_landed(_fall_speed_before_move)
		_sfx.on_landed(_fall_speed_before_move)
	_was_on_floor = on_floor
	if on_floor:
		_coyote_timer = coyote_time
		air_dashes_left = form.max_air_dashes
		is_dash_jumping = false
		if _current_state_name != PlayerState.SWOOP:
			swoop_ready = true
		_can_cut_jump = false
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)


## Vira o sprite (a arte olha para a direita) e move o "olho" do greybox.
## Topo do pulo segurando o botão (só no ar, pulando ou caindo).
func _is_apex_hang() -> bool:
	if not apex_hang_enabled or absf(velocity.y) >= apex_hang_threshold:
		return false
	if not Input.is_action_pressed(&"jump"):
		return false
	return _current_state_name == PlayerState.JUMP or _current_state_name == PlayerState.FALL \
		or _current_state_name == PlayerState.WALL_JUMP


## Correção de quina (antes do move_and_slide):
## - subindo e batendo a cabeça só na quina: escorrega para o lado;
## - no ar, andando para o lado e batendo só na quina de cima de um bloco
##   (o pé raspa na borda): sobe os poucos pixels e passa.
func _apply_corner_correction(delta: float) -> void:
	if not corner_correction_enabled or corner_correction_px <= 0 or is_on_floor():
		return
	var motion: Vector2 = velocity * delta
	if velocity.y < 0.0:
		var up: Vector2 = Vector2(0.0, motion.y)
		if test_move(global_transform, up):
			var preferred: int = int(signf(velocity.x)) if velocity.x != 0.0 else facing
			for step: int in range(1, corner_correction_px + 1):
				for side: int in [preferred, -preferred]:
					var shift: Vector2 = Vector2(side * step, 0.0)
					if not test_move(global_transform, shift) \
							and not test_move(global_transform.translated(shift), up):
						global_position.x += shift.x
						return
	if velocity.x != 0.0 and velocity.y >= 0.0:
		var side_motion: Vector2 = Vector2(motion.x, 0.0)
		if test_move(global_transform, side_motion):
			for step: int in range(1, corner_correction_px + 1):
				var lift: Vector2 = Vector2(0.0, -step)
				if not test_move(global_transform, lift) \
						and not test_move(global_transform.translated(lift), side_motion):
					global_position.y -= step
					return


func _update_facing_visual() -> void:
	_sprite.flip_h = facing < 0
	_eye.position = Vector2(
		(_body.size.x - _eye.size.x) / 2.0 + facing * EYE_OFFSET,
		EYE_HEIGHT
	)


func _handle_form_input() -> void:
	if is_attack_locked():
		return
	if Input.is_action_just_pressed(&"form_next"):
		_form_component.cycle(1)
	elif Input.is_action_just_pressed(&"form_prev"):
		_form_component.cycle(-1)


## Escolhe a animação: golpe > tiro > a do estado. Se a Forma não tiver a
## pose de ataque, fica a do estado.
func _pick_animation() -> StringName:
	var frames: SpriteFrames = _sprite.sprite_frames
	if _current_state_name == PlayerState.IDLE:
		if _periscope.is_active() and frames.has_animation(PERISCOPE_UP):
			return PERISCOPE_UP
		if _periscope_down_timer > 0.0 and frames.has_animation(PERISCOPE_DOWN):
			return PERISCOPE_DOWN
	# Mirando ou logo depois do tiro do rifle (no chão ou no ar): segura a arma.
	if _sniper.is_holding_rifle() and RIFLE_STATES.has(_current_state_name) \
			and frames.has_animation(RIFLE_AIM):
		return RIFLE_AIM
	if _current_state_name != PlayerState.HURT:
		if _slash_pose_timer > 0.0 and frames.has_animation(_slash_animation):
			return _slash_animation
		var shoot_animation: StringName = SHOOT_ANIMATIONS.get(_current_state_name, &"")
		if (_shoot_pose_timer > 0.0 or _buster.holding_cannon()) and frames.has_animation(shoot_animation):
			return shoot_animation
	var animation: StringName = STATE_ANIMATIONS.get(_current_state_name, &"idle")
	if not frames.has_animation(animation):
		animation = ANIMATION_FALLBACKS.get(animation, animation)
	return animation


## `restart`: recomeça mesmo se já for a animação atual (golpe repetido).
func _update_animation(restart: bool = false) -> void:
	if not _sprite.visible or _sprite.sprite_frames == null:
		return
	var animation: StringName = _pick_animation()
	if not _sprite.sprite_frames.has_animation(animation):
		return
	if animation == _sprite.animation and not restart:
		return
	# Corrida <-> corrida atirando: continua no mesmo passo (mesmo quadro).
	var frames: SpriteFrames = _sprite.sprite_frames
	var keep_step: bool = _sprite.is_playing() and frames.has_animation(_sprite.animation) \
		and frames.get_frame_count(_sprite.animation) == frames.get_frame_count(animation) \
		and frames.get_animation_loop(animation)
	var frame: int = _sprite.frame
	var progress: float = _sprite.frame_progress
	_sprite.play(animation)
	if restart:
		_sprite.frame = 0
	if keep_step:
		_sprite.set_frame_and_progress(frame, progress)


## A fase compartilhada de run e shoot_run segue o deslocamento real após
## colisões. A mira pode mudar no meio do passo sem reiniciar a passada.
func _update_locomotion_animation() -> void:
	if form.run_cycle_distance > 0.0 and _sprite.visible and _sprite.animation in [&"run", &"shoot_run"]:
		_sprite.speed_scale = 0.0
		var count := _sprite.sprite_frames.get_frame_count(_sprite.animation)
		var advance := absf(get_position_delta().x) * count / form.run_cycle_distance
		var phase := fposmod(_sprite.frame + _sprite.frame_progress + advance, count)
		_sprite.set_frame_and_progress(floori(phase), phase - floorf(phase))
		return
	# A escalada só avança em movimento. Outras poses usam a cadência original.
	var still: bool = _current_state_name == PlayerState.WALL_CLIMB and velocity.is_zero_approx()
	_sprite.speed_scale = 0.0 if still else 1.0


func _on_state_changed(state_name: StringName) -> void:
	_current_state_name = state_name
	_state_label.text = String(state_name)
	_update_animation()


func _on_fired(level: int) -> void:
	_shoot_pose_timer = shoot_pose_time
	if _buster.uses_plasma():
		_sprite.skew = -CANNON_KICK[level] * facing
	if level >= BusterComponent.MAX_CHARGE_LEVEL:
		EventBus.screen_shake_requested.emit(charged_shot_shake.x, charged_shot_shake.y)
	_update_animation()


func _on_swung(animation: StringName, duration: float) -> void:
	_slash_animation = animation
	_slash_pose_timer = duration
	_update_animation(true)


func _on_swing_cancelled() -> void:
	_slash_pose_timer = 0.0
	_update_animation()


## Ao soltar o periscópio, o pescoço desce (a animação dura o tempo dela).
func _update_periscope_pose(delta: float) -> void:
	var active: bool = _periscope.is_active()
	if _was_periscope and not active:
		var frames: SpriteFrames = _sprite.sprite_frames
		if frames and frames.has_animation(PERISCOPE_DOWN):
			_periscope_down_timer = frames.get_frame_count(PERISCOPE_DOWN) / frames.get_animation_speed(PERISCOPE_DOWN)
	elif active:
		_periscope_down_timer = 0.0
	else:
		_periscope_down_timer = maxf(_periscope_down_timer - delta, 0.0)
	_was_periscope = active


## Golpe no chão: o herói não anda nem vira (só o passinho do golpe).
func _apply_melee_lock() -> void:
	if not _melee.is_locking_ground() or not is_on_floor():
		return
	if _current_state_name != PlayerState.IDLE and _current_state_name != PlayerState.RUN:
		return
	velocity.x = _melee.get_ground_velocity()
	set_facing(_melee.get_attack_facing())


## Mergulho de garras (golpe no ar com `air_velocity`): o golpe manda no
## movimento até tocar o chão ou acertar alguém.
func _apply_dive() -> void:
	if _melee.is_diving():
		velocity = _melee.get_dive_velocity()
		is_dash_jumping = false


func _on_dive_landed() -> void:
	EventBus.screen_shake_requested.emit(DIVE_LAND_SHAKE.x, DIVE_LAND_SHAKE.y)


## Mira/periscópio no chão: fica parado e só vira para o lado do input.
func _apply_aim_lock() -> void:
	if not is_movement_locked() or not is_on_floor():
		return
	if _current_state_name != PlayerState.IDLE and _current_state_name != PlayerState.RUN:
		return
	velocity.x = 0.0
	set_facing(get_input_direction())


## Feedback de troca negada: o personagem pisca em vermelho.
func _on_form_change_denied(_form: FormData) -> void:
	modulate = DENIED_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, DENIED_FLASH_TIME)


func _on_damaged(_amount: int, from_position: Vector2) -> void:
	var contact := _health.last_hit_was_contact
	if not contact:
		EventBus.screen_shake_requested.emit(hurt_shake.x, hurt_shake.y)
		request_hit_stop(hit_stop_hurt_time)
	if not _health.is_dead():
		Audio.play(HURT_SOUND)
		_state_machine.transition_to(PlayerState.HURT, {"from_position": from_position, "contact": contact})


## Golpe acertou: congela um instante para o impacto "pesar" (mais longo
## nos golpes fortes, pelo `hit_stop` do golpe).
func _on_melee_impact(attack: MeleeAttackData) -> void:
	request_hit_stop(attack.hit_stop)


## O corpo acertou alguém (rasante ou investida). Na investida, inimigos
## comuns que sabem ser empurrados (`apply_knockback`) vão para trás.
func _on_body_hit(hurtbox: HurtboxComponent) -> void:
	if not is_charging():
		return
	_charge_impact = true
	request_hit_stop(hit_stop_charge_time)
	var target: Node = hurtbox.owner
	if target and target.has_method(&"apply_knockback"):
		target.call(&"apply_knockback", Vector2(facing * form.charge_knockback, -CHARGE_KNOCKBACK_LIFT))


func _on_hit_stop_timeout(serial: int) -> void:
	if not _hit_stop_active or serial != _hit_stop_serial:
		return
	_hit_stop_active = false
	Engine.time_scale = 1.0


func _on_died() -> void:
	velocity = Vector2.ZERO
	_sfx.stop_loops()
	Audio.play(DEATH_SOUND)
	_body.visible = false
	_sprite.visible = false
	_state_label.visible = false
	EventBus.player_died.emit()


func _on_health_changed(current: int, maximum: int) -> void:
	EventBus.player_health_changed.emit(current, maximum)


## Enquanto invencível, o herói fica piscando (meio transparente).
func _update_invincibility_blink(delta: float) -> void:
	var alpha: float = 1.0
	if _health.is_invincible() and not _health.is_dead():
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_timer = INVINCIBLE_BLINK_TIME
		alpha = INVINCIBLE_ALPHA if _blink_timer > INVINCIBLE_BLINK_TIME / 2.0 else 1.0
	_body.modulate.a = alpha
	_sprite.modulate.a = alpha
