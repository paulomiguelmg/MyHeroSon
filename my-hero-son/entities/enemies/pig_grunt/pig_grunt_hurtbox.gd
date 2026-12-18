class_name PigGruntHurtbox
extends HurtboxComponent

## Hurtbox do porquinho: antes de cada golpe pergunta ao dono (`guard_check`,
## recebe o HitboxComponent e devolve se o escudo bloqueia) e liga o escudo
## só para aquele golpe. Diferente do GuardHurtbox, recebe o golpe inteiro
## para decidir o lado pelo DONO do golpe, e não pela posição da área de dano.

## Função (hitbox: HitboxComponent) -> bool. Vazia = nunca bloqueia.
var guard_check: Callable


func receive_hit(hitbox: HitboxComponent) -> bool:
	shielded = guard_check.is_valid() and bool(guard_check.call(hitbox))
	return super(hitbox)
