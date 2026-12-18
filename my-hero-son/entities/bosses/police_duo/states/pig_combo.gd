extends BossSamuraiPigState

## Combo de 3 cortes:
## 1. Corre até o herói, até `combo_reach` px dele (só corta perto; se não
##    chegar em `combo_approach_max_time` s, desiste e vai para a janela).
## 2. Corte 1 (descendo): aviso avermelhado com brilho na lâmina, passinho à
##    frente e área de dano na frente dele.
## 3. Corte 2 (subindo) e corte 3 (estocada com passo longo), emendados, com
##    preparação curta. Vira para o herói antes de cada corte. O passo de
##    cada corte para ao encostar no herói (não atravessa).
## As áreas de dano ficam baixas: quem pula por cima ou recua escapa.
## Com duas katanas (duelo/fúria), emenda direto no tornado; senão fica
## parado um instante e vai para a janela (Idle).

enum Phase { APPROACH, WINDUP, STRIKE, FOLLOW, RECOVER }

## Quadros andando antes de contar a parede: no 1º quadro o is_on_wall()
## ainda é do movimento anterior (ex.: recuando de costas para a parede).
const WALL_CHECK_FRAMES: int = 2

var _phase: Phase = Phase.APPROACH
var _timer: float = 0.0
var _cut: int = 0
var _approach_frames: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_phase = Phase.APPROACH
	_timer = boss.combo_approach_max_time
	_cut = 0
	_approach_frames = 0
	boss.set_guard_stance(false)


func physics_update(delta: float) -> void:
	if _phase == Phase.APPROACH and wait_landing(delta):
		return
	boss.apply_gravity(delta)
	_timer -= delta
	var multiplier: float = boss.get_speed_multiplier()
	match _phase:
		Phase.APPROACH:
			_approach(delta, multiplier)
		Phase.WINDUP:
			_step(delta)
			if _timer <= 0.0:
				_strike(multiplier)
		Phase.STRIKE:
			_step(delta)
			if _timer <= 0.0:
				boss.set_cut_active(-1)
				_phase = Phase.FOLLOW
				_timer = boss.combo_follow_times[_cut] / multiplier
		Phase.FOLLOW:
			_step(delta)
			if _timer <= 0.0:
				_next_cut()
		Phase.RECOVER:
			boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.combo_step_decel * delta)
			if _timer <= 0.0:
				change_state(IDLE)


func exit() -> void:
	boss.set_cut_active(-1)
	boss.set_telegraph(false)


func _approach(delta: float, multiplier: float) -> void:
	if boss.target == null:
		_windup(0)
		return
	boss.face_target()
	var distance: float = boss.distance_to_target()
	# o move_to para a até `walk_arrive_distance` px do alvo: essa folga
	# também vale como "chegou" (senão ele parava a 65–72 px e não cortava)
	if distance <= boss.combo_reach + boss.walk_arrive_distance:
		_windup(0)
		return
	if _timer <= 0.0 or _blocked_by_wall():
		# não chegou (herói longe demais ou parede no caminho): desiste
		change_state(IDLE)
		return
	_approach_frames += 1
	var goal: float = boss.target.global_position.x - boss.facing * boss.combo_reach
	boss.move_to(goal, boss.combo_approach_speed * multiplier, delta)


## Parede no caminho: só depois de alguns quadros andando e só se for a
## parede para onde ele anda (a de trás não conta).
func _blocked_by_wall() -> bool:
	if _approach_frames < WALL_CHECK_FRAMES or not boss.is_on_wall():
		return false
	return signf(boss.get_wall_normal().x) == -boss.facing


## Preparação do corte `index`: o 1º é o aviso (avermelhado + brilho).
func _windup(index: int) -> void:
	_cut = index
	_phase = Phase.WINDUP
	var multiplier: float = boss.get_speed_multiplier()
	_timer = boss.combo_windup_times[index] / multiplier
	boss.face_target()
	if index == 0:
		boss.set_telegraph(true)
		boss.blade_glint()
	var strike_time: float = boss.combo_active_time / multiplier
	boss.play_pose(BossSamuraiPig.POSE_CUTS[index], &"", _timer + strike_time + boss.combo_follow_times[index] / multiplier)


## Passo à frente desacelerando; para ao encostar no herói.
func _step(delta: float) -> void:
	boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.combo_step_decel * delta)
	if boss.target == null or boss.velocity.x == 0.0:
		return
	var ahead: float = (boss.target.global_position.x - boss.global_position.x) * signf(boss.velocity.x)
	if ahead >= 0.0 and ahead <= boss.combo_contact_distance:
		boss.velocity.x = 0.0


func _strike(multiplier: float) -> void:
	_phase = Phase.STRIKE
	_timer = boss.combo_active_time / multiplier
	boss.set_telegraph(false)
	boss.velocity.x = boss.facing * boss.combo_step_speeds[_cut] * multiplier
	boss.set_cut_active(_cut)
	boss.kick_dust(-boss.facing, 4 + _cut * 2)


func _next_cut() -> void:
	if _cut + 1 < BossSamuraiPig.POSE_CUTS.size():
		_windup(_cut + 1)
		return
	if boss.is_dual_wielding() and boss.dual_combo_chains_spin:
		change_state(SPIN)
		return
	_phase = Phase.RECOVER
	_timer = boss.combo_recover_time
