class_name BossSamuraiPig
extends Boss

## Porco samurai, o chefe do chão da dupla da Central da Polícia (ver
## reference/bosses/samurai_pig/). Forte, de katana, e sempre em movimento.
## Este script é o "corpo": física, visual, guarda, áreas de dano e atalhos.
## As decisões ficam nos estados (pasta states/), como no Rinoceronte.
##
## Entre os ataques ele se mexe pela arena em guarda (estado Guard): corre
## até o herói quando está longe, anda gingando perto dele, recua com um
## pulinho quando o herói cola e, encurralado na parede, salta por cima do
## herói para mudar de lado. Vira rápido.
## Ataques:
## - Corte relâmpago (`iai`): agacha com a mão no cabo e a lâmina brilhando
##   (`iai_warn_time`) e atravessa a arena rente ao chão até a parede. Pule ou
##   suba num degrau: o corte passa por baixo.
## - Combo de 3 cortes (`combo`): corre até o herói e encadeia corte
##   descendo, corte subindo e estocada com passo longo. Pule ou recue.
## - Tornado de lâmina (`spin`): gira a katana como hélice na frente do corpo
##   e avança pela arena. Pule ou suba no degrau.
## - Katana bumerangue (`throw`): arremessa a 2ª katana (a das costas), que
##   vai até perto da parede e volta para a mão dele, acertando de novo.
## - Golpe de cima (`overhead`): salta alto na direção do herói, para no ar e
##   mergulha cravando a katana no chão; solta duas ondas, uma para cada lado.
## - Guarda: de frente, bloqueia os golpes que vêm da frente (decide pela
##   posição de quem atacou). Acerte pelas costas, de cima, ou logo depois de
##   um ataque (`guard_open_time`). O apoio dos policiais abre a guarda por
##   um tempo (`break_guard`).
## Duelo (o parceiro caiu) e fúria: luta com as duas katanas (a 2ª na outra
## mão), fica mais rápido e o combo emenda direto no tornado. No duelo larga a
## guarda de vez e o corte relâmpago solta uma onda no fim.
##
## Sem diretor ele escolhe os ataques sozinho (`auto_attack`); na arena da
## dupla o `DuoDirector` desliga isso e manda nos ataques com `start_attack`.
## Arte: SpriteFrames de lado (`body_frames`, animações com os nomes POSE_*).
## Sem ele, mostra a pose base parada (o resto continua funcionando).

## Nomes dos ataques (o diretor da dupla usa).
const ATTACK_IAI: StringName = &"iai"
const ATTACK_OVERHEAD: StringName = &"overhead"
const ATTACK_COMBO: StringName = &"combo"
const ATTACK_SPIN: StringName = &"spin"
const ATTACK_THROW: StringName = &"throw"
## Sorteio dos ataques (o combo sai mais) e repetições seguidas permitidas
## (`Boss.pick_attack`). O estado Guard e o diretor da dupla usam.
const ATTACK_CHOICES: Array[StringName] = [
	ATTACK_COMBO, ATTACK_COMBO, ATTACK_IAI, ATTACK_SPIN, ATTACK_THROW, ATTACK_OVERHEAD,
]
const MAX_REPEATS: int = 2
## Nomes das animações do SpriteFrames (contrato com a arte).
const POSE_IDLE: StringName = &"idle"
const POSE_WALK: StringName = &"walk"
const POSE_RUN: StringName = &"run"
const POSE_GUARD: StringName = &"guard"
const POSE_JUMP: StringName = &"jump"
const POSE_FALL: StringName = &"fall"
const POSE_DIVE: StringName = &"dive"
const POSE_HURT: StringName = &"hurt"
const POSE_IAI_READY: StringName = &"iai_ready"
const POSE_IAI_DASH: StringName = &"iai_dash"
const POSE_CUTS: Array[StringName] = [&"cut_1", &"cut_2", &"cut_3"]
const POSE_OVERHEAD_RAISE: StringName = &"overhead_raise"
const POSE_OVERHEAD_SLAM: StringName = &"overhead_slam"
const POSE_SPIN: StringName = &"spin"
const POSE_THROW: StringName = &"throw"
const POSE_CATCH: StringName = &"catch"
const POSE_DEAD: StringName = &"dead"
## Se a animação pedida não existir, tenta esta (e depois a pose idle).
const POSE_FALLBACKS: Dictionary[StringName, StringName] = {
	&"guard": &"idle",
	&"walk": &"guard",
	&"run": &"walk",
	&"fall": &"jump",
	&"dive": &"overhead_slam",
	&"hurt": &"guard",
	&"iai_ready": &"guard",
	&"iai_dash": &"cut_3",
	&"overhead_raise": &"jump",
	&"overhead_slam": &"cut_1",
	&"catch": &"guard",
	&"dead": &"hurt",
}
## Aviso de ataque (avermelhado) e tom de aço da guarda.
const TELEGRAPH_COLOR: Color = Color(1.0, 0.45, 0.35)
const GUARD_COLOR: Color = Color(0.82, 0.88, 1.0)
## Brilho da lâmina e faíscas da katana batendo.
const GLINT_COLOR: Color = Color(1.0, 0.95, 0.75)
const SPARK_COLOR: Color = Color(1.0, 0.9, 0.6)
const DUST_COLOR: Color = Color(0.55, 0.57, 0.65)
## Abaixo desta velocidade (px/s) ele conta como parado (pose de guarda).
const WALK_MIN_SPEED: float = 6.0
## Altura (px acima dos pés) do raio que procura a parede perto dele.
const WALL_PROBE_HEIGHT: float = 24.0
## Onde brilha o aviso de duelo (olhando para a direita): acima da cabeça.
const DUEL_GLINT_POINT: Vector2 = Vector2(16, -100)
## Ponto da mão na katana provisória (px a partir do canto de cima à esquerda).
const PLACEHOLDER_HAND_PIXEL: Vector2 = Vector2(4, 2)
## Folga (px) entre a parede e a katana quando ela nasceria dentro dela.
const KATANA_WALL_GAP: float = 6.0
## Katana provisória desenhada por código (sem a arte da katana): tamanho
## (px) e cores da lâmina, do fio e do cabo.
const PLACEHOLDER_KATANA_SIZE: Vector2i = Vector2i(44, 5)
const PLACEHOLDER_HANDLE_LENGTH: int = 12
const PLACEHOLDER_BLADE_COLOR: Color = Color(0.82, 0.86, 0.92)
const PLACEHOLDER_EDGE_COLOR: Color = Color(1.0, 1.0, 1.0)
const PLACEHOLDER_HANDLE_COLOR: Color = Color(0.55, 0.12, 0.12)
const PLACEHOLDER_OUTLINE_COLOR: Color = Color(0.12, 0.12, 0.16)

@export_group("Arte")
## Animações do porco de lado (vazio = pose base parada).
@export var body_frames: SpriteFrames
## A katana sozinha (2ª katana na mão no duelo/fúria e no bumerangue).
## Vazio = katana provisória desenhada por código.
@export var katana_texture: Texture2D
## Ponto da mão na arte da katana (px a partir do canto de cima à esquerda):
## o desenho gira e fica preso à mão por ele.
@export var katana_hand_pixel: Vector2 = Vector2(8, 8)
## Faixa de quadros quadrados da katana girando (tornado e bumerangue), com o
## pivô no centro. Vazio = gira a katana sozinha.
@export var katana_spin_texture: Texture2D
## Mostra a lâmina girando por código no tornado mesmo com a arte do corpo
## (a animação `spin` da arte já gira a katana na mão).
@export var spin_blade_with_art: bool = false
## Passada das animações de andar e correr (px por quadro, medida na arte):
## os pés ficam presos ao chão (speed_scale = velocidade / (passada × fps)).
@export var walk_stride_per_frame: float = 8.2
@export var run_stride_per_frame: float = 14.8
## Tempo (s) da pose de dano quando apanha andando ou na janela.
@export var hurt_pose_time: float = 0.18

@export_group("Comportamento")
## Escolhe os ataques sozinho (desligar quando outro, como o diretor da
## dupla ou um teste, manda nos ataques).
@export var auto_attack: bool = true
## Tempo (s) em guarda antes de atacar (normal e furioso).
@export var idle_time: float = 1.1
@export var enraged_idle_time: float = 0.7
## Tempo mínimo (s) se mexendo em guarda antes de poder atacar de novo
## (normal e com duas katanas): entre um ataque e outro ele sempre anda.
@export var stalk_min_time: float = 0.5
@export var dual_stalk_min_time: float = 0.3
## Tempo (s) da apresentação.
@export var intro_time: float = 1.0
## Reação (s) antes de virar quando o herói passa para o outro lado (rápida,
## mas ainda dá tempo de bater pelas costas).
@export var turn_delay: float = 0.3

@export_group("Movimento em guarda")
## Desligado, fica parado em guarda (só testes que precisam dele quieto).
@export var stalk_moves: bool = true
## Andar (px/s) perto do herói e correr (px/s) quando está longe; aceleração
## e freada (px/s²).
@export var walk_speed: float = 80.0
@export var run_speed: float = 175.0
@export var walk_accel: float = 700.0
## Distância (px) que ele tenta manter do herói (perto o bastante para um
## corte); mais perto que `stalk_near_distance` recua; mais longe que
## `stalk_far_distance` corre até ele.
@export var stalk_distance: float = 84.0
@export var stalk_near_distance: float = 56.0
@export var stalk_far_distance: float = 150.0
## Quanto (px) recua andando e quanto ginga parado (para os lados).
@export var retreat_distance: float = 56.0
@export var shuffle_distance: float = 28.0
## Chegou ao ponto quando falta menos que isto (px).
@export var walk_arrive_distance: float = 6.0
## A cada quanto tempo (s, sorteado entre os dois) decide o próximo passo.
@export var plan_time_min: float = 0.45
@export var plan_time_max: float = 1.0
## Pulinho para trás quando o herói cola (velocidade para cima e para trás,
## px/s) e a chance de recuar pulando em vez de andar.
@export var hop_back_velocity: Vector2 = Vector2(170.0, 260.0)
@export_range(0.0, 1.0) var hop_back_chance: float = 0.6
## Encurralado (parede atrás a menos de `cornered_distance` px) e com o
## herói perto, salta por cima dele (subida em px/s) e cai do outro lado a
## `stalk_distance` px dele.
@export var cornered_distance: float = 44.0
@export var leap_over_velocity: float = 560.0
@export var leap_over_max_speed: float = 300.0

@export_group("Guarda")
## Janela (s) de guarda aberta depois de cada ataque.
@export var guard_open_time: float = 1.0
## A guarda cobre do chão até esta altura (px); golpes acima dela (cabeça e
## ombros: tiro pulando, golpe no ar) entram. O corpo tem 104 px: do chão o
## tiro do herói (boca a ~35 px dos pés) bate na guarda; pulando, entra.
@export var guard_cover_height: float = 68.0

@export_group("Corte relâmpago")
## Aviso (s): agachado, com a lâmina brilhando.
@export var iai_warn_time: float = 0.7
@export var iai_speed: float = 520.0
@export var iai_damage: int = 3
## Segurança: tempo máximo (s) correndo.
@export var iai_max_time: float = 1.6
## Tempo (s) parado depois de atravessar, antes da janela.
@export var iai_recover_time: float = 0.4
## Onde brilha a lâmina no aviso (olhando para a direita).
@export var blade_point: Vector2 = Vector2(44, -40)

@export_group("Combo de 3 cortes")
## Corre (px/s) até o herói antes do 1º corte, até ficar a `combo_reach`
## px dele: só corta perto (nunca no vazio). Segurança: se não chegar em
## `combo_approach_max_time` s, desiste do combo.
@export var combo_approach_speed: float = 190.0
@export var combo_reach: float = 64.0
@export var combo_approach_max_time: float = 3.5
## O passo dos cortes para quando encosta no herói (px entre os centros):
## o porco não atravessa para o outro lado.
@export var combo_contact_distance: float = 34.0
## Por corte (1, 2, 3): preparação (s, a do 1º é o aviso), corte com dano
## (s), pausa depois (s), passo à frente (px/s, desacelera até 0), dano e
## área de dano (centro olhando para a direita, em relação aos pés, e
## tamanho). As áreas ficam abaixo de ~72 px: quem pula por cima escapa. O
## centro fica perto do corpo, para o herói ser empurrado para longe dele.
@export var combo_windup_times: PackedFloat32Array = PackedFloat32Array([0.45, 0.2, 0.26])
@export var combo_active_time: float = 0.14
@export var combo_follow_times: PackedFloat32Array = PackedFloat32Array([0.1, 0.1, 0.45])
@export var combo_step_speeds: PackedFloat32Array = PackedFloat32Array([110.0, 130.0, 320.0])
@export var combo_damages: PackedInt32Array = PackedInt32Array([2, 2, 3])
@export var combo_hitbox_offsets: PackedVector2Array = PackedVector2Array([Vector2(34, -36), Vector2(34, -40), Vector2(42, -34)])
@export var combo_hitbox_sizes: PackedVector2Array = PackedVector2Array([Vector2(68, 64), Vector2(68, 64), Vector2(84, 40)])
## Freada (px/s²) do passo de cada corte.
@export var combo_step_decel: float = 900.0
## Tempo (s) parado depois do último corte, antes da janela.
@export var combo_recover_time: float = 0.3

@export_group("Tornado de lâmina")
## Aviso (s): a katana começa a girar na frente dele, avermelhado.
@export var spin_windup_time: float = 0.6
## Avança (px/s) com a lâmina girando, até a parede, `spin_max_distance` px
## ou `spin_max_time` s. Furioso ainda multiplica por `spin_enraged_bonus`.
@export var spin_speed: float = 200.0
@export var spin_enraged_bonus: float = 1.2
@export var spin_max_distance: float = 360.0
@export var spin_max_time: float = 2.4
@export var spin_damage: int = 2
## Quem fica na frente leva dano de novo a cada tanto (s).
@export var spin_rehit_time: float = 0.45
## Voltas por segundo da lâmina girando (a toda e no aviso); a animação
## `spin` acelera junto.
@export var spin_blade_turns_per_second: float = 4.0
@export var spin_windup_turns_per_second: float = 1.5
## Centro da lâmina girando (olhando para a direita) e raio da área de dano.
## A área fica abaixo do degrau (76 px): no degrau ou pulando, escapa.
@export var spin_blade_offset: Vector2 = Vector2(40, -40)
@export var spin_hit_radius: float = 26.0
## Tempo (s) parando a lâmina depois do avanço.
@export var spin_recover_time: float = 0.45

@export_group("Katana bumerangue")
## Aviso (s): leva a mão à katana das costas, avermelhado.
@export var throw_windup_time: float = 0.55
@export var boomerang_scene: PackedScene = preload("res://entities/bosses/police_duo/pig_katana_boomerang.tscn")
## De onde a katana sai e para onde volta: a mão na pose de arremesso
## (olhando para a direita).
@export var throw_hand_point: Vector2 = Vector2(47, -57)
## Altura (px acima dos pés) em que ela voa: logo depois de sair da mão ela
## desce até esta linha (abaixo do degrau e do pulo do herói).
@export var boomerang_flight_height: float = 34.0
## Pose de arremesso mais longa que o aviso (fração), para o braço soltar
## a katana no meio do movimento.
@export var throw_pose_stretch: float = 1.4
## Onde brilha o cabo da katana das costas no aviso.
@export var back_katana_point: Vector2 = Vector2(-14, -84)
@export var boomerang_damage: int = 2
## Velocidade de ida e de volta (px/s), alcance (px) e folga da parede (px).
@export var boomerang_speed: float = 360.0
@export var boomerang_return_speed: float = 400.0
@export var boomerang_range: float = 360.0
@export var boomerang_wall_margin: float = 28.0
## Tempo (s) girando parada no ponto mais longe antes de voltar.
@export var boomerang_hang_time: float = 0.18
## Segurança: tempo máximo (s) esperando a katana voltar.
@export var throw_max_wait: float = 4.0
## Tempo (s) da pose de pegar a katana.
@export var catch_time: float = 0.35

@export_group("Golpe de cima")
## Aviso (s): agacha erguendo a katana, avermelhado.
@export var overhead_telegraph_time: float = 0.55
## Salto alto na direção do herói (subida em px/s, velocidade de lado máxima).
@export var overhead_jump_velocity: float = 620.0
@export var overhead_max_horizontal_speed: float = 240.0
## No alto do salto para um instante (s) e mergulha (px/s) cravando a katana.
@export var overhead_hang_time: float = 0.16
@export var overhead_dive_speed: float = 720.0
## Dano da espada cravando (o corpo descendo).
@export var overhead_damage: int = 3
## Segurança: tempo máximo (s) no ar.
@export var overhead_max_time: float = 2.0
## Tempo (s) com a espada cravada depois de pousar.
@export var overhead_recover_time: float = 0.6
## Onda que corre pelo chão (o golpe de cima solta duas; o corte do duelo,
## uma). Precisa ser onda de chefe (camada enemy_hitbox), como a do Tigre: a
## onda do herói (rhino_wave) acertaria o macaco e as trancas dos reféns.
@export var wave_scene: PackedScene = preload("res://entities/bosses/tiger/tiger_quake.tscn")
## Onde as ondas nascem (px de cada lado da origem) e quanto (s) duram.
@export var wave_offset_x: float = 40.0
@export var wave_lifetime: float = 1.0
@export var land_shake_strength: float = 3.0
@export var land_shake_time: float = 0.25

@export_group("Duelo e fúria")
## Mais rápido quando fica sozinho na luta.
@export var duel_speed_multiplier: float = 1.35
## Duas katanas (duelo ou fúria): o combo emenda direto no tornado.
@export var dual_combo_chains_spin: bool = true
## Com duas katanas a janela depois do ataque fica mais curta (fração de
## `guard_open_time`): ele volta a atacar mais cedo.
@export var dual_open_time_scale: float = 0.5
## O tornado emendado no combo avança menos (px).
@export var spin_chain_max_distance: float = 220.0
## Onde fica a mão da 2ª katana na outra mão (olhando para a direita) e o
## ângulo (rad) da lâmina; ela fica atrás do corpo.
@export var offhand_katana_point: Vector2 = Vector2(14, -52)
@export var offhand_katana_angle: float = -0.95

## Em guarda agora (golpes de frente batem nela).
var guarding: bool = false

## O estado quer a guarda (andando ou parado).
## O parceiro cobre os degraus. Abre uma pista para o iai em vez de
## encurralar Miguel na própria parede de onde sairia a investida.
var preparing_lane := false
var _armor: SamuraiArmor
var _trail_clock := 0.0
var _guard_stance: bool = false
## Tempo (s) que falta da guarda quebrada pelo apoio dos policiais.
var _guard_broken_timer: float = 0.0
## O parceiro caiu: duelo.
var _duel: bool = false
var _telegraph: bool = false
## Animação que emenda quando a atual acabar (`play_pose`).
var _queued_pose: StringName = &""
## Tempo (s) que falta da pose de dano.
var _hurt_timer: float = 0.0
## Lâmina girando: ângulo (rad) e voltas por segundo.
var _spin_angle: float = 0.0
var _spin_turns_per_second: float = 0.0
## A 2ª katana está voando (bumerangue).
var _katana_thrown: bool = false
## Tempo (s) no estado Guard (ver `is_ready_to_attack`).
var _guard_time: float = 0.0
var _katana_fallback: Texture2D

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var slash_hitbox: HitboxComponent = $SlashHitbox
@onready var cut_hitbox: HitboxComponent = $CutHitbox
@onready var spin_hitbox: HitboxComponent = $SpinHitbox
@onready var _hurtbox: GuardHurtbox = $Hurtbox
@onready var _visual: Node2D = $Visual
@onready var _base_sprite: Sprite2D = $Visual/Sprite
@onready var _body: AnimatedSprite2D = $Visual/Body
@onready var _offhand: Sprite2D = $Visual/OffhandKatana
@onready var _spin_blade: Sprite2D = $Visual/SpinBlade
@onready var _cut_shape: CollisionShape2D = $CutHitbox/CollisionShape2D
@onready var _spin_shape: CollisionShape2D = $SpinHitbox/CollisionShape2D
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	_setup_art()
	shake_target = _visual
	for child: Node in _state_machine.get_children():
		var state: BossSamuraiPigState = child as BossSamuraiPigState
		if state:
			state.boss = self
	setup_body_hitbox(contact_hitbox)
	slash_hitbox.damage = iai_damage
	slash_hitbox.active = false
	cut_hitbox.active = false
	spin_hitbox.active = false
	var rect := RectangleShape2D.new()
	rect.size = combo_hitbox_sizes[0]
	_cut_shape.shape = rect
	var circle := CircleShape2D.new()
	circle.radius = spin_hit_radius
	_spin_shape.shape = circle
	_hurtbox.guard_check = blocks_hit
	_hurtbox.hit_blocked.connect(_on_hit_blocked)
	set_facing(facing)
	_state_label.visible = show_state_label
	_state_machine.state_changed.connect(_on_state_changed)
	_state_machine.start()


func _physics_process(delta: float) -> void:
	if _guard_broken_timer > 0.0:
		_guard_broken_timer = maxf(_guard_broken_timer - delta, 0.0)
		if _guard_broken_timer == 0.0:
			_refresh_guard()
	_hurt_timer = maxf(_hurt_timer - delta, 0.0)
	_state_machine.physics_update(delta)
	move_and_slide()
	_update_spin_blade(delta)
	if slash_hitbox.active and _armor and _body.visible:
		_trail_clock -= delta
		if _trail_clock <= 0.0:
			_trail_clock = 0.045
			_armor.leave_echo(get_parent())
	else:
		_trail_clock = 0.0
	_place_attack_areas()
	_update_offhand()


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction
	_place_attack_areas()


## Mais rápido furioso e no duelo.
func get_speed_multiplier() -> float:
	return super() * (duel_speed_multiplier if _duel else 1.0)


## Começa um ataque (uma das ATTACK_*). Ignora se já caiu.
func start_attack(attack_name: StringName) -> void:
	if health.is_dead():
		return
	match attack_name:
		ATTACK_IAI:
			_state_machine.transition_to(BossSamuraiPigState.IAI)
		ATTACK_OVERHEAD:
			_state_machine.transition_to(BossSamuraiPigState.OVERHEAD)
		ATTACK_COMBO:
			_state_machine.transition_to(BossSamuraiPigState.COMBO)
		ATTACK_SPIN:
			_state_machine.transition_to(BossSamuraiPigState.SPIN)
		ATTACK_THROW:
			_state_machine.transition_to(BossSamuraiPigState.THROW)
		_:
			push_warning("BossSamuraiPig: ataque '%s' não existe." % attack_name)


func is_attacking() -> bool:
	return BossSamuraiPigState.ATTACK_STATES.has(_state_machine.current_state.name)


## Pronto para receber um ataque novo: em guarda há pelo menos
## `get_stalk_min_time()` s (entre um ataque e outro ele sempre se mexe). Se
## estiver no ar (pulinho, salto por cima), o ataque espera ele pousar.
func is_ready_to_attack() -> bool:
	return _state_machine.current_state.name == BossSamuraiPigState.GUARD \
		and _guard_time >= get_stalk_min_time()


## Tempo mínimo (s) em guarda antes do próximo ataque.
func get_stalk_min_time() -> float:
	return dual_stalk_min_time if is_dual_wielding() else stalk_min_time


## O estado Guard conta quanto tempo (s) está em guarda.
func set_guard_time(seconds: float) -> void:
	_guard_time = seconds


func is_dueling() -> bool:
	return _duel


## Duas katanas: no duelo ou furioso.
func is_dual_wielding() -> bool:
	return _duel or is_enraged()


## Tempo (s) da janela depois de um ataque (mais curta com duas katanas).
func get_open_time() -> float:
	return guard_open_time * (dual_open_time_scale if is_dual_wielding() else 1.0)


## O estado liga/desliga a postura de guarda.
func set_guard_stance(on: bool) -> void:
	_guard_stance = on
	_refresh_guard()


## Apoio dos policiais: abre a guarda por `duration` s.
func break_guard(duration: float) -> void:
	if health.is_dead():
		return
	_guard_broken_timer = maxf(duration, _guard_broken_timer)
	_refresh_guard()
	shake(2.0, 0.15)
	spawn_sparks(to_world_point(blade_point), Vector2(-facing, -1.0), SPARK_COLOR, 8)


## O golpe bate na guarda? Só de frente e abaixo da altura coberta. O lado
## vem de quem atacou (`get_attack_side`), não do centro da área do golpe:
## nos golpes do herói ela fica deslocada para a frente dele e, colado, o
## centro passaria para o outro lado do porco.
func blocks_hit(hitbox: HitboxComponent) -> bool:
	if not guarding:
		return false
	if hitbox.global_position.y < global_position.y - guard_cover_height:
		return false
	return get_attack_side(hitbox) == facing


## O golpe que vem de `point` (mundo) bateria na guarda? (sem saber quem
## atacou: decide só pelo ponto.)
func blocks_hit_from(point: Vector2) -> bool:
	if not guarding:
		return false
	var side: float = signf(point.x - global_position.x)
	return int(side) == facing and point.y >= global_position.y - guard_cover_height


## De que lado (1 = direita, -1 = esquerda) vem o golpe: pela posição do
## herói, se for golpe dele; pela direção de voo, se for um projétil; senão
## pelo ponto do golpe (bem no meio conta como de frente).
func get_attack_side(hitbox: HitboxComponent) -> int:
	var attacker: Player = _find_player(hitbox)
	if attacker:
		var side: float = signf(attacker.global_position.x - global_position.x)
		if side != 0.0:
			return int(side)
	var projectile: Projectile = hitbox.get_parent() as Projectile
	if projectile:
		var travel: float = projectile.aim_direction.x if projectile.aim_direction != Vector2.ZERO \
			else float(projectile.direction)
		if absf(travel) > 0.1:
			return -int(signf(travel))
	var point_side: float = signf(hitbox.global_position.x - global_position.x)
	return int(point_side) if point_side != 0.0 else facing


## Aviso visual de ataque: fica avermelhado.
func set_telegraph(on: bool) -> void:
	_telegraph = on
	_update_tint()


## Liga o corte rente ao chão (área de dano baixa, passa por baixo do degrau).
func set_slash_active(on: bool) -> void:
	slash_hitbox.damage = iai_damage
	slash_hitbox.active = on
	if on:
		Audio.play(&"slash", global_position, 0.0)
		slash_hitbox.reset_hits()


## Liga a área de um corte do combo (`index` 0, 1 ou 2) ou desliga (-1).
func set_cut_active(index: int) -> void:
	if index < 0:
		cut_hitbox.active = false
		return
	Audio.play(&"slash", global_position, 0.0)
	cut_hitbox.damage = combo_damages[index]
	(_cut_shape.shape as RectangleShape2D).size = combo_hitbox_sizes[index]
	cut_hitbox.set_meta(&"offset", combo_hitbox_offsets[index])
	_place_attack_areas()
	cut_hitbox.reset_hits()
	cut_hitbox.active = true


## Liga o tornado: a lâmina girando (`visible_now`) e a área de dano
## (`harmful`). A lâmina por código só aparece sem a arte do corpo (ou com
## `spin_blade_with_art`); a animação `spin` já gira a katana na mão.
func set_spin_blade(visible_now: bool, harmful: bool = false) -> void:
	_spin_blade.visible = visible_now and (not _has_body_art() or spin_blade_with_art)
	spin_hitbox.damage = spin_damage
	if harmful and not spin_hitbox.active:
		spin_hitbox.reset_hits()
	spin_hitbox.active = harmful
	if not visible_now:
		_spin_turns_per_second = 0.0
	_update_offhand()


## Velocidade do giro (voltas por segundo): lâmina por código e animação.
func set_spin_rate(turns_per_second: float) -> void:
	_spin_turns_per_second = turns_per_second
	var anim: StringName = _resolve_pose(POSE_SPIN)
	if anim != &"" and _body.animation == anim:
		# a animação dá uma volta por ciclo
		var frames: SpriteFrames = _body.sprite_frames
		var natural: float = frames.get_animation_speed(anim) / maxf(frames.get_frame_count(anim), 1.0)
		_body.speed_scale = maxf(turns_per_second, 0.1) / natural


## Esquece quem a lâmina girando já acertou (acerta de novo).
func rehit_spin() -> void:
	spin_hitbox.reset_hits()


## Arremessa a 2ª katana (bumerangue). Devolve o projétil.
func throw_katana() -> PigKatanaBoomerang:
	if boomerang_scene == null:
		return null
	var katana: PigKatanaBoomerang = boomerang_scene.instantiate() as PigKatanaBoomerang
	katana.thrower = self
	katana.direction = facing
	katana.damage = boomerang_damage
	katana.speed = boomerang_speed * get_speed_multiplier()
	katana.return_speed = boomerang_return_speed * get_speed_multiplier()
	katana.max_range = boomerang_range
	katana.wall_margin = boomerang_wall_margin
	katana.hang_time = boomerang_hang_time
	katana.catch_point = throw_hand_point
	katana.flight_y = global_position.y - boomerang_flight_height
	katana.armored = _armor != null
	katana.spin_texture = katana_spin_texture
	katana.katana_texture = get_katana_texture()
	# do peito até a mão: se a mão estiver dentro da parede, ela nasce
	# encostada na parede e já volta
	var hand: Vector2 = to_world_point(throw_hand_point)
	var chest: Vector2 = Vector2(global_position.x, hand.y)
	var query := PhysicsRayQueryParameters2D.create(chest, hand + Vector2(facing * KATANA_WALL_GAP, 0.0), 1)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		katana.global_position = hand
	else:
		katana.global_position = Vector2((hit.position as Vector2).x - facing * KATANA_WALL_GAP, hand.y)
		katana.start_hanging = true
	add_projectile(katana)
	_katana_thrown = true
	_update_offhand()
	return katana


## A 2ª katana voltou para a mão (ou sumiu).
func set_katana_back() -> void:
	_katana_thrown = false
	_update_offhand()


func is_katana_thrown() -> bool:
	return _katana_thrown


## Anda/corre até `goal_x` (mundo) a `speed` px/s, acelerando e freando
## (`walk_accel`), e põe a pose casada com a velocidade.
func move_to(goal_x: float, speed: float, delta: float) -> void:
	var dx: float = goal_x - global_position.x
	var desired: float = 0.0
	if absf(dx) > walk_arrive_distance:
		desired = signf(dx) * speed
	velocity.x = move_toward(velocity.x, desired, walk_accel * delta)
	update_ground_pose()


## Pose de chão pela velocidade: parado = guarda; devagar = andar; rápido =
## correr (pés presos ao chão; andando para trás toca ao contrário). No ar:
## subindo = pulo, descendo = queda.
func update_ground_pose() -> void:
	if _hurt_timer > 0.0:
		return
	if not is_on_floor():
		set_pose(POSE_JUMP if velocity.y < 0.0 else POSE_FALL)
		return
	var speed: float = absf(velocity.x)
	if speed < WALK_MIN_SPEED:
		set_pose(POSE_GUARD)
	elif speed > (walk_speed + run_speed) * 0.5 and signf(velocity.x) == facing:
		set_pose(POSE_RUN)
		_sync_stride(POSE_RUN, run_stride_per_frame, velocity.x)
	else:
		set_pose(POSE_WALK)
		_sync_stride(POSE_WALK, walk_stride_per_frame, velocity.x)


## Pulinho para longe do herói (`hero_side` = lado do herói: 1 = direita,
## -1 = esquerda), seja na frente ou atrás dele.
func hop_away(hero_side: int) -> void:
	velocity = Vector2(-hero_side * hop_back_velocity.x, -hop_back_velocity.y)
	kick_dust(hero_side, 5)
	play_pose(POSE_JUMP)


## Salta por cima do herói e cai do outro lado, a `stalk_distance` px dele.
func leap_over_target() -> void:
	if target == null:
		return
	var side: float = signf(target.global_position.x - global_position.x)
	if side == 0.0:
		side = facing
	var goal_x: float = target.global_position.x + side * stalk_distance
	var flight_time: float = 2.0 * leap_over_velocity / gravity
	velocity = Vector2(
		clampf((goal_x - global_position.x) / flight_time, -leap_over_max_speed, leap_over_max_speed),
		-leap_over_velocity)
	kick_dust(-int(side), 8)
	play_pose(POSE_JUMP)


## Parede para o lado `direction` (1 = direita, -1 = esquerda) a menos de
## `distance` px do corpo?
func is_wall_toward(direction: int, distance: float) -> bool:
	var from: Vector2 = global_position + Vector2(0.0, -WALL_PROBE_HEIGHT)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(direction * (distance + _half_width()), 0.0), 1)
	query.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Pose do sprite (uma das POSE_*). Não reinicia se já estiver tocando.
func set_pose(pose: StringName) -> void:
	var anim: StringName = _resolve_pose(pose)
	if anim == &"":
		return
	_queued_pose = &""
	_body.speed_scale = 1.0
	if _body.animation != anim or not _body.is_playing():
		_body.play(anim)


## Toca `pose` do começo e, quando acabar, emenda `then` (se houver).
## `duration` > 0 ajusta a velocidade para a animação durar esse tempo (s).
func play_pose(pose: StringName, then: StringName = &"", duration: float = 0.0) -> void:
	var anim: StringName = _resolve_pose(pose)
	if anim == &"":
		return
	_body.speed_scale = 1.0
	if duration > 0.0:
		var frames: SpriteFrames = _body.sprite_frames
		var natural: float = frames.get_frame_count(anim) / frames.get_animation_speed(anim)
		_body.speed_scale = natural / duration
	_body.play(anim)
	_body.frame = 0
	_queued_pose = _resolve_pose(then) if then != &"" else &""


## Animação tocando agora (vazio sem a arte).
func get_pose() -> StringName:
	return _body.animation if _has_body_art() else &""


## Brilho de aviso na lâmina.
func blade_glint() -> void:
	spawn_glint(blade_point, GLINT_COLOR)


## Brilho de aviso no cabo da katana das costas (bumerangue).
func back_katana_glint() -> void:
	spawn_glint(back_katana_point, GLINT_COLOR)


## Poeirinha nos pés (virada, arrancada, passo do corte).
func kick_dust(direction: int, amount: int = 6) -> void:
	spawn_sparks(global_position + Vector2(0.0, -2.0), Vector2(direction, -0.5), DUST_COLOR, amount)


## Solta uma onda pelo chão para o lado `direction`.
func spawn_wave(direction: int) -> Projectile:
	if wave_scene == null:
		return null
	var wave: Projectile = wave_scene.instantiate() as Projectile
	wave.direction = direction
	wave.lifetime = wave_lifetime
	wave.global_position = global_position + Vector2(direction * wave_offset_x, 0.0)
	add_projectile(wave)
	return wave


## Cravou a espada no chão: tremor, faíscas e poeira.
func land_impact() -> void:
	request_screen_shake(land_shake_strength, land_shake_time)
	shake(2.0, 0.15)
	for side: int in [-1, 1]:
		spawn_sparks(global_position + Vector2(side * wave_offset_x * 0.5, -2.0), Vector2(side, -0.6), DUST_COLOR, 8)
	spawn_sparks(to_world_point(Vector2(blade_point.x, -4.0)), Vector2(0.0, -1.0), SPARK_COLOR, 10)


## Parou o corte na parede: faíscas da lâmina.
func slash_stop_impact() -> void:
	shake(1.5, 0.12)
	spawn_sparks(to_world_point(blade_point), Vector2(-facing, -0.5), SPARK_COLOR, 10)


func get_hurtbox() -> GuardHurtbox:
	return _hurtbox


## A katana sozinha (arte ou a provisória desenhada por código).
func get_katana_texture() -> Texture2D:
	if katana_texture:
		return katana_texture
	if _katana_fallback == null:
		_katana_fallback = make_placeholder_katana()
	return _katana_fallback


## Está na pose curtinha de dano (apanhou andando ou na janela).
func is_hurt_pose_playing() -> bool:
	return _hurt_timer > 0.0


## A 2ª katana está na outra mão agora (duelo/fúria, sem estar voando).
func is_offhand_katana_visible() -> bool:
	return _offhand.visible


## O parceiro caiu: duelo (sem guarda, duas katanas, mais rápido, corte com
## onda). A arena pode avisar um porco que já caiu: aí não faz nada.
func on_partner_defeated() -> void:
	if health.is_dead():
		return
	_duel = true
	_refresh_guard()
	spawn_glint(DUEL_GLINT_POINT, TELEGRAPH_COLOR)
	shake(2.0, 0.3)


## Katana provisória (olhando para a direita, cabo à esquerda, centro no
## meio), para quando a arte da katana ainda não existe.
static func make_placeholder_katana() -> ImageTexture:
	var size: Vector2i = PLACEHOLDER_KATANA_SIZE
	var image: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(PLACEHOLDER_OUTLINE_COLOR)
	for x: int in range(1, size.x - 1):
		for y: int in range(1, size.y - 1):
			var color: Color = PLACEHOLDER_HANDLE_COLOR if x < PLACEHOLDER_HANDLE_LENGTH else PLACEHOLDER_BLADE_COLOR
			if x >= PLACEHOLDER_HANDLE_LENGTH and y == 1:
				color = PLACEHOLDER_EDGE_COLOR
			image.set_pixel(x, y, color)
	# ponta afinada
	image.set_pixel(size.x - 1, 0, Color.TRANSPARENT)
	image.set_pixel(size.x - 1, size.y - 1, Color.TRANSPARENT)
	return ImageTexture.create_from_image(image)


func _setup_art() -> void:
	var has_art: bool = body_frames != null and not body_frames.get_animation_names().is_empty()
	_body.sprite_frames = body_frames if has_art else null
	_body.visible = has_art
	if has_art:
		# Conserva os quadros e sinais de tempo. O reflexo de dano e a
		# orientação do Body chegam à armadura, sem a silhueta antiga.
		_body.self_modulate.a = 0
		_offhand.self_modulate.a = 0
		_armor = SamuraiArmor.new()
		_armor.name = "SamuraiArmor"
		_armor.clock = _body
		_armor.boss = self
		_armor.position = -_body.position
		_body.add_child(_armor)
	_base_sprite.visible = not has_art
	flash_target = _body if has_art else _base_sprite
	if has_art:
		_body.animation_finished.connect(_on_animation_finished)
		set_pose(POSE_IDLE)
	_offhand.texture = get_katana_texture()
	_offhand.offset = get_katana_texture().get_size() * 0.5 - (katana_hand_pixel if katana_texture else PLACEHOLDER_HAND_PIXEL)
	_offhand.position = offhand_katana_point
	_offhand.rotation = offhand_katana_angle
	_offhand.visible = false
	if katana_spin_texture:
		_spin_blade.texture = katana_spin_texture
		_spin_blade.hframes = maxi(katana_spin_texture.get_width() / maxi(katana_spin_texture.get_height(), 1), 1)
	else:
		_spin_blade.texture = get_katana_texture()
		_spin_blade.hframes = 1
		_spin_blade.offset = _offhand.offset
	_spin_blade.position = spin_blade_offset
	_spin_blade.visible = false


func _has_body_art() -> bool:
	return _body.sprite_frames != null


## Nome da animação que existe para `pose` (segue POSE_FALLBACKS); vazio se
## não houver arte.
func _resolve_pose(pose: StringName) -> StringName:
	if not _has_body_art():
		return &""
	var current: StringName = pose
	for i: int in POSE_FALLBACKS.size() + 1:
		if _body.sprite_frames.has_animation(current):
			return current
		if not POSE_FALLBACKS.has(current):
			break
		current = POSE_FALLBACKS[current]
	return POSE_IDLE if _body.sprite_frames.has_animation(POSE_IDLE) else &""


## speed_scale = velocidade / (passada por quadro × fps); andando para trás
## a animação toca ao contrário.
func _sync_stride(pose: StringName, stride: float, speed_x: float) -> void:
	var anim: StringName = _resolve_pose(pose)
	if anim == &"" or _body.animation != anim or stride <= 0.0:
		return
	var fps: float = _body.sprite_frames.get_animation_speed(anim)
	var forward: bool = signf(speed_x) == facing
	_body.speed_scale = absf(speed_x) / (stride * fps) * (1.0 if forward else -1.0)


## Gira a lâmina do tornado: com a faixa de quadros, troca o quadro pelo
## ângulo; sem ela, gira a katana em passos de 22,5°.
func _update_spin_blade(delta: float) -> void:
	if not _spin_blade.visible:
		return
	_spin_angle = fposmod(_spin_angle + TAU * _spin_turns_per_second * delta, TAU)
	if _spin_blade.hframes > 1:
		_spin_blade.frame = int(_spin_angle / TAU * _spin_blade.hframes) % _spin_blade.hframes
		_spin_blade.rotation = 0.0
	else:
		_spin_blade.rotation = snappedf(_spin_angle, PigKatanaBoomerang.ROTATION_STEP)


## As áreas de dano ficam na frente dele (espelham pelo lado).
func _place_attack_areas() -> void:
	if cut_hitbox == null or spin_hitbox == null:
		return
	var cut_offset: Vector2 = cut_hitbox.get_meta(&"offset", combo_hitbox_offsets[0])
	cut_hitbox.position = Vector2(cut_offset.x * facing, cut_offset.y)
	spin_hitbox.position = Vector2(spin_blade_offset.x * facing, spin_blade_offset.y)


## A 2ª katana na outra mão: duelo/fúria, sem estar voando e sem o tornado.
func _update_offhand() -> void:
	if _offhand == null:
		return
	_offhand.visible = is_dual_wielding() and not _katana_thrown and not spin_hitbox.active \
		and not health.is_dead()


func _refresh_guard() -> void:
	guarding = _guard_stance and not _duel and _guard_broken_timer <= 0.0 and not health.is_dead()
	_update_tint()
	_update_offhand()


func _update_tint() -> void:
	if _telegraph:
		_visual.modulate = TELEGRAPH_COLOR
	elif guarding:
		_visual.modulate = GUARD_COLOR
	else:
		_visual.modulate = Color.WHITE


func _half_width() -> float:
	var shape: RectangleShape2D = ($CollisionShape2D as CollisionShape2D).shape as RectangleShape2D
	return shape.size.x * 0.5


func _find_player(node: Node) -> Player:
	var current: Node = node
	while current:
		if current is Player:
			return current as Player
		current = current.get_parent()
	return null


func _on_animation_finished() -> void:
	if _queued_pose != &"":
		var next: StringName = _queued_pose
		_queued_pose = &""
		_body.speed_scale = 1.0
		_body.play(next)


## Apanhando andando em guarda ou na janela: pose de dano curtinha.
func _on_damaged(amount: int, from_position: Vector2) -> void:
	super(amount, from_position)
	if health.is_dead() or is_attacking():
		return
	_hurt_timer = hurt_pose_time
	play_pose(POSE_HURT)
	_update_offhand()


func _on_hit_blocked(hitbox: HitboxComponent) -> void:
	spawn_sparks(hitbox.global_position, Vector2(facing, -0.6), SPARK_COLOR, 6)
	shake(1.0, 0.06)


func _on_died() -> void:
	_state_machine.transition_to(BossSamuraiPigState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
	_update_offhand()
