class_name PlayerChargeState
extends PlayerState

## Investida com o chifre (Forma com `FormData.charge_speed` > 0, ex.:
## Rinoceronte). Apertar `special` no chão: o herói dispara para a frente
## por `charge_duration`, intocável, com o corpo dando dano e empurrando
## inimigos comuns. Conta como "impacto" de dash (quebra bloco rachado com
## a tag `break_blocks`). Bater numa parede ou acertar alguém para a
## investida com tremor; pular solta o herói; sair da borda cai.

var _timer: float = 0.0


func enter(_previous_state: StringName, _data: Dictionary) -> void:
	player.set_facing(player.get_input_direction())
	player.is_dash_jumping = false
	_timer = player.form.charge_duration
	player.set_charge_active(true)
	player.velocity.x = player.facing * player.form.charge_speed


func exit() -> void:
	player.set_charge_active(false)


func physics_update(delta: float) -> void:
	_timer -= delta
	if player.wants_jump():
		change_state(JUMP)
		return
	if not player.is_on_floor():
		change_state(FALL)
		return
	var hit_wall: bool = player.is_on_wall() and player.get_wall_normal().x * player.facing < 0.0
	if hit_wall or player.take_charge_impact():
		player.on_charge_hit_wall()
		player.velocity.x = 0.0
		change_state(get_ground_state())
		return
	if _timer <= 0.0:
		change_state(get_ground_state())
		return
	player.velocity.x = player.facing * player.form.charge_speed
	player.apply_gravity(delta)
