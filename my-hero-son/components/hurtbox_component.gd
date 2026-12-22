class_name HurtboxComponent
extends Area2D

## Área que RECEBE dano. Repassa o golpe para o HealthComponent.
## Fica parada esperando: quem procura alvos é o HitboxComponent.

## Um golpe bateu no escudo (`shielded`) e não fez dano.
signal hit_blocked(hitbox: HitboxComponent)

@export var health: HealthComponent
## Escudo: o golpe conta como acerto para quem bateu (o tiro some), mas a
## vida não muda (ex.: planta cuspidora de boca fechada).
@export var shielded: bool = false
## Som ao levar dano (vazio = nenhum; o Player e os chefes tocam o próprio).
## Se o golpe tiver som próprio (HitboxComponent.hit_sound), toca esse.
@export var hit_sound: StringName = &"hit_enemy"
## Som do golpe batendo no escudo.
@export var blocked_sound: StringName = &"shield_block"


func _ready() -> void:
	monitoring = false
	monitorable = true


## Chamado por um HitboxComponent. Retorna true se o golpe entrou (ou bateu
## no escudo); false se foi ignorado.
func receive_hit(hitbox: HitboxComponent) -> bool:
	if health == null:
		return false
	if shielded:
		hit_blocked.emit(hitbox)
		if blocked_sound != &"":
			Audio.play(blocked_sound, global_position)
		return true
	var hit: bool = health.take_damage(hitbox.damage, hitbox.global_position, hitbox.body_contact)
	if hit:
		var sound: StringName = hitbox.hit_sound if hitbox.hit_sound != &"" else hit_sound
		if sound != &"":
			Audio.play(sound, global_position)
	return hit
