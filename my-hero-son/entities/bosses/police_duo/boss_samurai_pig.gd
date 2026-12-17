class_name BossSamuraiPig
extends Boss

## Porco samurai, o chefe do chão da dupla da Central da Polícia (ver
## reference/bosses/samurai_pig/). Lento e forte, de katana. Este script é o
## "corpo": física, visual, guarda e atalhos. As decisões ficam nos estados
## (pasta states/), como no Rinoceronte.
##
## Ataques:
## - Corte relâmpago (`iai`): fica em guarda com a lâmina brilhando
##   (`iai_warn_time`) e atravessa a arena rente ao chão até a parede. Pule ou
##   suba num degrau: o corte passa por baixo.
## - Golpe de cima (`overhead`): agacha, salta na direção do herói, crava a
##   espada no chão e solta duas ondas, uma para cada lado (pule por cima).
## - Guarda: parado de frente, bloqueia os golpes que vêm da frente. Acerte
##   pelas costas, de cima, ou logo depois de um ataque (`guard_open_time`).
##   O apoio dos policiais abre a guarda por um tempo (`break_guard`).
## Duelo (o parceiro caiu): larga a guarda de vez, fica mais rápido e o corte
## relâmpago solta uma onda no fim.
##
## Sem diretor ele escolhe os ataques sozinho (`auto_attack`); na arena da
## dupla o `DuoDirector` desliga isso e manda nos ataques com `start_attack`.
## Arte provisória: só a pose base parada; os ataques aparecem pelo tom
## avermelhado, pelo brilho e pelo movimento.

## Nomes dos ataques (o diretor da dupla usa).
const ATTACK_IAI: StringName = &"iai"
const ATTACK_OVERHEAD: StringName = &"overhead"
## Sorteio dos ataques (o corte relâmpago sai mais) e repetições seguidas
## permitidas (`Boss.pick_attack`). O estado Guard e o diretor da dupla usam.
const ATTACK_CHOICES: Array[StringName] = [ATTACK_IAI, ATTACK_IAI, ATTACK_OVERHEAD]
const MAX_REPEATS: int = 2
## Aviso de ataque (avermelhado) e tom de aço da guarda.
const TELEGRAPH_COLOR: Color = Color(1.0, 0.45, 0.35)
const GUARD_COLOR: Color = Color(0.82, 0.88, 1.0)
## Brilho da lâmina e faíscas da katana batendo.
const GLINT_COLOR: Color = Color(1.0, 0.95, 0.75)
const SPARK_COLOR: Color = Color(1.0, 0.9, 0.6)
const DUST_COLOR: Color = Color(0.55, 0.57, 0.65)

@export_group("Comportamento")
## Escolhe os ataques sozinho (desligar quando outro, como o diretor da
## dupla ou um teste, manda nos ataques).
@export var auto_attack: bool = true
## Tempo (s) em guarda antes de atacar (normal e furioso).
@export var idle_time: float = 1.1
@export var enraged_idle_time: float = 0.7
## Tempo (s) da apresentação.
@export var intro_time: float = 1.0
## Reação (s) antes de virar quando o herói passa para o outro lado (lento:
## dá tempo de bater pelas costas).
@export var turn_delay: float = 0.35

@export_group("Guarda")
## Janela (s) de guarda aberta depois de cada ataque.
@export var guard_open_time: float = 1.0
## A guarda cobre do chão até esta altura (px); golpes acima dela (cabeça e
## ombros: tiro pulando, golpe no ar) entram. O corpo tem 104 px: do chão o
## tiro do herói (boca a ~35 px dos pés) bate na guarda; pulando, entra.
@export var guard_cover_height: float = 68.0

@export_group("Corte relâmpago")
## Aviso (s): em guarda, com a lâmina brilhando.
@export var iai_warn_time: float = 0.7
@export var iai_speed: float = 520.0
@export var iai_damage: int = 3
## Segurança: tempo máximo (s) correndo.
@export var iai_max_time: float = 1.6
## Tempo (s) parado depois de atravessar, antes da janela.
@export var iai_recover_time: float = 0.4
## Onde brilha a lâmina no aviso (olhando para a direita).
@export var blade_point: Vector2 = Vector2(44, -40)

@export_group("Golpe de cima")
## Aviso (s): agacha avermelhado.
@export var overhead_telegraph_time: float = 0.55
@export var overhead_jump_velocity: float = 520.0
@export var overhead_max_horizontal_speed: float = 220.0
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

@export_group("Duelo")
## Mais rápido quando fica sozinho na luta.
@export var duel_speed_multiplier: float = 1.35

## Em guarda agora (golpes de frente batem nela).
var guarding: bool = false

## O estado quer a guarda (parado ou no aviso do corte).
var _guard_stance: bool = false
## Tempo (s) que falta da guarda quebrada pelo apoio dos policiais.
var _guard_broken_timer: float = 0.0
## O parceiro caiu: duelo.
var _duel: bool = false
var _telegraph: bool = false

@onready var contact_hitbox: HitboxComponent = $ContactHitbox
@onready var slash_hitbox: HitboxComponent = $SlashHitbox
@onready var _hurtbox: GuardHurtbox = $Hurtbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _state_machine: StateMachine = $StateMachine
@onready var _state_label: Label = $StateLabel


func _ready() -> void:
	super()
	flash_target = _sprite
	shake_target = _visual
	for child: Node in _state_machine.get_children():
		var state: BossSamuraiPigState = child as BossSamuraiPigState
		if state:
			state.boss = self
	setup_body_hitbox(contact_hitbox)
	slash_hitbox.damage = iai_damage
	slash_hitbox.active = false
	_hurtbox.guard_check = blocks_hit_from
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
	_state_machine.physics_update(delta)
	move_and_slide()


func set_facing(direction: int) -> void:
	if direction == 0:
		return
	super(direction)
	_visual.scale.x = direction


## Mais rápido furioso e no duelo.
func get_speed_multiplier() -> float:
	return super() * (duel_speed_multiplier if _duel else 1.0)


## Começa um ataque (`ATTACK_IAI` ou `ATTACK_OVERHEAD`). Ignora se já caiu.
func start_attack(attack_name: StringName) -> void:
	if health.is_dead():
		return
	match attack_name:
		ATTACK_IAI:
			_state_machine.transition_to(BossSamuraiPigState.IAI)
		ATTACK_OVERHEAD:
			_state_machine.transition_to(BossSamuraiPigState.OVERHEAD)
		_:
			push_warning("BossSamuraiPig: ataque '%s' não existe." % attack_name)


func is_attacking() -> bool:
	var current: StringName = _state_machine.current_state.name
	return current == BossSamuraiPigState.IAI or current == BossSamuraiPigState.OVERHEAD


## Pronto para receber um ataque novo (em guarda, sem estar atacando).
func is_ready_to_attack() -> bool:
	return _state_machine.current_state.name == BossSamuraiPigState.GUARD


func is_dueling() -> bool:
	return _duel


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


## O golpe que vem de `point` (mundo) bate na guarda? Só de frente e abaixo
## da altura coberta.
func blocks_hit_from(point: Vector2) -> bool:
	if not guarding:
		return false
	var side: float = signf(point.x - global_position.x)
	return int(side) == facing and point.y >= global_position.y - guard_cover_height


## Aviso visual de ataque: fica avermelhado.
func set_telegraph(on: bool) -> void:
	_telegraph = on
	_update_tint()


## Liga o corte rente ao chão (área de dano baixa, passa por baixo do degrau).
func set_slash_active(on: bool) -> void:
	slash_hitbox.damage = iai_damage
	slash_hitbox.active = on
	if on:
		slash_hitbox.reset_hits()


## Brilho de aviso na lâmina.
func blade_glint() -> void:
	spawn_glint(blade_point, GLINT_COLOR)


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


## O parceiro caiu: duelo (sem guarda, mais rápido, corte com onda).
## A arena pode avisar um porco que já caiu: aí não faz nada.
func on_partner_defeated() -> void:
	if health.is_dead():
		return
	_duel = true
	_refresh_guard()
	spawn_glint(Vector2(16, -100), TELEGRAPH_COLOR)
	shake(2.0, 0.3)


func _refresh_guard() -> void:
	guarding = _guard_stance and not _duel and _guard_broken_timer <= 0.0 and not health.is_dead()
	_update_tint()


func _update_tint() -> void:
	if _telegraph:
		_visual.modulate = TELEGRAPH_COLOR
	elif guarding:
		_visual.modulate = GUARD_COLOR
	else:
		_visual.modulate = Color.WHITE


func _on_hit_blocked(hitbox: HitboxComponent) -> void:
	spawn_sparks(hitbox.global_position, Vector2(facing, -0.6), SPARK_COLOR, 6)
	shake(1.0, 0.06)


func _on_died() -> void:
	_state_machine.transition_to(BossSamuraiPigState.DEAD)


func _on_state_changed(state_name: StringName) -> void:
	_state_label.text = String(state_name)
