extends BossMotherState

## Cipós do alto: marca 2 ou 3 pontos no chão (um em cima do herói) e,
## depois do aviso, cipós caem do teto nesses pontos. Saia das marcas.
## Quando os cipós sobem de volta, ela abre.

var _drops: Array[MotherVineDrop] = []
var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	_drops.clear()
	boss.telegraph(boss.scaled_time(boss.drop_warn_time))
	for x: float in boss.pick_drop_points():
		_drops.append(boss.spawn_vine_drop(x))
	_timer = boss.sweep_recover_time


func physics_update(delta: float) -> void:
	for drop: MotherVineDrop in _drops:
		if is_instance_valid(drop) and not drop.is_finished():
			return
	_timer -= delta
	if _timer <= 0.0:
		change_state(OPEN)


## Cipós deste ataque (o teste confere onde caem).
func get_drops() -> Array[MotherVineDrop]:
	return _drops
