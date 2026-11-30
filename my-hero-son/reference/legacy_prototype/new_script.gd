extends CharacterBody2D
class_name PlayerBody

enum MoveState {
	IDLE,
	RUN,
	JUMP
}

@export var speed: float = 300.0
@export var jump_velocity: float = -400.0
@export var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var current_state: MoveState = MoveState.IDLE

func _physics_process(delta: float) -> void:
	# Aplica a gravidade e transiciona de estado se estiver caindo
	if not is_on_floor():
		velocity.y += gravity * delta
		current_state = MoveState.JUMP

	# Lida com o pulo e garante apenas pular quando está no chão
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity
		current_state = MoveState.JUMP

	# Lida com o movimento para esquerda e direita
	var direction: float = Input.get_axis("ui_left", "ui_right")
	if direction != 0.0:
		velocity.x = direction * speed
		if is_on_floor():
			current_state = MoveState.RUN
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		if is_on_floor():
			current_state = MoveState.IDLE

	# Aplica o movimento sem parâmetros, usando o padrão do Godot 4
	move_and_slide()
	
	# Chama a atualização da animação passando a direção
	update_animation(direction)

func update_animation(direction: float) -> void:
	# Verificação de segurança, não faz nada se não tiver anim
	if not anim:
		return
		
	# Toca a animação correspondente ao estado atual
	match current_state:
		MoveState.IDLE:
			anim.play("idle")
		MoveState.RUN:
			anim.play("run")
		MoveState.JUMP:
			anim.play("jump")
			
	# Atualiza a direção que o sprite está olhando (flip_h)
	if direction < 0.0:
		anim.flip_h = true
	elif direction > 0.0:
		anim.flip_h = false
