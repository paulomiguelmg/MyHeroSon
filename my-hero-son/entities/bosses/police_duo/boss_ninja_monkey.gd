class_name BossNinjaMonkey
extends Boss

## As kunais da chuva acabaram de cair (o diretor da dupla emenda o corte
## relâmpago do porco depois disso).
signal rain_dropped

## Macaco ninja, o chefe do alto da dupla da Central da Polícia (ver
## reference/bosses/monkey/). Rápido e frágil: fica pendurado nas luminárias
## (vigas) por uma mão, sem gravidade, e se balança de uma para
## outra. Este script é o "corpo": física, visual e atalhos. As decisões
## ficam nos estados (pasta states/), como no Porco samurai.
##
## Ataques:
## - Leque de kunais (`kunai`): o olho acende (`kunai_warn_time`) e ele
##   atira `kunai_count` kunais em leque mirado no peito do herói.
## - Voadora (`dive`): solta da viga e despenca em cima do herói; fica
##   `landed_time` no chão (a janela: aí qualquer tiro pega) e volta a uma viga.
## - Chuva de kunais (`kunai_rain`, o ataque em dupla): marcas nos cinco
##   degraus e, `rain_mark_time` depois, kunais caem do teto em cima deles.
## Pendurado, só a parte de baixo (torso e pernas) pega golpes: do chão o
## tiro passa por baixo; do degrau ou pulando, acerta.
## Katana (o porco caiu): a voadora vira corte ao pousar e ele troca de viga
## mais rápido (`katana_speed_multiplier`).
##
## Origem: nos pés quando está de pé; pendurado, no ponto em que a mão
## segura a viga. As poses da prancha usam o mesmo pivô.

## Nomes dos ataques (o diretor da dupla usa).
const ATTACK_CROSSFIRE: StringName = &"crossfire"
const ATTACK_KUNAI: StringName = &"kunai"
const ATTACK_DIVE: StringName = &"dive"
const ATTACK_RAIN: StringName = &"kunai_rain"
## Trocar de viga (não é ataque, mas entra no sorteio do que fazer).
const ACTION_SWING: StringName = &"swing"
## Sorteio do que fazer na viga e repetições seguidas permitidas
## (`Boss.pick_attack`). O estado Perch e o diretor da dupla usam.
const ACTION_CHOICES: Array[StringName] = [ATTACK_CROSSFIRE, ATTACK_KUNAI, ATTACK_DIVE, ACTION_SWING]
const MAX_REPEATS: int = 2
## Altura (px) do peito do herói acima dos pés (mira das kunais).
const TARGET_CHEST_HEIGHT: float = 26.0
const TELEGRAPH_COLOR: Color = Color(1.0, 0.5, 0.4)
const EYE_COLOR: Color = Color(1.0, 0.25, 0.2)
const GLINT_COLOR: Color = Color(1.0, 0.95, 0.75)
const SPARK_COLOR: Color = Color(1.0, 0.9, 0.6)
const DUST_COLOR: Color = Color(0.55, 0.57, 0.65)
## Mira sem herói: um ponto à frente e abaixo (px).
const FALLBACK_AIM: Vector2 = Vector2(100, 100)
## Efeitos do pouso: tremida do desenho (px, s), poeira (px de cada lado,
## px acima dos pés, quantidade e direção para cima).
const LAND_SHAKE: Vector2 = Vector2(1.5, 0.12)
const LAND_DUST_SIDE: float = 12.0
const LAND_DUST_RISE: float = 2.0
const LAND_DUST_AMOUNT: int = 6
const LAND_DUST_LIFT: float = -0.6
## Faíscas do corte da katana (quantidade e direção para cima).
const KATANA_SPARK_AMOUNT: int = 10
const KATANA_SPARK_LIFT: float = -0.3
## Tremida do desenho (px, s) ao pegar a katana.
const KATANA_PICKUP_SHAKE: Vector2 = Vector2(2.0, 0.3)

@export_group("Comportamento")
## Escolhe os ataques sozinho (desligar quando outro, como o diretor da
## dupla ou um teste, manda nos ataques).
@export var auto_attack: bool = true
## Tempo (s) na viga antes de agir (normal e furioso).
@export var idle_time: float = 1.0
@export var enraged_idle_time: float = 0.65
## Tempo (s) da apresentação.
@export var intro_time: float = 1.0
## Nó com as vigas (Marker2D filhos) e os degraus finos (alvo da chuva).
@export var perch_markers: Node
@export var rain_steps: GreyboxLayout

@export_group("Corpo")
## Onde as mãos seguram a viga (px abaixo do Marker2D: embaixo da luminária).
@export var hang_offset: float = 6.0
## Comprimento (px) do corpo: ao soltar da viga, os pés descem isso para o
## corpo continuar no mesmo lugar (de cabeça para cima).
@export var body_length: float = 96.0
## Pontos do olho e da mão (de pé, olhando para a direita).
@export var eye_point: Vector2 = Vector2(1, -36)
@export var hand_point: Vector2 = Vector2(21, -58)
## Hurtbox na aterrissagem e pendurado (torso e pernas, a partir de
## `hanging_hurt_top` px abaixo da mão até o fim do corpo).
@export var standing_hurt_size: Vector2 = Vector2(42, 61)
@export var hanging_hurt_size: Vector2 = Vector2(36, 60)
@export var hanging_hurt_top: float = 40.0

@export_group("Kunai")
@export var kunai_scene: PackedScene = preload("res://entities/bosses/police_duo/kunai.tscn")
@export var kunai_count: int = 3
@export var kunai_spread_deg: float = 14.0
@export var kunai_damage: int = 2
@export var kunai_speed: float = 405.0
## Aviso (s): o olho aceso antes do arremesso.
@export var kunai_warn_time: float = 0.45
## Tempo (s) parado depois do arremesso.
@export var kunai_recover_time: float = 0.35

@export_group("Voadora")
## Aviso (s): avermelhado com o olho aceso, antes de soltar da viga.
@export var dive_warn_time: float = 0.5
@export var dive_damage: int = 3
@export var dive_max_horizontal_speed: float = 920.0
## Segurança: tempo máximo (s) caindo.
@export var dive_max_time: float = 2.0
## Até onde (px) procura o chão embaixo do herói para calcular a queda.
@export var dive_floor_probe: float = 800.0
## Janela (s) no chão depois de pousar.
@export var landed_time: float = 0.85
@export var land_shake_strength: float = 2.0
@export var land_shake_time: float = 0.15

@export_group("Balanço")
## Tempo (s) para ir de uma viga a outra (ou do chão para a viga).
@export var swing_time: float = 0.62
## Quanto (px) o balanço desce no meio do caminho entre duas vigas.
@export var swing_dip: float = 48.0
## Quanto (px) o salto do chão para a viga passa acima da linha reta.
@export var leap_arc: float = 40.0

@export_group("Chuva de kunais")
@export var rain_count: int = 15
## Folga (px) somada à largura de cada grupo de kunais (sem vão entre eles).
@export var rain_overlap: float = 2.0
## Aviso (s): marca nos degraus antes de as kunais caírem.
@export var rain_mark_time: float = 0.5
## Preparação (s): joga as kunais para cima antes das marcas.
@export var rain_windup_time: float = 0.3
## De onde as kunais caem (y, logo abaixo do teto) e a velocidade (px/s).
@export var rain_top: float = -198.0
@export var rain_speed: float = 800.0
@export var rain_damage: int = 2
## Tempo (s) na viga depois de as kunais caírem.
@export var rain_recover_time: float = 0.6

@export_group("Katana")
@export var katana_speed_multiplier: float = 1.3
@export var katana_damage: int = 3
## Tempo (s) com o corte ligado ao pousar.
@export var katana_active_time: float = 0.15
## Centro da área do corte (à frente, olhando para a direita).
@export var katana_offset: Vector2 = Vector2(32, -29)

## Posições das vigas (os Marker2D da arena).
var perches: Array[Vector2] = []
## Viga onde está (ou para onde vai).
var perch_index: int = 0
## Pendurado pela mão na viga, sem gravidade.
var hanging: bool = true
## Voando num balanço (a posição é posta pelo estado, sem física).
var flying: bool = false
## O porco caiu: pegou a katana dele.
var has_katana: bool = false
## Olho aceso (aviso de ataque).
var eye_lit: bool = false

# Recortes individuais. Pivô da mão fechada nas três poses suspensas e
# dos pés nas outras. As lâminas lançadas são os projéteis de verdade.
enum Pose { GRIP, AIM, THROW, KICK, LAND, SLASH }
const FRAMES := [
	Rect2(124, 0, 363, 485), Rect2(630, 0, 377, 485), Rect2(1151, 0, 359, 499),
	Rect2(0, 550, 507, 353), Rect2(542, 648, 411, 335), Rect2(954, 609, 582, 367),
]
const PIVOTS := [
	Vector2(223, 30), Vector2(735, 30), Vector2(1247, 30),
	Vector2(209, 878), Vector2(719, 963), Vector2(1300, 958),
]
var _sway := 0.0
## Mantém a vez do Macaco entre os dois leques.
var crossing: bool = false
var _pose_angle := 0.0
var _ribbon: Line2D
var _telegraph: bool = false
var _katana_timer: float = 0.0
var _hurt_shape: RectangleShape2D

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var katana_hitbox: HitboxComponent = $KatanaHitbox
@onready var _hurtbox: HurtboxComponent = $Hurtbox
@onready var _hurt_shape_node: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _visual: Node2D = $Visual
@onready var _hand := Sprite2D.new()
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _eye: ColorRect = $Visual/Eye
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	# A mão passa à esquerda das facas soltas da prancha. Só a parte
	# superior dessa faixa pertence ao personagem.
	_hand.texture = _sprite.texture
	_hand.region_enabled = true
	_hand.region_rect = Rect2(1090, 201, 61, 156)
	_hand.centered = false
	_hand.flip_h = true
	_hand.position = Vector2(96, 171)
	_hand.visible = false
	_sprite.add_child(_hand)
	flash_target = _sprite
	_ribbon = Line2D.new()
	_ribbon.z_index = -1
	_ribbon.top_level = true
	_ribbon.width = 6.0
	_ribbon.gradient = Gradient.new()
	_ribbon.gradient.colors = PackedColorArray([Color("f6223600"), Color("ff593fb0")])
	add_child(_ribbon)
	shake_target = _visual
	# forma própria: o tamanho muda pendurado/de pé
	_hurt_shape = (_hurt_shape_node.shape as RectangleShape2D).duplicate() as RectangleShape2D
	_hurt_shape_node.shape = _hurt_shape
	for child: Node in _state_machine.get_children():
		var state: BossNinjaMonkeyState = child as BossNinjaMonkeyState
		if state:
			state.boss = self
	setup_body_hitbox(contact_hitbox)
	katana_hitbox.damage = katana_damage
	katana_hitbox.active = false
	_read_perches()
	perch_index = get_nearest_perch(global_position)
	set_facing(facing)
	set_hanging(true)
	global_position = get_perch_point(perch_index)
	_eye.position = Vector2(eye_point.x - 2, -eye_point.y - 2)
	set_eye_lit(false)
	_state_label.visible = show_state_label
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()
	_update_art(0.0)


func _physics_process(delta: float) -> void:
	if _katana_timer > 0.0:
		_katana_timer = maxf(_katana_timer - delta, 0.0)
		if _katana_timer == 0.0:
			katana_hitbox.active = false
	_state_machine.physics_update(delta)
	if not hanging and not flying:
		move_and_slide()
	_update_art(delta)


func _update_art(delta: float) -> void:
	_sway = fmod(_sway + delta * 3.0, TAU)
	var state := _state_machine.current_state.name
	var pose := Pose.GRIP
	if hanging:
		if state == BossNinjaMonkeyState.KUNAI or state == BossNinjaMonkeyState.KUNAI_RAIN:
			pose = Pose.AIM if _telegraph else Pose.THROW
	elif flying:
		pose = Pose.GRIP
	elif state == BossNinjaMonkeyState.DIVE:
		pose = Pose.KICK
	else:
		pose = Pose.SLASH if katana_hitbox.active else Pose.LAND
	var rect: Rect2 = FRAMES[pose]
	var pivot: Vector2 = PIVOTS[pose]
	_sprite.region_rect = rect
	_sprite.scale = Vector2.ONE * (0.215 if pose < Pose.KICK else 0.19)
	_hand.visible = pose == Pose.THROW
	_sprite.offset = Vector2(pivot.x - rect.end.x, rect.position.y - pivot.y)
	_sprite.position = Vector2(0, -body_length if flying and not hanging else 0.0)
	_sprite.rotation = _pose_angle
	if pose == Pose.GRIP and not flying:
		_sprite.rotation += -.28 if state == BossNinjaMonkeyState.DIVE else .08 * sin(_sway)
	if not hanging or crossing:
		var center := Vector2(0, body_length * (.5 if hanging else -.5))
		_sprite.position = center + (_sprite.position - center).rotated(_pose_angle)
	var eye := Vector2(eye_point.x, -eye_point.y)
	_eye.position = _sprite.position + eye.rotated(_sprite.rotation) - Vector2(2, 2)
	if pose == Pose.LAND:
		_sprite.scale.y += 0.006 * sin(_sway * 2)
	# Um rastro curto segue o lenço, inclusive durante a cambalhota.
	if flying or (not hanging and not is_on_floor() and is_attacking()):
		_ribbon.add_point(_sprite.to_global(Vector2(-40, 240 if flying else -230)))
		if _ribbon.get_point_count() > 7:
			_ribbon.remove_point(0)
	elif _ribbon.get_point_count() > 0:
		_ribbon.remove_point(0)


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction
	katana_hitbox.position = Vector2(katana_offset.x * direction, katana_offset.y)


## Mais rápido furioso e com a katana.
func get_speed_multiplier() -> float:
	return super() * (katana_speed_multiplier if has_katana else 1.0)


## O referencial muda dos pés para a mão ao agarrar o suporte.
func to_world_point(local_point: Vector2) -> Vector2:
	var y: float = -local_point.y if hanging else local_point.y
	return global_position + Vector2(local_point.x * facing, y)


## Começa um ataque. Só
## funciona pendurado e parado na viga (`is_ready_to_attack`).
func start_attack(attack_name: StringName) -> void:
	if health.is_dead() or not is_ready_to_attack():
		return
	match attack_name:
		ATTACK_CROSSFIRE:
			_state_machine.transition_to(BossNinjaMonkeyState.KUNAI, {"crossfire": true})
		ATTACK_KUNAI:
			_state_machine.transition_to(BossNinjaMonkeyState.KUNAI)
		ATTACK_DIVE:
			_state_machine.transition_to(BossNinjaMonkeyState.DIVE)
		ATTACK_RAIN:
			_state_machine.transition_to(BossNinjaMonkeyState.KUNAI_RAIN)
		_:
			push_warning("BossNinjaMonkey: ataque '%s' não existe." % attack_name)


## Faz uma ação do sorteio: um ataque ou `ACTION_SWING` (troca de viga).
func start_action(action: StringName) -> void:
	if action == ACTION_SWING:
		if is_ready_to_attack():
			swing_to(get_other_perch())
	else:
		start_attack(action)


func is_attacking() -> bool:
	var current: StringName = _state_machine.current_state.name
	return crossing or current == BossNinjaMonkeyState.KUNAI or current == BossNinjaMonkeyState.DIVE \
		or current == BossNinjaMonkeyState.KUNAI_RAIN


## Pronto para um ataque novo (parado numa viga).
func is_ready_to_attack() -> bool:
	return _state_machine.current_state.name == BossNinjaMonkeyState.PERCH


## Vai direto para a viga `index`, parado (testes e diretor da dupla).
func snap_to_perch(index: int) -> void:
	if health.is_dead() or perches.is_empty():
		return
	perch_index = clampi(index, 0, perches.size() - 1)
	flying = false
	velocity = Vector2.ZERO
	set_hanging(true)
	global_position = get_perch_point(perch_index)
	_state_machine.transition_to(BossNinjaMonkeyState.PERCH)


## Balança até a viga `index`.
func swing_to(index: int) -> void:
	if health.is_dead() or perches.is_empty():
		return
	_state_machine.transition_to(BossNinjaMonkeyState.SWING, {"to": clampi(index, 0, perches.size() - 1)})


## Tempo (s) do balanço de uma viga a outra (mais rápido com a katana e furioso).
func get_swing_duration() -> float:
	return swing_time / get_speed_multiplier()


## Onde os pés seguram a viga `index` (mundo).
func get_perch_point(index: int) -> Vector2:
	if perches.is_empty():
		return global_position
	return perches[index] + Vector2(0.0, hang_offset)


func get_nearest_perch(point: Vector2) -> int:
	var best: int = 0
	for i: int in perches.size():
		if perches[i].distance_to(point) < perches[best].distance_to(point):
			best = i
	return best


## Procura o flanco oposto de Miguel, sem atravessar a sala inteira num salto.
func flank_perch() -> int:
	var aim_x := get_target_point().x
	var side := 1.0 if aim_x > global_position.x else -1.0
	var ideal := aim_x + side * 155.0
	var best := perch_index
	var score := INF
	for i in perches.size():
		if i == perch_index:
			continue
		var travel := absf(perches[i].x - global_position.x)
		var cost := absf(perches[i].x - ideal) + maxf(0, travel - 390.0) * 2.0
		if cost < score:
			score = cost
			best = i
	return best


## A prancha nova usa a mão como pivô. A pose é aplicada após a física.
func lean(angle: float) -> void:
	_pose_angle = angle


func roll_body(angle: float) -> void:
	_pose_angle = angle


## Outra viga sorteada (para o balanço).
func get_other_perch() -> int:
	if perches.size() < 2:
		return perch_index
	var options: Array[int] = []
	for i: int in perches.size():
		if i != perch_index:
			options.append(i)
	return options.pick_random()


## Pendura na viga (hurtbox na altura do torso e pernas) ou
## fica de pé. Pendurado não tem gravidade.
func set_hanging(on: bool) -> void:
	hanging = on
	# A antiga área de contato ficava acima da mão durante o balanço.
	contact_hitbox.position.y = 104.0 if on else 0.0
	if on:
		velocity = Vector2.ZERO
		_hurt_shape.size = hanging_hurt_size
		_hurt_shape_node.position = Vector2(0.0, hanging_hurt_top + hanging_hurt_size.y / 2.0)
	else:
		_hurt_shape.size = standing_hurt_size
		_hurt_shape_node.position = Vector2(0.0, -standing_hurt_size.y / 2.0)


## Solta da viga: fica de pé com o corpo no mesmo lugar (os pés descem).
func drop_from_perch() -> void:
	if not hanging:
		return
	set_hanging(false)
	global_position.y += body_length


## Peito do herói (mira das kunais).
func get_target_point() -> Vector2:
	if target == null:
		return global_position + Vector2(facing * FALLBACK_AIM.x, FALLBACK_AIM.y)
	return target.global_position + Vector2(0.0, -TARGET_CHEST_HEIGHT)


## Aviso visual de ataque: fica avermelhado.
func set_telegraph(on: bool) -> void:
	_telegraph = on
	_visual.modulate = TELEGRAPH_COLOR if on else Color.WHITE


func set_eye_lit(on: bool) -> void:
	eye_lit = on
	_eye.visible = on


## Brilho de aviso no olho (o olho fica aceso até `set_eye_lit(false)`).
func eye_glint() -> void:
	set_eye_lit(true)
	spawn_glint(eye_point, EYE_COLOR)


## Leque de kunais mirado no peito do herói.
func throw_kunais() -> void:
	var origin: Vector2 = to_world_point(hand_point)
	Audio.play(&"feather_small", origin, 0.0)
	var base: Vector2 = (get_target_point() - origin).normalized()
	for i: int in kunai_count:
		var angle: float = (i - (kunai_count - 1) / 2.0) * kunai_spread_deg
		_spawn_kunai(origin, base.rotated(deg_to_rad(angle)), kunai_speed, kunai_damage)


## Onde a chuva cai: um pedaço da superfície de um degrau por grupo de
## kunais (x, y = superfície, largura). As `rain_count` quedas se dividem
## entre os degraus (o resto vai para os primeiros) e cada degrau é coberto
## de ponta a ponta, sem vão.
func get_rain_drops() -> Array[Rect2]:
	var drops: Array[Rect2] = []
	if rain_steps == null or rain_steps.blocks.is_empty():
		return drops
	var step_count: int = rain_steps.blocks.size()
	for s_index: int in step_count:
		var block: Rect2 = rain_steps.blocks[s_index]
		var count: int = floori(float(rain_count) / step_count) + (1 if s_index < rain_count % step_count else 0)
		if count <= 0:
			continue
		var width: float = block.size.x / count
		var top_left: Vector2 = rain_steps.global_position + block.position
		for i: int in count:
			drops.append(Rect2(top_left.x + width * i, top_left.y, width, 0.0))
	return drops


## Marca de aviso no meio de um pedaço da chuva (dura até a kunai chegar).
func spawn_rain_mark(drop: Rect2) -> void:
	var point := Vector2(drop.get_center().x, drop.position.y)
	var fall_time: float = (point.y - rain_top) / rain_speed
	var mark: KunaiMark = KunaiMark.create(rain_mark_time + fall_time)
	mark.height = point.y - rain_top
	mark.release = rain_mark_time
	mark.count = maxi(1, int((drop.size.x + rain_overlap) / Kunai.CLUSTER_GAP))
	mark.global_position = point
	add_projectile(mark)


## Grupo de kunais caindo reto do teto em cima de um pedaço do degrau. Finca
## no degrau (não passa para quem está embaixo).
func drop_rain_kunai(drop: Rect2) -> void:
	_spawn_kunai(Vector2(drop.get_center().x, rain_top), Vector2.DOWN, rain_speed, rain_damage,
		drop.size.x + rain_overlap, drop.position.y)


## Y do chão (camada world) embaixo de `x`, procurando a partir de `from_y`
## (sem chão: `from_y` + `dive_floor_probe`).
func find_floor_y(x: float, from_y: float) -> float:
	var query := PhysicsRayQueryParameters2D.create(
		Vector2(x, from_y), Vector2(x, from_y + dive_floor_probe), collision_mask, [get_rid()])
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector2).y if not hit.is_empty() else from_y + dive_floor_probe


## Pousou da voadora: tremor e poeira; com a katana, o corte à frente.
func land_impact() -> void:
	Audio.play(&"land_heavy", global_position, 0.0)
	request_screen_shake(land_shake_strength, land_shake_time)
	shake(LAND_SHAKE.x, LAND_SHAKE.y)
	for side: int in [-1, 1]:
		spawn_sparks(global_position + Vector2(side * LAND_DUST_SIDE, -LAND_DUST_RISE),
			Vector2(side, LAND_DUST_LIFT), DUST_COLOR, LAND_DUST_AMOUNT)
	if has_katana:
		face_target()
		katana_slash()


## Corte da katana à frente (área `katana_hitbox`).
func katana_slash() -> void:
	Audio.play(&"slash", global_position, 0.0)
	katana_hitbox.damage = katana_damage
	katana_hitbox.reset_hits()
	katana_hitbox.active = true
	_katana_timer = katana_active_time
	spawn_sparks(to_world_point(katana_offset), Vector2(facing, KATANA_SPARK_LIFT), SPARK_COLOR, KATANA_SPARK_AMOUNT)


func stop_katana() -> void:
	_katana_timer = 0.0
	katana_hitbox.active = false


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


## O porco caiu: pega a katana (voadora vira corte, balanço mais rápido).
## A arena pode avisar um macaco que já caiu: aí não faz nada.
func on_partner_defeated() -> void:
	if health.is_dead():
		return
	has_katana = true
	spawn_glint(hand_point, GLINT_COLOR)
	shake(KATANA_PICKUP_SHAKE.x, KATANA_PICKUP_SHAKE.y)


func _read_perches() -> void:
	perches.clear()
	if perch_markers:
		for child: Node in perch_markers.get_children():
			var marker: Marker2D = child as Marker2D
			if marker:
				perches.append(marker.global_position)
	if perches.is_empty():
		perches.append(global_position - Vector2(0.0, hang_offset))


## Cria uma kunai. `width` > 0 = grupo largo (ver Kunai.hit_width);
## `step_y` = altura da plataforma que deve deter a chuva.
func _spawn_kunai(point: Vector2, direction: Vector2, speed: float, damage: int,
		width: float = 0.0, step_y: float = INF) -> void:
	if kunai_scene == null:
		return
	var kunai: Kunai = kunai_scene.instantiate() as Kunai
	kunai.aim_direction = direction
	kunai.direction = int(signf(direction.x)) if direction.x != 0.0 else facing
	kunai.rotation = direction.angle()
	kunai.speed = speed
	kunai.damage = damage
	kunai.hit_width = width
	kunai.sticks_on_platforms = is_finite(step_y)
	kunai.step_y = step_y
	kunai.global_position = point
	add_projectile(kunai)


func _on_died() -> void:
	_state_machine.transition_to(BossNinjaMonkeyState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
