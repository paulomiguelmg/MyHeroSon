class_name HitboxComponent
extends Area2D

## Área que CAUSA dano. A cada frame de física procura HurtboxComponents
## encostados e aplica o dano.
## - Golpes e tiros: acertam cada alvo uma vez por ativação (`reset_hits`).
## - Contato contínuo (corpo do inimigo): `continuous = true`; quem evita
##   dano repetido é a invencibilidade do alvo.
## - `damage` 0 = não machuca (ex.: corpo do chefe na recuperação).

## Acertou um alvo (o projétil usa para sumir, por exemplo).
signal hit_landed(hurtbox: HurtboxComponent)

@export var damage: int = 1
## Liga e desliga o dano sem mexer na física (seguro durante o frame).
@export var active: bool = true
@export var continuous: bool = false
## Som do acerto (ex.: `slash_hit` da lâmina). Vazio = o alvo escolhe o som
## dele (HurtboxComponent.hit_sound).
@export var hit_sound: StringName = &""

## Um esbarrão e um projétil podem ter o mesmo dano, mas reações diferentes.
var body_contact: bool = false
var _hit_targets: Array[HurtboxComponent] = []


## Resolve o contato depois das armas e dos golpes do mesmo passo de física.
func setup_contact(amount: int) -> void:
	body_contact = true
	damage = amount
	process_physics_priority = 1


func _ready() -> void:
	monitoring = true
	monitorable = false


func _physics_process(_delta: float) -> void:
	if not active or damage <= 0 or (body_contact and get_parent().is_queued_for_deletion()):
		return
	for area: Area2D in get_overlapping_areas():
		var hurtbox: HurtboxComponent = area as HurtboxComponent
		if hurtbox == null:
			continue
		if not continuous and _hit_targets.has(hurtbox):
			continue
		if hurtbox.receive_hit(self):
			if not continuous:
				_hit_targets.append(hurtbox)
			hit_landed.emit(hurtbox)


## Esquece quem já foi atingido (chamar ao começar um novo golpe).
func reset_hits() -> void:
	_hit_targets.clear()
