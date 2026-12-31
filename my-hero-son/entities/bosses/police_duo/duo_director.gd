class_name DuoDirector
extends Node

## Diretor da dupla da Central da Polícia (nó filho da arena). Decide quem
## ataca, para os dois não atacarem juntos:
## - Só um ataca por vez, alternando (porco, macaco, porco...). Cada um
##   escolhe o ataque na sua vez. Entre um ataque e outro há uma
##   pausa (`gap_time`), e quem vai atacar precisa estar pronto (porco em
##   guarda, macaco parado na viga).
## - A cada `combo_every` ataques, a vez seguinte (seja de quem for) é o
##   ataque em dupla: o macaco faz a chuva de kunais nos degraus e,
##   `combo_delay` depois de as kunais caírem, o porco faz o corte relâmpago
##   no chão. Depois a alternância recomeça pelo porco. A troca de viga do
##   macaco não conta como ataque.
## - Com um só vivo (o outro zerou a vida), o que sobrou ataca sozinho, com
##   a pausa menor (`gap_time` × `SOLO_GAP_SCALE`).
## Com o diretor, os chefes não escolhem ataques sozinhos (`auto_attack`
## desligado). Sem diretor (outras salas, testes), eles continuam escolhendo.

## A vez de um chefe começou (`action` = ataque ou troca de viga).
signal turn_started(attacker: Boss, action: StringName)

## Fases do ataque em dupla.
enum ComboPhase { NONE, RAIN, DELAY, IAI }

## Pausa entre ataques com um só vivo (fração de `gap_time`).
const SOLO_GAP_SCALE: float = 0.6

@export var pig: BossSamuraiPig
@export var monkey: BossNinjaMonkey
## Pausa (s) entre o fim de um ataque e o começo do próximo.
@export var gap_time: float = 0.56
## Ataques normais entre um ataque em dupla e o próximo.
@export var combo_every: int = 4
## Tempo (s) entre as kunais da chuva caírem e o porco começar o corte.
@export var combo_delay: float = 0.6
## Desligado, o diretor não manda em ninguém (testes que comandam um por um).
@export var active: bool = true

## Quem está atacando agora pela vez do diretor (fora do combo).
var _attacker: Boss
var _shift_after_fan := false
var _gap_timer: float = 0.0
var _pig_next: bool = true
var _next_crossfire := true
var _flank_timer := 0.0
var _attacks_since_combo: int = 0
var _combo: ComboPhase = ComboPhase.NONE
var _combo_timer: float = 0.0
## Próxima vez forçada (só testes): dono e ação.
var _forced_owner: Boss
var _forced_action: StringName = &""


func _ready() -> void:
	if is_instance_valid(pig):
		pig.auto_attack = false
	if is_instance_valid(monkey):
		monkey.auto_attack = false
		monkey.rain_dropped.connect(_on_rain_dropped)
	_gap_timer = gap_time


func _physics_process(delta: float) -> void:
	if not active:
		return
	if _combo != ComboPhase.NONE:
		_update_combo(delta)
		return
	if _attacker != null:
		if is_instance_valid(_attacker) and not _attacker.health.is_dead() and _is_busy(_attacker):
			if _attacker == pig and _is_alive(monkey) and _forced_owner == null:
				# Reposicionamento inofensivo enquanto o samurai prende a atenção.
				_flank_timer -= delta
				if _flank_timer <= 0.0 and monkey.is_ready_to_attack():
					monkey.swing_to(monkey.flank_perch())
					_flank_timer = 1.25
			return
		_attacker = null
		_gap_timer = get_gap()
		if _shift_after_fan:
			_shift_after_fan = false
			if _is_alive(monkey) and monkey.is_ready_to_attack() and monkey.perches.size() > 1:
				# Fecha a distância depois do leque, sem gastar a próxima vez
				# do ninja nem cruzar Miguel no meio de um corte do parceiro.
				var next := monkey.get_nearest_perch(monkey.get_target_point())
				if next == monkey.perch_index:
					next = 1 if next != 1 and monkey.perches.size() == 3 else monkey.get_other_perch()
				monkey.swing_to(next)
				_gap_timer = maxf(_gap_timer, monkey.get_swing_duration() + 0.08)
	_gap_timer -= delta
	if _gap_timer > 0.0:
		return
	_start_next_turn()


## Pausa atual entre ataques (menor com um só vivo).
func get_gap() -> float:
	var both: bool = _is_alive(pig) and _is_alive(monkey)
	return gap_time if both else gap_time * SOLO_GAP_SCALE


## O ataque em dupla está acontecendo (chuva + corte do porco).
func is_combo_running() -> bool:
	return _combo != ComboPhase.NONE


## Só para testes: a próxima vez é de `attack_owner`, com a ação `action`
## (`BossNinjaMonkey.ATTACK_RAIN` com os dois vivos = ataque em dupla).
func force_next(attack_owner: Boss, action: StringName) -> void:
	_forced_owner = attack_owner
	_forced_action = action
	_gap_timer = 0.0


func _start_next_turn() -> void:
	var pig_alive: bool = _is_alive(pig)
	var monkey_alive: bool = _is_alive(monkey)
	if not pig_alive and not monkey_alive:
		return
	if _forced_owner != null:
		_start_forced(pig_alive, monkey_alive)
		return
	# a cada `combo_every` ataques, a vez seguinte é o combo (seja de quem for)
	if pig_alive and monkey_alive and _attacks_since_combo >= combo_every:
		_start_combo()
		return
	var actor: Boss
	if pig_alive and monkey_alive:
		actor = pig if _pig_next else monkey
	else:
		actor = pig if pig_alive else monkey
	# só sorteia quando o chefe está pronto: sortear a cada quadro de espera
	# estragaria o limite de repetições (`pick_attack` conta cada sorteio)
	if not _is_ready(actor):
		return
	if actor == pig:
		_start_pig(pig.pick_attack(_pig_options(), 1))
	else:
		# Alterna pressão à distância e uma janela de contra-ataque no chão.
		# Se Miguel fugiu para o outro extremo, feche distância antes do bote.
		if not _next_crossfire and absf(monkey.get_target_point().x - monkey.global_position.x) > 345.0:
			var next := monkey.flank_perch()
			if absf(monkey.get_target_point().x - monkey.get_perch_point(next).x) < 345.0:
				monkey.swing_to(next)
				return
		_start_monkey(BossNinjaMonkey.ATTACK_CROSSFIRE if _next_crossfire else BossNinjaMonkey.ATTACK_DIVE)
		_next_crossfire = not _next_crossfire


## Escolhe pelo alcance antes de sortear. Ainda há duas ou mais saídas
## para cada situação, inclusive com o último chefe em duelo.
func _pig_options() -> Array[StringName]:
	var distance := pig.distance_to_target()
	# Evita duas pancadas aéreas idênticas e a katana passando
	# sempre por baixo quando o herói permanece no mezanino.
	if pig.target and pig.target.global_position.y < pig.global_position.y - 56:
		return [BossSamuraiPig.ATTACK_OVERHEAD, BossSamuraiPig.ATTACK_OVERHEAD, BossSamuraiPig.ATTACK_SPIN, BossSamuraiPig.ATTACK_COMBO]
	if distance > 210:
		return [BossSamuraiPig.ATTACK_IAI, BossSamuraiPig.ATTACK_THROW, BossSamuraiPig.ATTACK_COMBO]
	if distance < 100:
		return [BossSamuraiPig.ATTACK_COMBO, BossSamuraiPig.ATTACK_SPIN, BossSamuraiPig.ATTACK_OVERHEAD]
	return BossSamuraiPig.ATTACK_CHOICES


func _start_forced(pig_alive: bool, monkey_alive: bool) -> void:
	# confere antes de pôr numa variável tipada (o chefe pode ter sido liberado)
	if not _is_alive(_forced_owner):
		_forced_owner = null
		return
	var forced_owner: Boss = _forced_owner
	var action: StringName = _forced_action
	if not _is_ready(forced_owner):
		return
	_forced_owner = null
	if forced_owner == monkey and action == BossNinjaMonkey.ATTACK_RAIN and pig_alive and monkey_alive:
		_start_combo()
	elif forced_owner == pig:
		_start_pig(action)
	else:
		_start_monkey(action)


## Vez do porco (espera ele voltar à guarda).
func _start_pig(attack: StringName) -> void:
	if not pig.is_ready_to_attack():
		return
	_flank_timer = 0.12
	pig.start_attack(attack)
	_begin_turn(pig, attack)
	_pig_next = false


## Vez do macaco (espera ele parar numa viga). A troca de viga não conta
## como ataque para o combo.
func _start_monkey(action: StringName) -> void:
	if not monkey.is_ready_to_attack():
		return
	_shift_after_fan = action == BossNinjaMonkey.ATTACK_KUNAI
	monkey.start_action(action)
	_begin_turn(monkey, action)
	_pig_next = true
	if action == BossNinjaMonkey.ACTION_SWING:
		_attacks_since_combo -= 1


func _begin_turn(attacker: Boss, action: StringName) -> void:
	_attacker = attacker
	_attacks_since_combo += 1
	turn_started.emit(attacker, action)


## Começa o ataque em dupla pela chuva do macaco.
func _start_combo() -> void:
	if not monkey.is_ready_to_attack():
		return
	pig.preparing_lane = true
	monkey.start_attack(BossNinjaMonkey.ATTACK_RAIN)
	_attacks_since_combo = 0
	_combo = ComboPhase.RAIN
	turn_started.emit(monkey, BossNinjaMonkey.ATTACK_RAIN)


func _update_combo(delta: float) -> void:
	match _combo:
		ComboPhase.RAIN:
			# o macaco caiu antes de as kunais caírem: o combo acaba
			if not _is_alive(monkey) or not monkey.is_attacking():
				_end_combo()
		ComboPhase.DELAY:
			_combo_timer -= delta
			# um dos dois caiu na espera: o combo acaba (sem o corte do combo)
			if not _is_alive(pig) or not _is_alive(monkey):
				_end_combo()
			elif _combo_timer <= 0.0 and pig.is_ready_to_attack():
				pig.preparing_lane = false
				pig.start_attack(BossSamuraiPig.ATTACK_IAI)
				turn_started.emit(pig, BossSamuraiPig.ATTACK_IAI)
				_combo = ComboPhase.IAI
		ComboPhase.IAI:
			if not _is_alive(pig) or not pig.is_attacking():
				_end_combo()


func _end_combo() -> void:
	if is_instance_valid(pig):
		pig.preparing_lane = false
	_combo = ComboPhase.NONE
	_attacker = null
	_gap_timer = get_gap()
	# depois do combo a alternância recomeça pelo porco
	_pig_next = true


func _on_rain_dropped() -> void:
	if _combo == ComboPhase.RAIN:
		_combo = ComboPhase.DELAY
		_combo_timer = combo_delay


## O contato no balanço também ocupa o turno.
func _is_busy(attacker: Boss) -> bool:
	if attacker == pig:
		return pig.is_attacking()
	return monkey.is_attacking() or monkey.flying


func _is_ready(each: Boss) -> bool:
	if each == pig:
		return pig.is_ready_to_attack()
	return monkey.is_ready_to_attack()


## Sem tipo no parâmetro: o chefe pode já ter sido liberado (queue_free).
func _is_alive(each: Variant) -> bool:
	return is_instance_valid(each) and not (each as Boss).health.is_dead()
