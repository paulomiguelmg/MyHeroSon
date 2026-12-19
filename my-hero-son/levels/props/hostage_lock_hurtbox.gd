class_name HostageLockHurtbox
extends HurtboxComponent

## Tranca da cela do refém: só leva dano se o herói enxerga a tranca (nenhuma
## parede da camada world entre o peito dele e ela). Assim um cofre fechado
## (refém atrás de um bloco rachado) não abre com o que passa por parede:
## os morceguinhos da revoada (voam por cima do cenário), o tiro do rifle
## nascido dentro do bloco ou a ponta de um golpe longo encostado nele.
## Sem herói na cena (testes da tranca sozinha), vale qualquer golpe.

const WORLD_MASK: int = 1

## Altura (px) acima dos pés do herói de onde ele "olha" para a tranca.
@export var hero_eye_height: float = 28.0


func receive_hit(hitbox: HitboxComponent) -> bool:
	if not hero_sees_lock():
		return false
	return super.receive_hit(hitbox)


## O herói enxerga a tranca (sem parede no meio)?
func hero_sees_lock() -> bool:
	var hero: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if hero == null:
		return true
	var from: Vector2 = hero.global_position + Vector2(0.0, -hero_eye_height)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, global_position, WORLD_MASK)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()
