class_name GuardHurtbox
extends HurtboxComponent

## Hurtbox com guarda que depende de onde vem o golpe (ex.: o Porco samurai
## bloqueia só os golpes de frente). Antes de cada golpe pergunta ao dono
## (`guard_check`, recebe o golpe inteiro, para o dono saber quem atacou, e
## devolve se bloqueia) e liga o escudo (`shielded`) só para aquele golpe.

## Função (hitbox: HitboxComponent) -> bool. Vazia = nunca bloqueia.
var guard_check: Callable


func receive_hit(hitbox: HitboxComponent) -> bool:
	shielded = guard_check.is_valid() and bool(guard_check.call(hitbox))
	return super(hitbox)
