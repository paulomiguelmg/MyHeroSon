extends BossMotherState

## Chuva de sementes: o núcleo brilha pela fresta (aviso) e ela cospe de 3
## a 5 sementes-granada (as da cuspidora) em arco, espalhadas em volta do
## herói. Depois que caem, ela abre.

var _timer: float = 0.0
var _targets: Array[float] = []
var _fired: int = 0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_timer = boss.scaled_time(boss.seeds_warn_time)
	_targets = boss.pick_seed_targets()
	_fired = 0
	boss.telegraph(_timer)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	if _fired < _targets.size():
		boss.spawn_seed(_targets[_fired])
		_fired += 1
		_timer = boss.seed_interval
		if _fired == _targets.size():
			_timer = boss.seed_flight_time
		return
	change_state(OPEN)

