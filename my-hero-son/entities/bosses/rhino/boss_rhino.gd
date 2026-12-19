class_name BossRhino
extends Boss

## Chefe Rinoceronte, o minerador que tomou a mina da cidade (ver
## reference/bosses/rhino/). Robô-rinoceronte bípede e pesado, de chão, com
## chifre-broca, capacete com lanterna e ombreiras de aço. Ele extrai a pedra
## rara (cristais azuis) que vira armas e bombas para o exército do inimigo.
## Este script é o "corpo": física, visual e atalhos. As decisões ficam nos
## estados (pasta states/), como no Tigre.
##
## É um brutamontes: a arte é ampliada 2x (quadros de 256x256, ~204 px de
## altura em pé, mais da metade da tela). Por isso as medidas do corpo abaixo
## são o dobro das da primeira versão.
##
## Ataques:
## - Investida com os braços de broca: raspa a pata (broca girando e
##   brilhando), corre até a parede e bate (tremor, pedras caem do teto) e fica
##   tonto (janela). Ele é alto demais para pular por cima: suba num dos três
##   andaimes da arena (degraus finos `hero_platform`, dois pulos); do degrau
##   de cima a investida passa por baixo. O aviso é longo e a corrida não é
##   das mais rápidas para dar tempo de subir.
## - Salto: pousa soltando duas ondas pelo chão, uma para cada lado. Pule.
## - Pedras do teto: crava a broca no chão; as pedras caem onde a sombra e a
##   poeira marcaram e ficam um tempo no chão como obstáculo.
## - Cavar (braços de broca): crava as brocas, afunda no chão, anda por baixo
##   da terra (rastro de poeira) até o herói, o chão treme no lugar e ele sai
##   rasgando o chão para cima. Saia de cima quando o chão tremer.
## Furioso (metade da vida): duas investidas seguidas (vira no meio) e mais pedras.
##
## Animação: `play_pose(a, b)` toca `a` e emenda `b` quando `a` acaba, para não
## haver troca seca de pose. A corrida acompanha a velocidade pela passada.

const TELEGRAPH_COLOR: Color = Color(1.0, 0.45, 0.35)
## A área de dano por contato é um pouco menor que o corpo (mais justo).
const CONTACT_SHRINK: float = 8.0
## Poeira da pata raspando no aviso e da arrancada (px atrás dos pés).
const SCRAPE_DUST_OFFSET: float = 56.0
const LAUNCH_DUST_OFFSET: float = 48.0
## Faíscas de pedra dos pés no pouso (px de cada lado da origem).
const LAND_SPARK_OFFSET: float = 36.0
## Parado: respira.
const POSE_IDLE: StringName = &"idle"
## Abaixa o corpo (antecipação do salto e da broca) e levanta de volta.
const POSE_CROUCH: StringName = &"crouch"
const POSE_RISE: StringName = &"rise"
## Virada de lado: abaixa o corpo um instante e vira.
const POSE_TURN: StringName = &"turn"
## Pose da investida (broca para a frente girando, raspando a pata) e corrida.
const POSE_CHARGE: StringName = &"charge"
const POSE_RUN: StringName = &"run"
## No ar, punhos no alto.
const POSE_LEAP: StringName = &"leap"
## Broca cravada no chão (chamando as pedras).
const POSE_DRILL: StringName = &"drill"
## Afunda no chão girando as brocas e sai dele com as brocas para cima.
const POSE_DIG: StringName = &"dig"
const POSE_EMERGE: StringName = &"emerge"
## Tonto (corpo baixo; o balanço e as estrelinhas são por código).
const POSE_STUNNED: StringName = &"stunned"
## Derrota: desaba.
const POSE_COLLAPSE: StringName = &"collapse"
## Laranja da broca e das faíscas, poeira de pedra.
const GLINT_COLOR: Color = Color(1.0, 0.75, 0.3)
const SPARK_COLOR: Color = Color(1.0, 0.8, 0.45)
const DUST_COLOR: Color = Color(0.62, 0.58, 0.56)
## Cor dos cristais do minério raro (brilho ao bater na parede).
const CRYSTAL_COLOR: Color = Color(0.55, 0.9, 1.0)

@export_group("Comportamento")
## Pausa (s) entre ataques.
@export var idle_time: float = 0.9
@export var enraged_idle_time: float = 0.5
## Tempo (s) da apresentação depois de pousar.
@export var intro_time: float = 1.3
## Tempo (s) da broca girando no fim da apresentação.
@export var intro_roar_time: float = 0.6
## Reação (s) antes de virar quando o herói passa para o outro lado.
@export var turn_delay: float = 0.18
## Duração (s) da pose de virada.
@export var turn_time: float = 0.16

@export_group("Postura")
## Colisão em pé e na investida (origem nos pés). Na investida o corpo fica
## mais baixo (128 px): quem está no degrau de cima dos andaimes (144 px acima
## do chão) fica acima dele.
@export var standing_body_size: Vector2 = Vector2(96, 184)
@export var charge_body_size: Vector2 = Vector2(112, 128)

@export_group("Investida")
## Aviso (s): raspa a pata com a broca girando.
@export var charge_telegraph_time: float = 1.0
@export var enraged_charge_telegraph_time: float = 0.75
@export var charge_speed: float = 270.0
## Tempo (s) para chegar à velocidade máxima (arrancada).
@export var charge_accel_time: float = 0.35
@export var charge_damage: int = 3
## Segurança: tempo máximo (s) correndo.
@export var charge_max_time: float = 3.5
## Distância (px) que o corpo anda por quadro da corrida (medida nos pés
## apoiados, ver tools/build_rhino_boss.py). speed_scale = velocidade real /
## (passada x fps da animação).
@export var run_stride_per_frame: float = 11.0
## Uma nuvem de poeira atrás da pata a cada tantos segundos de aviso.
@export var scrape_dust_interval: float = 0.2
## Onde brilha o aviso (na ponta da broca da frente na pose `charge`).
@export var drill_tip_point: Vector2 = Vector2(140, -78)
## Furioso: pausa (s) entre bater na parede e virar para a 2ª investida, e
## aviso (s) da 2ª investida.
@export var charge_turn_time: float = 0.5
@export var charge_followup_telegraph_time: float = 0.6
## Quantas pedras caem quando ele bate na parede (normal e furioso).
@export var wall_rock_count: int = 2
@export var enraged_wall_rock_count: int = 3
@export var wall_hit_shake_strength: float = 5.0
@export var wall_hit_shake_time: float = 0.35

@export_group("Tonto")
## Tempo (s) tonto depois de bater na parede (janela de ataque).
@export var stun_time: float = 1.4
@export var stun_bounce_speed: float = 70.0
## Balanço (px) e ritmo (s) do corpo tonto, e estrelinhas sobre a cabeça.
@export var stun_wobble_distance: float = 4.0
@export var stun_wobble_period: float = 0.32
@export var stun_star_point: Vector2 = Vector2(20, -200)

@export_group("Salto")
## Aviso (s): abaixa o corpo.
@export var leap_telegraph_time: float = 0.55
@export var enraged_leap_telegraph_time: float = 0.4
@export var leap_jump_velocity: float = 560.0
@export var leap_max_horizontal_speed: float = 240.0
## Dano do corpo no ar (cair em cima do herói).
@export var leap_damage: int = 3
## Segurança: tempo máximo (s) no ar.
@export var leap_max_time: float = 2.2
## Assentar (s) depois do pouso: janela para o herói bater.
@export var leap_recover_time: float = 0.6
@export var land_shake_strength: float = 4.0
@export var land_shake_time: float = 0.3
## Onda que corre pelo chão (uma para cada lado, ao pousar) e de onde nasce
## (px de cada lado da origem).
@export var quake_wave_scene: PackedScene
@export var wave_offset_x: float = 52.0

@export_group("Pedras do teto")
@export var rock_scene: PackedScene
## Aviso (s): broca cravada antes de as pedras começarem a cair.
@export var drill_telegraph_time: float = 0.5
## Quantas pedras (normal e furioso).
@export var rock_count: int = 3
@export var enraged_rock_count: int = 5
## Distância mínima (px) entre duas pedras e da parede.
@export var rock_spacing: float = 64.0
@export var rock_wall_margin: float = 40.0
## Intervalo (s) entre as pedras começarem a avisar.
@export var rock_stagger: float = 0.15
## Tempo (s) com a broca cravada depois das marcas e levantando.
@export var drill_hold_time: float = 0.7
@export var drill_recover_time: float = 0.4
## Altura (px acima do chão) de onde as pedras caem.
@export var rock_drop_height: float = 300.0
## Limites (x no mundo) onde as pedras podem cair; a arena preenche.
@export var arena_left: float = 16.0
@export var arena_right: float = 752.0
## Onde a broca da frente entra no chão na pose `drill` (faíscas).
@export var drill_ground_point: Vector2 = Vector2(70, -4)

@export_group("Cavar")
## Aviso (s): brocas cravadas girando antes de afundar.
@export var burrow_telegraph_time: float = 0.45
## Tempo (s) afundando (animação `dig`).
@export var burrow_sink_time: float = 0.42
## Velocidade (px/s) por baixo da terra indo até o herói (furioso: mais rápido).
@export var burrow_speed: float = 170.0
## Tempo máximo (s) por baixo da terra antes de sair.
@export var burrow_max_time: float = 2.0
## Para de andar quando chega a essa distância (px) do herói.
@export var burrow_arrive_distance: float = 6.0
## Aviso (s): o chão treme e solta pedrinhas onde ele vai sair.
@export var burrow_warn_time: float = 0.6
@export var enraged_burrow_warn_time: float = 0.45
## Velocidade (px/s) do pulo ao sair do chão e dano de quem estiver em cima.
@export var emerge_jump_velocity: float = 420.0
@export var emerge_damage: int = 3
## Tempo (s) levantando depois de pousar (janela para o herói bater).
@export var burrow_recover_time: float = 0.7
## Uma nuvem de poeira no rastro a cada tantos segundos.
@export var burrow_trail_interval: float = 0.1

@export_group("Impactos")
## Poeira grande (pouso, arrancada, parede) e ampliação dela (combina com os
## pixels 2x do chefe).
@export var dust_scene: PackedScene
@export var dust_scale: float = 2.0

var _emerging: bool = false
var _leaping: bool = false
var _underground: bool = false
var _charging: bool = false
## Animação que entra quando a atual acabar (vazio = nenhuma).
var _queued_pose: StringName = &""

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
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
	flash_target = _sprite
	shake_target = _visual
	for child: Node in _state_machine.get_children():
		var state: BossRhinoState = child as BossRhinoState
		if state:
			state.boss = self
	setup_body_hitbox(contact_hitbox)
	_apply_posture()
	set_facing(facing)
	_state_label.visible = show_state_label
	_sprite.animation_finished.connect(_on_animation_finished)
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()


func _physics_process(delta: float) -> void:
	_state_machine.physics_update(delta)
	move_and_slide()


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction


## Aviso visual de ataque: fica avermelhado.
func set_telegraph(on: bool) -> void:
	_visual.modulate = TELEGRAPH_COLOR if on else Color.WHITE


## Na investida o corpo fica mais baixo (dá para pular por cima). Troca a
## colisão; a pose fica por conta do estado.
func set_charging(on: bool) -> void:
	if on == _charging:
		return
	_charging = on
	_apply_posture()
	_update_body_damage()


func is_charging() -> bool:
	return _charging


## Embaixo da terra: o desenho some e ele não leva nem dá dano.
func set_underground(on: bool) -> void:
	_underground = on
	_visual.visible = not on
	_hurtbox_shape.set_deferred(&"disabled", on)
	_contact_shape.set_deferred(&"disabled", on)


func is_underground() -> bool:
	return _underground


## Dano do corpo ao sair do chão.
func set_emerge_damage(on: bool) -> void:
	_emerging = on
	_update_body_damage()


## Dano do corpo no ar durante o salto (cair em cima machuca).
func set_leap_damage(on: bool) -> void:
	_leaping = on
	_update_body_damage()


## O corpo só machuca nos ataques que usam o corpo (fora deles, encostar não).
func _update_body_damage() -> void:
	if _emerging:
		set_body_attack(emerge_damage)
	elif _charging:
		set_body_attack(charge_damage)
	elif _leaping:
		set_body_attack(leap_damage)
	else:
		set_body_attack(0)


## Rastro por baixo da terra: poeira e pedrinhas pulando do chão.
## `big`: também uma nuvem de poeira grande.
func burrow_trail(big: bool) -> void:
	spawn_sparks(global_position, Vector2(0.0, -1.0), DUST_COLOR, 9)
	spawn_sparks(global_position, Vector2(-facing, -0.8), CRYSTAL_COLOR, 2)
	if big:
		spawn_dust(global_position)


## Aviso de saída: o chão racha e solta pedras e faíscas no lugar.
## `big`: também uma nuvem de poeira grande (no começo do aviso).
func burrow_warning(big: bool) -> void:
	spawn_sparks(global_position, Vector2(0.0, -1.0), DUST_COLOR, 12)
	spawn_sparks(global_position, Vector2(facing, -1.0), SPARK_COLOR, 6)
	spawn_sparks(global_position, Vector2(-facing, -1.0), SPARK_COLOR, 6)
	if big:
		spawn_dust(global_position)


## Sai do chão: tremor, poeira, faíscas e cristais voando.
func emerge_impact() -> void:
	request_screen_shake(land_shake_strength, land_shake_time)
	spawn_dust(global_position)
	spawn_sparks(global_position, Vector2(0.0, -1.0), DUST_COLOR, 14)
	spawn_sparks(global_position, Vector2(facing, -1.0), CRYSTAL_COLOR, 6)


## Pose do sprite (uma das POSE_*). Não reinicia se já estiver tocando.
func set_pose(pose: StringName) -> void:
	_queued_pose = &""
	_sprite.speed_scale = 1.0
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


## Casa a corrida com a velocidade real (pés presos ao chão):
## speed_scale = velocidade / (passada por quadro x fps da animação).
func sync_run_animation(speed: float) -> void:
	var fps: float = _sprite.sprite_frames.get_animation_speed(POSE_RUN)
	_sprite.speed_scale = absf(speed) / (run_stride_per_frame * fps)


## Desloca o desenho (px) sem mexer na física (balanço do tonto).
func set_sprite_offset(offset: Vector2) -> void:
	_sprite.position = _sprite_base_position + offset.round()


func set_visual_visible(on: bool) -> void:
	_visual.visible = on


## Nuvem de poeira grande num ponto do chão (mundo).
func spawn_dust(point: Vector2, direction: int = 0) -> void:
	if dust_scene == null:
		return
	var dust: OneShotEffect = dust_scene.instantiate() as OneShotEffect
	dust.global_position = point
	dust.scale = Vector2(dust_scale, dust_scale)
	if direction != 0:
		dust.face(direction)
	get_parent().add_child(dust)


## Pousou de um salto: tremor, poeira e faíscas de pedra nos pés.
func land_impact() -> void:
	request_screen_shake(land_shake_strength, land_shake_time)
	shake(2.0, 0.15)
	spawn_dust(global_position)
	for side: int in [-1, 1]:
		spawn_sparks(global_position + Vector2(side * LAND_SPARK_OFFSET, -2.0), Vector2(side, -0.6), DUST_COLOR, 8)


## Solta as duas ondas pelo chão, uma para cada lado.
func spawn_quake_waves() -> Array[Projectile]:
	var waves: Array[Projectile] = []
	if quake_wave_scene == null:
		return waves
	for side: int in [-1, 1]:
		var wave: Projectile = quake_wave_scene.instantiate() as Projectile
		wave.direction = side
		wave.global_position = global_position + Vector2(side * wave_offset_x, 0.0)
		add_projectile(wave)
		waves.append(wave)
	return waves


## Bateu na parede na investida: tremor forte, faíscas da broca, cristais
## voando e pedras caindo do teto.
func wall_impact() -> void:
	request_screen_shake(wall_hit_shake_strength, wall_hit_shake_time)
	shake(2.0, 0.2)
	var tip: Vector2 = to_world_point(Vector2(charge_body_size.x / 2.0, -charge_body_size.y * 0.8))
	spawn_sparks(tip, Vector2(-facing, -0.5), SPARK_COLOR, 14)
	spawn_sparks(tip, Vector2(-facing, -1.0), CRYSTAL_COLOR, 6)
	spawn_dust(global_position, -facing)
	drop_rocks(enraged_wall_rock_count if is_enraged() else wall_rock_count)


## A broca cravada no chão: faíscas e pedrinhas.
func drill_sparks() -> void:
	var point: Vector2 = to_world_point(drill_ground_point)
	spawn_sparks(point, Vector2(facing, -1.0), SPARK_COLOR, 6)
	spawn_sparks(point, Vector2(-facing, -1.0), DUST_COLOR, 4)


## Marca `count` lugares no chão e faz uma pedra cair em cada um. A primeira
## cai onde o herói está; as outras, espalhadas e afastadas entre si.
## Devolve as pedras criadas (o teste confere onde caem).
func drop_rocks(count: int) -> Array[RhinoRock]:
	var rocks: Array[RhinoRock] = []
	if rock_scene == null or count <= 0:
		return rocks
	var left: float = arena_left + rock_wall_margin
	var right: float = arena_right - rock_wall_margin
	var spots: Array[float] = []
	if target:
		spots.append(clampf(target.global_position.x, left, right))
	var tries: int = 0
	while spots.size() < count and tries < 60:
		tries += 1
		var x: float = randf_range(left, right)
		if spots.all(func(s: float) -> bool: return absf(s - x) >= rock_spacing):
			spots.append(x)
	for i: int in spots.size():
		var rock: RhinoRock = rock_scene.instantiate() as RhinoRock
		rock.drop_height = rock_drop_height
		rock.warn_delay = i * rock_stagger
		rock.global_position = Vector2(spots[i], global_position.y)
		add_projectile(rock)
		# o chefe atravessa (e arrebenta na investida) as pedras dele
		add_collision_exception_with(rock.get_body())
		rocks.append(rock)
	return rocks


## Investida: arrebenta as pedras caídas que estiverem no caminho.
func smash_rocks_in_path() -> void:
	var half: float = charge_body_size.x / 2.0 + CONTACT_SHRINK
	for node: Node in get_tree().get_nodes_in_group(PROJECTILE_GROUP):
		var rock: RhinoRock = node as RhinoRock
		if rock and rock.is_resting() and absf(rock.global_position.x - global_position.x) < half + rock.half_width:
			rock.shatter()


func _apply_posture() -> void:
	var size: Vector2 = charge_body_size if _charging else standing_body_size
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
	_state_machine.transition_to(BossRhinoState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
