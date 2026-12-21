class_name FormData
extends Resource

## Define uma Forma do herói: aparência, corpo, física e habilidades.
## Cada Forma é um arquivo .tres em data/forms/. O Player e os estados
## leem os valores daqui, então trocar de Forma = trocar este recurso.

@export var id: StringName = &"base"
@export var display_name: String = "Base"

@export_group("Aparência")
## Animações da Forma (usado quando houver arte; no greybox fica vazio).
@export var sprite_frames: SpriteFrames
## Resolução da arte por unidade lógica. Não muda as medidas de combate.
@export_range(1, 8) var sprite_density: int = 1
## Cor do retângulo provisório (greybox).
@export var placeholder_color: Color = Color(0.25, 0.55, 0.95)
## Boca do canhão em cada pose de tiro (animação → posição em relação aos
## pés, olhando para a direita). Sem entrada, o canhão usa a posição padrão.
@export var muzzle_offsets: Dictionary[StringName, Vector2] = {}
## Cor do rastro (afterimage) do dash e do rasante: a energia da Forma.
@export var trail_color: Color = Color(1.0, 0.25, 0.3, 0.8)

@export_group("Corpo")
## Tamanho da colisão em pixels (largura, altura). A origem fica nos pés.
@export var body_size: Vector2 = Vector2(14.0, 30.0)
## Área que recebe dano (usada quando existir o HurtboxComponent).
@export var hurtbox_size: Vector2 = Vector2(12.0, 26.0)

@export_group("Corrida")
## Velocidade de corrida em pixels por segundo.
@export var run_speed: float = 90.0
## Distância de um ciclo completo das duas pernas. Zero mantém o FPS da arte.
@export var run_cycle_distance: float = 0.0
## Sons dos passos, alternados (vazio = passo leve padrão do herói).
@export var footstep_sounds: Array[StringName] = []

@export_group("Pulo e gravidade")
## Velocidade inicial do pulo (px/s, para cima).
@export var jump_velocity: float = 320.0
## Aceleração da gravidade (px/s²).
@export var gravity: float = 900.0
## Velocidade máxima de queda (px/s).
@export var max_fall_speed: float = 340.0
## Quanto da subida sobra ao soltar o botão de pulo (0 = para na hora).
@export_range(0.0, 1.0) var jump_cut_multiplier: float = 0.3

@export_group("Dash")
## Velocidade do dash (px/s). Também é a velocidade no ar do dash-jump.
@export var dash_speed: float = 210.0
## Duração máxima do dash (s).
@export var dash_duration: float = 0.45
## Quantos dashes no ar por pulo.
@export var max_air_dashes: int = 1

@export_group("Parede")
@export var can_wall_jump: bool = true
## Velocidade máxima de queda deslizando na parede (px/s).
@export var wall_slide_speed: float = 90.0
## Impulso do wall-jump: x = para longe da parede, y = para cima.
@export var wall_jump_velocity: Vector2 = Vector2(150.0, 300.0)
## Tempo (s) em que o input horizontal fica travado após o wall-jump.
@export var wall_jump_lock_time: float = 0.12

@export_group("Golpe corpo a corpo")
## Combo no chão desta Forma (ex.: garras do Tigre). Vazio = usa o golpe
## padrão do herói (a lâmina, no MeleeComponent).
@export var melee_combo: Array[MeleeAttackData] = []
## Golpe no ar desta Forma. Vazio = usa o padrão do herói.
@export var melee_air_attack: MeleeAttackData

@export_group("Tiro do braço")
## Tiro desta Forma (ex.: grito sônico). Vazio = canhão padrão do Miguel.
@export var buster: BusterData

@export_group("Rifle e periscópio")
## Rifle de precisão desta Forma. Vazio = usa o canhão do braço.
@export var sniper: SniperData
## Quanto (px) a câmera desliza segurando o especial (o "pescoço
## periscópio"). 0 = a Forma não tem periscópio.
@export var periscope_distance: float = 0.0

@export_group("Rasante")
## Velocidade para a frente do rasante (px/s). 0 = a Forma não tem rasante.
@export var swoop_speed: float = 0.0
## Duração do "V" (s): metade descendo, metade subindo.
@export var swoop_duration: float = 0.5
## Velocidade vertical no começo (descendo) e no fim (subindo), px/s.
@export var swoop_drop_speed: float = 300.0
## Dano do corpo durante o rasante (o herói fica intocável).
@export var swoop_damage: int = 3
## Área de dano do rasante (largura, altura), em volta do corpo.
@export var swoop_hitbox_size: Vector2 = Vector2(32.0, 40.0)

@export_group("Planar")
## Velocidade máxima de queda planando (px/s), segurando o especial no ar.
## 0 = a Forma não plana. A Forma também precisa da tag `&"glide"`.
@export var glide_fall_speed: float = 0.0
## Velocidade horizontal planando (px/s).
@export var glide_speed: float = 0.0
## Freada (px/s²) ao abrir as asas caindo rápido, até `glide_fall_speed`.
@export var glide_brake: float = 1500.0

@export_group("Escalada")
## Velocidade subindo a parede com as garras cravadas (px/s), segurando o
## especial na parede. 0 = a Forma não escala (só faz wall-slide).
## A Forma também precisa da tag `&"wall_climb"` em `abilities`.
@export var climb_speed: float = 0.0
## Velocidade descendo a parede escalando (px/s).
@export var climb_down_speed: float = 0.0

@export_group("Investida")
## Investida com o chifre (ex.: Rinoceronte): apertar o especial no chão
## dispara o herói para a frente, intocável, com o corpo dando dano e
## empurrando inimigos. 0 = a Forma não tem investida.
@export var charge_speed: float = 0.0
## Duração máxima da investida (s).
@export var charge_duration: float = 0.45
## Espera (s) depois de uma investida antes de outra.
@export var charge_cooldown: float = 0.35
@export var charge_damage: int = 3
## Área de dano do corpo na investida (centro à frente do corpo).
@export var charge_hitbox_size: Vector2 = Vector2(28.0, 44.0)
## Empurrão (px/s) nos inimigos comuns atingidos.
@export var charge_knockback: float = 320.0
## Tremor de tela (força, s) ao bater numa parede.
@export var charge_wall_shake: Vector2 = Vector2(3.0, 0.2)

@export_group("Habilidades")
## Tags de exploração (ex.: &"wall_climb"). Portões checam estas tags.
@export var abilities: Array[StringName] = []
## O que o botão especial faz nesta Forma (aparece na lista de controles da
## pausa). Vazio = a Forma não tem especial.
@export var special_hint: String = ""
