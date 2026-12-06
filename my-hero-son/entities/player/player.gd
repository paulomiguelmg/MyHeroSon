class_name Player
extends CharacterBody2D

## Jogador. Cuida do input "guardado" (jump buffer), do coyote time e da
## Forma atual. A lógica de cada movimento fica nos estados (pasta states/).
##
## Ordem de cada frame de física:
##   1. guarda o aperto de pulo (buffer)
##   2. o estado atual decide a velocidade (ou troca de estado)
##   3. move_and_slide()
##   4. atualiza chão/coyote com o resultado do movimento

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
}
## Se a Forma não tiver a animação do estado, usa esta no lugar.
const ANIMATION_FALLBACKS: Dictionary[StringName, StringName] = {
	&"swoop": &"dash",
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
## Grupo do herói (inimigos como a torre acham o alvo por ele).
const GROUP: StringName = &"player"
## Cria ações de input que faltarem num project.godot antigo (ex.: Xogot).
const InputDefaults: GDScript = preload("res://entities/player/input_defaults.gd")

@export_group("Tolerâncias")
## Tempo (s) em que ainda dá para pular depois de sair da borda.
@export var coyote_time: float = 0.1
## Tempo (s) em que um aperto de pulo antecipado fica guardado.
@export var jump_buffer_time: float = 0.12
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
## Verdadeiro durante um dash-jump: no ar, anda na velocidade do dash.
var is_dash_jumping: bool = false
## Ainda pode dar rasante neste pulo (volta ao tocar o chão).
var swoop_ready: bool = true

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _can_cut_jump: bool = false
var _current_state_name: StringName = &""
var _blink_timer: float = 0.0
var _dash_impact_timer: float = 0.0
var _shoot_pose_timer: float = 0.0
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
@onready var _state_label: Label = $StateLabel
@onready var _state_machine: StateMachine = $StateMachine
@onready var _form_component: FormComponent = $FormComponent
@onready var _health: HealthComponent = $HealthComponent
@onready var _hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _buster: BusterComponent = $Buster
@onready var _melee: MeleeComponent = $Melee
@onready var _sniper: SniperComponent = $Sniper
@onready var _periscope: PeriscopeComponent = $Periscope
@onready var _swoop_hitbox: HitboxComponent = $SwoopHitbox
@onready var _swoop_shape: CollisionShape2D = $SwoopHitbox/CollisionShape2D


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
	EventBus.player_health_changed.emit.call_deferred(_health.current_health, _health.max_health)


func _physics_process(delta: float) -> void:
	_update_invincibility_blink(delta)
	if _health.is_dead():
		return
	_update_jump_buffer(delta)
	_handle_form_input()
	_state_machine.physics_update(delta)
	_apply_melee_lock()
	_apply_aim_lock()
	move_and_slide()
	if is_dashing():
		_dash_impact_timer = DASH_IMPACT_GRACE
	else:
		_dash_impact_timer = maxf(_dash_impact_timer - delta, 0.0)
	_update_ground_status(delta)
	_shoot_pose_timer = maxf(_shoot_pose_timer - delta, 0.0)
	_slash_pose_timer = maxf(_slash_pose_timer - delta, 0.0)
	_update_periscope_pose(delta)
	_update_animation()
	# Na pose de mira o rifle se materializa na mão; fora dela, some.
	_sniper.show_rifle(_sprite.visible and _sprite.animation == RIFLE_AIM)


## Aplica uma Forma: tamanho da colisão, visual e atributos.
func apply_form(new_form: FormData) -> void:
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


## Mirando o rifle ou olhando pelo periscópio: no chão o herói não anda
## (esquerda/direita só viram o corpo).
func is_movement_locked() -> bool:
	return _sniper.is_aiming() or _periscope.is_active()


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
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = form.swoop_hitbox_size
		_swoop_shape.shape = shape
		_swoop_shape.position = Vector2(0.0, -form.body_size.y * 0.5)


func is_dashing() -> bool:
	return _current_state_name == PlayerState.DASH


## Está dando dash agora ou acabou de dar (com uma pequena tolerância)?
## Usado por obstáculos que reagem ao impacto do dash.
func is_dash_impact() -> bool:
	return is_dashing() or _dash_impact_timer > 0.0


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


func apply_gravity(delta: float, max_fall_speed: float = -1.0) -> void:
	var limit: float = form.max_fall_speed if max_fall_speed < 0.0 else max_fall_speed
	velocity.y = minf(velocity.y + form.gravity * delta, limit)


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
	_can_cut_jump = true


## Pulo de altura variável: soltar o botão corta a subida (uma vez por pulo).
func apply_jump_cut() -> void:
	if _can_cut_jump and velocity.y < 0.0 and not Input.is_action_pressed(&"jump"):
		velocity.y *= form.jump_cut_multiplier
		_can_cut_jump = false


## Tem parede encostada do lado `side` (-1 esquerda, 1 direita)?
func is_touching_wall(side: int) -> bool:
	return test_move(global_transform, Vector2(side * WALL_CHECK_DISTANCE, 0.0))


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


func _update_jump_buffer(delta: float) -> void:
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _update_ground_status(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
		air_dashes_left = form.max_air_dashes
		is_dash_jumping = false
		if _current_state_name != PlayerState.SWOOP:
			swoop_ready = true
		_can_cut_jump = false
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)


## Vira o sprite (a arte olha para a direita) e move o "olho" do greybox.
func _update_facing_visual() -> void:
	_sprite.flip_h = facing < 0
	_eye.position = Vector2(
		(_body.size.x - _eye.size.x) / 2.0 + facing * EYE_OFFSET,
		EYE_HEIGHT
	)


func _handle_form_input() -> void:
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
		if _shoot_pose_timer > 0.0 and frames.has_animation(shoot_animation):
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


func _on_state_changed(state_name: StringName) -> void:
	_current_state_name = state_name
	_state_label.text = String(state_name)
	_update_animation()


func _on_fired(_level: int) -> void:
	_shoot_pose_timer = shoot_pose_time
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
	if not _health.is_dead():
		_state_machine.transition_to(PlayerState.HURT, {"from_position": from_position})


func _on_died() -> void:
	velocity = Vector2.ZERO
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
