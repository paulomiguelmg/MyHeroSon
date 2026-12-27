class_name BossGiraffe
extends Boss

## Chefe Girafa: centauro-robô (corpo de girafa com 4 patas compridas e
## tronco de robô em pé segurando um rifle). Ver reference/bosses/giraffe/.
## Este script é o "corpo": física, visual e atalhos. As decisões ficam
## nos estados (pasta states/).
##
## Atiradora do alto: de longe, mira com o laser (a linha vermelha segue o
## herói), trava a mira (o laser pisca) e dispara um tiro rápido e forte.
## Quem fica parado depois da trava leva o tiro.
## De perto: ergue a pata e pisoteia (pega quem está na frente e embaixo
## da barriga) e depois trota para longe para voltar a mirar. Encurralada
## na parede, salta por cima do herói para o outro lado.
## Poleiro: de vez em quando salta para uma plataforma alta e atira de lá
## várias vezes. O herói precisa subir nos degraus para acertá-la.
## Furiosa (metade da vida): 3 tiros seguidos e o pisão solta ondas de choque.

const TELEGRAPH_COLOR: Color = Color(1.0, 0.35, 0.3)
const LASER_AIM_COLOR: Color = Color(1.0, 0.15, 0.15, 0.55)
const LASER_LOCK_COLOR: Color = Color(1.0, 0.85, 0.85, 1.0)
## Alcance máximo da linha do laser (px).
const LASER_MAX_LENGTH: float = 900.0
## Onde a mira procura no herói: o peito (px acima dos pés).
const TARGET_CHEST_HEIGHT: float = 28.0
const POSE_IDLE: StringName = &"idle"
const POSE_AIM: StringName = &"aim"
const POSE_TROT: StringName = &"trot"
const POSE_STOMP: StringName = &"stomp"
## No ar (salto para o poleiro, descida e salto por cima do herói).
const POSE_LEAP: StringName = &"leap"
## Agachada (antecipação do salto): o corpo desce dobrando os joelhos.
const POSE_CROUCH: StringName = &"crouch"
## Pouso ou pancada do pisão: corpo bem abaixado que volta a ficar em pé
## (termina sozinho na pose parada).
const POSE_LAND: StringName = &"land"
## Transições entre poses: "de>para" = animação curta que toca no meio.
## Assim a troca de pose não é seca (ex.: parada -> mira passa por um
## agachadinho de quem firma o corpo).
const POSE_TRANSITIONS: Dictionary = {
	&"idle>aim": &"aim_in",
	&"aim>idle": &"aim_out",
	&"idle>stomp": &"stomp_up",
	&"trot>idle": &"settle",
}
## Pose em que cada animação de transição termina (toca em seguida).
const TRANSITION_ENDS: Dictionary = {
	&"aim_in": &"aim",
	&"aim_out": &"idle",
	&"stomp_up": &"stomp",
	&"land": &"idle",
	&"settle": &"idle",
}
## Cor do brilho de aviso (mira travada e pata erguida).
const GLINT_COLOR: Color = Color(1.0, 0.35, 0.3)
const DUST_COLOR: Color = Color(0.75, 0.72, 0.68)
## Espessura (px) do laser mirando e travado.
const LASER_AIM_WIDTH: float = 1.0
const LASER_LOCK_WIDTH: float = 2.0

@export_group("Comportamento")
## Pausa (s) entre ataques.
@export var idle_time: float = 0.7
@export var enraged_idle_time: float = 0.4
## Tempo (s) da apresentação antes da luta.
@export var intro_time: float = 1.2
## Mais perto que isto (px), pisoteia.
@export var stomp_range: float = 70.0
## Mais perto que isto (px), prefere trotar para longe.
@export var retreat_range: float = 150.0

@export_group("Rifle")
@export var shot_scene: PackedScene
## Boca do rifle na pose de mira `aim` (olhando para a direita, origem nos pés).
@export var muzzle_offset: Vector2 = Vector2(71, -92)
## Tempo (s) com o laser seguindo o herói antes de travar.
@export var aim_time: float = 1.0
@export var enraged_aim_time: float = 0.7
## Tempo (s) com a mira travada (laser piscando): a janela para sair da linha.
@export var lock_time: float = 0.35
## Na rajada (furiosa), a mira entre um tiro e outro é mais curta.
@export var burst_aim_time: float = 0.35
@export var enraged_shots: int = 3
@export var shot_recover_time: float = 0.5

@export_group("Pisão")
@export var stomp_telegraph_time: float = 0.4
@export var stomp_active_time: float = 0.12
@export var stomp_recover_time: float = 0.35
## Onde brilha o aviso do pisão (casco da pata erguida na pose `stomp`).
@export var stomp_glint_point: Vector2 = Vector2(26, -22)
## Tremor de tela do pisão e dos pousos (px, s).
@export var stomp_shake_strength: float = 3.0
@export var stomp_shake_time: float = 0.2
@export var shockwave_scene: PackedScene

@export_group("Trote")
## Velocidade do trote (px/s). Com a passada abaixo, define o ritmo das patas.
@export var trot_speed: float = 120.0
## Margem para a arma ao frear de frente para a parede. Zero usa a colisão.
@export var trot_clearance: float = 0.0
## Quanto o casco apoiado anda para trás em cada quadro da animação `trot`
## (medido na arte, ver tools/build_giraffe_boss.py). A animação acelera ou
## desacelera para o casco ficar parado no chão: quadros/s = velocidade / passada.
@export var trot_stride_per_frame: float = 3.9
## Aceleração ao sair trotando e frenagem ao parar (px/s²).
@export var trot_acceleration: float = 900.0
@export var trot_brake_deceleration: float = 1100.0
## Abaixo desta velocidade (px/s) a frenagem termina.
@export var trot_stop_speed: float = 8.0
## Poeira que levanta dos cascos ao frear, pousar e pisar forte.
@export var dust_scene: PackedScene
## Onde ficam as patas da frente e de trás (px da origem, olhando para a direita).
@export var hoof_points: Array[Vector2] = [Vector2(-28, 0), Vector2(24, 0)]
## Segurança: tempo máximo (s) trotando.
@export var trot_max_time: float = 2.5
## Se a parede para onde fugiria está mais perto que isto, salta por cima
## do herói para o outro lado.
@export var cornered_distance: float = 110.0
## Distância (px) do salto por cima do herói.
@export var leap_distance: float = 220.0
## Quanto (px) o salto sobe acima do ponto mais alto (partida ou chegada).
@export var leap_apex_margin: float = 40.0
## No salto por cima do herói, o arco é mais baixo (não bate embaixo do
## poleiro). A barriga já passa por cima da cabeça do Miguel.
@export var leap_over_apex_margin: float = 16.0
## Segurança: tempo máximo (s) de qualquer salto.
@export var leap_max_time: float = 2.5
## Antecipação (s): agachada antes de saltar.
@export var leap_anticipation_time: float = 0.18
## Assentamento (s) depois de pousar, antes de agir de novo.
@export var land_recover_time: float = 0.25

@export_group("Virada")
## Tempo (s) em que o desenho desliza de um lado para o outro ao virar
## (em vez de espelhar seco, o corpo "gira" no lugar).
@export var turn_time: float = 0.14

@export_group("Poleiro")
## Onde ela pousa em cada poleiro (pés, posição global). Vazio = sem poleiro.
@export var perch_points: Array[Vector2] = []
## Distância (px) do poleiro de onde ela pega impulso para subir.
@export var perch_takeoff_distance: float = 150.0
## Tiros dados lá de cima antes de descer (normal / furiosa).
@export var perch_shots: int = 3
@export var enraged_perch_shots: int = 5
## Mira mais curta entre os tiros no poleiro.
@export var perch_aim_time: float = 0.7

## Altura (y global) do chão da arena; o Intro guarda ao pousar.
var floor_y: float = 0.0

## Tempo que falta da virada (desenho deslizando para o novo lado).
var _turn_timer: float = 0.0
## Onde o desenho começou a virada (x local do Sprite).
var _turn_start_x: float = 0.0

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var stomp_hitbox: HitboxComponent = $StompHitbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _laser: Line2D = $LaserSight
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel
@onready var _sprite_base: Vector2 = _sprite.position


func _ready() -> void:
	super()
	setup_body_hitbox(contact_hitbox)
	flash_target = _sprite
	shake_target = _visual
	for child: Node in _state_machine.get_children():
		var state: BossGiraffeState = child as BossGiraffeState
		if state:
			state.boss = self
	set_stomp_active(false)
	hide_laser()
	set_facing(facing)
	_state_label.visible = show_state_label
	_state_machine.state_changed.connect(_on_state_changed)
	_sprite.animation_finished.connect(_on_animation_finished)
	_state_machine.start()


func _process(delta: float) -> void:
	super(delta)
	_update_turn(delta)


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	move_and_slide()
	_sync_trot_animation()


## Acelera (ou freia) até `target_speed` no eixo x, no ritmo do trote.
func accelerate_to(target_speed: float, delta: float) -> void:
	var rate: float = trot_acceleration if absf(target_speed) > absf(velocity.x) else trot_brake_deceleration
	velocity.x = move_toward(velocity.x, target_speed, rate * delta)


## Velocidade do trote agora (a fúria acelera).
func get_trot_speed() -> float:
	return trot_speed * get_speed_multiplier()


## Ritmo da animação de trote que deixa os cascos parados no chão
## na velocidade pedida (1 = velocidade normal da animação).
func get_trot_speed_scale(speed: float) -> float:
	var frames_per_second: float = _sprite.sprite_frames.get_animation_speed(POSE_TROT)
	return absf(speed) / (trot_stride_per_frame * frames_per_second)


## Poeira nas patas (pouso, frenagem, pisão). `forward_only` = só nas da frente.
func spawn_dust(forward_only: bool = false) -> void:
	if dust_scene == null:
		return
	for i: int in hoof_points.size():
		if forward_only and i < hoof_points.size() - 1:
			continue
		var dust: Node2D = dust_scene.instantiate() as Node2D
		dust.global_position = to_world_point(hoof_points[i])
		if dust is OneShotEffect:
			(dust as OneShotEffect).face(facing)
		get_parent().add_child(dust)


## Salto em arco até `target` (pés, posição global). Devolve a velocidade
## horizontal, que o estado mantém até pousar.
func start_leap_to(target: Vector2, apex_margin: float = -1.0) -> float:
	var margin: float = leap_apex_margin if apex_margin < 0.0 else apex_margin
	var apex_y: float = minf(global_position.y, target.y) - margin
	var rise: float = global_position.y - apex_y
	var fall: float = target.y - apex_y
	var up_speed: float = sqrt(2.0 * gravity * rise)
	var air_time: float = up_speed / gravity + sqrt(2.0 * fall / gravity)
	velocity = Vector2((target.x - global_position.x) / air_time, -up_speed)
	return velocity.x


## Poleiro mais longe do herói (onde ela atira com mais calma).
func get_far_perch() -> Vector2:
	var best: Vector2 = perch_points[0]
	for point: Vector2 in perch_points:
		if target and absf(point.x - target.global_position.x) > absf(best.x - target.global_position.x):
			best = point
	return best


## Meio da arena (entre os poleiros).
func get_perch_center_x() -> float:
	var total: float = 0.0
	for point: Vector2 in perch_points:
		total += point.x
	return total / perch_points.size()


## Ela está em cima de um poleiro?
func is_on_perch() -> bool:
	for point: Vector2 in perch_points:
		if absf(global_position.y - point.y) < 4.0 and absf(global_position.x - point.x) < perch_takeoff_distance:
			return true
	return false


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	var turned: bool = direction != facing and is_inside_tree() and is_on_floor()
	super(direction)
	_visual.scale.x = direction
	stomp_hitbox.position.x = absf(stomp_hitbox.position.x) * direction
	if turned and turn_time > 0.0:
		# O desenho fica deslocado do centro (Sprite 8 px para trás): ao
		# espelhar ele pularia de lugar. Começa onde estava e desliza.
		_turn_start_x = -_sprite.position.x
		_turn_timer = turn_time
		_update_turn(0.0)


## Aviso visual de ataque: fica avermelhada.
func set_telegraph(on: bool) -> void:
	_visual.modulate = TELEGRAPH_COLOR if on else Color.WHITE


## Pose: idle (respirando), aim (parada mirando), trot (trotando) ou
## stomp (pata da frente erguida, aviso do pisão).
## Se houver uma transição entre a pose atual e a nova (POSE_TRANSITIONS),
## ela toca antes e a nova pose vem sozinha no fim.
func set_pose(pose: StringName) -> void:
	var current: StringName = get_pose()
	if current == pose:
		return
	var key: StringName = StringName("%s>%s" % [current, pose])
	_sprite.speed_scale = 1.0
	_sprite.play(POSE_TRANSITIONS.get(key, pose))


## Pose em que o sprite está ou para onde a transição atual está indo.
func get_pose() -> StringName:
	return TRANSITION_ENDS.get(_sprite.animation, _sprite.animation)


func set_visual_visible(on: bool) -> void:
	_visual.visible = on


func set_stomp_active(on: bool) -> void:
	stomp_hitbox.active = on
	if on:
		stomp_hitbox.reset_hits()


## Boca do rifle no mundo.
func get_muzzle_position() -> Vector2:
	return global_position + Vector2(muzzle_offset.x * facing, muzzle_offset.y)


## O rifle fixo mira pela ponta. Uma montagem articulada mira pelo eixo.
func get_aim_origin() -> Vector2:
	return get_muzzle_position()


## Para onde a mira aponta agora: o peito do herói.
func get_target_point() -> Vector2:
	if target == null:
		return get_muzzle_position() + Vector2(facing, 0.0)
	return target.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT)


## Mostra o laser saindo do rifle na direção pedida, até a primeira parede.
## `locked` = mira travada (laser grosso); `bright` = clarão do pisca-pisca da trava.
func show_laser(direction: Vector2, locked: bool, bright: bool = false) -> void:
	var start: Vector2 = get_muzzle_position()
	var end: Vector2 = start + direction * LASER_MAX_LENGTH
	var query := PhysicsRayQueryParameters2D.create(start, end, 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		end = hit.position
	_laser.points = PackedVector2Array([to_local(start), to_local(end)])
	_laser.default_color = LASER_LOCK_COLOR if bright else LASER_AIM_COLOR
	_laser.width = LASER_LOCK_WIDTH if locked else LASER_AIM_WIDTH
	_laser.visible = true


func hide_laser() -> void:
	_laser.visible = false


## Dispara o tiro do rifle na direção pedida.
func fire_shot(direction: Vector2) -> void:
	if shot_scene == null:
		return
	var shot: Projectile = shot_scene.instantiate() as Projectile
	shot.aim_direction = direction.normalized()
	shot.direction = facing
	shot.rotation = direction.angle()
	shot.global_position = get_muzzle_position()
	add_projectile(shot)
	shake(1.0, 0.08)


func spawn_shockwaves() -> void:
	if shockwave_scene == null:
		return
	for direction: int in [-1, 1]:
		var wave: Projectile = shockwave_scene.instantiate() as Projectile
		wave.direction = direction
		wave.global_position = global_position
		add_projectile(wave)


## Pisão ou pouso: tremor de tela, poeira nas patas e o corpo assentando
## (pose `land`: abaixa e volta a ficar em pé).
func ground_impact() -> void:
	request_screen_shake(stomp_shake_strength, stomp_shake_time)
	shake(2.0, 0.12)
	_sprite.speed_scale = 1.0
	_sprite.play(POSE_LAND)
	spawn_dust()
	for side: int in [-1, 1]:
		spawn_sparks(global_position + Vector2(side * 24.0, -2.0), Vector2(side, -0.6), DUST_COLOR, 6)


## Distância (px) até a parede na direção pedida (INF se não houver perto).
func distance_to_wall(direction: int, max_distance: float) -> float:
	var start: Vector2 = global_position + Vector2(0.0, -20.0)
	var end: Vector2 = start + Vector2(direction * max_distance, 0.0)
	var query := PhysicsRayQueryParameters2D.create(start, end, 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return INF if hit.is_empty() else absf(hit.position.x - start.x)


func _on_died() -> void:
	_state_machine.transition_to(BossGiraffeState.DEAD)


## No trote, a animação anda no ritmo da velocidade real: os cascos
## apoiados ficam parados no chão (sem "patinar"), inclusive acelerando,
## freando e furiosa.
func _sync_trot_animation() -> void:
	if _sprite.animation == POSE_TROT:
		_sprite.speed_scale = get_trot_speed_scale(get_real_velocity().x)


## Desliza o desenho do lado antigo para o novo durante a virada.
func _update_turn(delta: float) -> void:
	if _turn_timer <= 0.0:
		return
	_turn_timer = maxf(_turn_timer - delta, 0.0)
	var t: float = 1.0 - _turn_timer / turn_time
	_sprite.position.x = roundf(lerpf(_turn_start_x, _sprite_base.x, ease(t, -2.0)))


func _on_animation_finished() -> void:
	var next: StringName = TRANSITION_ENDS.get(_sprite.animation, &"")
	if next != &"":
		_sprite.play(next)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
