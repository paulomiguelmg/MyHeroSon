class_name MeleeAttackData
extends Resource

## Um golpe da lâmina (um passo do combo ou o golpe no ar). Cada golpe é um
## arquivo .tres em data/attacks/, então dá para ajustar tempo, dano e
## alcance no Inspetor sem mexer no código.
##
## Linha do tempo de um golpe (em segundos, desde o aperto):
##   0 ──startup──▶ corte (dano ligado por active_time) ──▶ ... ──▶ duration
##   O próximo golpe do combo pode começar depois do corte (startup + active).
##   Depois de `duration`, ainda há `combo_window` para apertar e continuar.

## Animação do herói (no SpriteFrames da Forma).
@export var animation: StringName = &"slash_1"
## Arco do corte (efeito que some sozinho).
@export var effect_scene: PackedScene
## Centro do arco em relação aos pés (olhando para a direita).
@export var effect_offset: Vector2 = Vector2(0.0, -32.0)
@export var damage: int = 2
## Som quando o corte começa e quando acerta alguém (ids do Audio).
@export var swing_sound: StringName = &"slash"
@export var hit_sound: StringName = &"slash_hit"
## Mantém o som da lâmina entre cortes encadeados.
@export var energy_saber: bool = false
@export_group("Área de dano (olhando para a direita, em relação aos pés)")
@export var hitbox_size: Vector2 = Vector2(56.0, 60.0)
@export var hitbox_offset: Vector2 = Vector2(26.0, -34.0)
## Opcional: caminho do centro da área de dano durante o corte (do começo ao
## fim de `active_time`, em partes iguais). Serve para golpes longos que
## varrem um arco, como o pescoço da Girafa. Vazio = fica em `hitbox_offset`.
@export var hitbox_path: PackedVector2Array = PackedVector2Array()
## Opcional: tremor de tela (força, duração em s) quando o golpe acerta.
## Zero = sem tremor.
@export var hit_shake: Vector2 = Vector2.ZERO
@export_group("Impacto ao acertar")
## Empurrão (px/s) em quem levou o golpe: x = para longe do herói,
## y = vertical (negativo = para cima, só se o alvo estiver no chão).
## Inimigos comuns são empurrados; os presos no chão e os chefes só dão um
## tranco no desenho.
@export var knockback: Vector2 = Vector2(120.0, 0.0)
## Congelada curtinha (s, tempo real) ao acertar: faz o golpe "pesar".
## Zero = sem hit-stop.
@export var hit_stop: float = 0.04
@export_group("Onda no chão (só no chão)")
## Opcional: onda criada dos dois lados quando o corte começa (ex.: soco
## no chão da Forma Rinoceronte). A cena precisa ser um Projectile.
@export var ground_wave_scene: PackedScene
## Distância (px) dos pés até onde cada onda nasce.
@export var ground_wave_offset: float = 14.0
## Tremor de tela (força, s) quando a onda sai. Zero = sem tremor.
@export var ground_wave_shake: Vector2 = Vector2.ZERO
@export_group("Mergulho (só no ar)")
## Velocidade do herói durante o golpe no ar (x = para a frente, y = para
## baixo), ex.: o mergulho de garras da Águia. Zero = o golpe não mexe no
## movimento. Com mergulho, tocar o chão encerra o golpe.
@export var air_velocity: Vector2 = Vector2.ZERO
## Quique para cima (px/s) quando o mergulho acerta alguém. 0 = sem quique.
@export var bounce_on_hit: float = 0.0
## Preparação (s) parado no ar antes de mergulhar (ex.: erguer os punhos na
## pancada no chão). Zero = mergulha na hora.
@export var air_hang_time: float = 0.0
## O mergulho só acaba no chão: ignora `duration` e a área de dano fica
## ligada até lá (de qualquer altura, continua caindo).
@export var dive_until_floor: bool = false
## Opcional: golpe que começa quando o mergulho toca o chão (ex.: o impacto
## da pancada no chão, com ondas e recuperação). Vazio = o golpe só acaba.
@export var landing_attack: MeleeAttackData
@export_group("Trava")
## O herói fica travado até o fim do golpe (`duration`): não anda, não pula,
## não atira, não troca de Forma nem encadeia outro golpe. Só tomar dano
## cancela. Serve para golpes pesados com recuperação longa.
@export var locks_hero: bool = false
## No fim deste golpe de chão, inicia o próximo sem exigir outro toque.
@export var auto_chain: bool = false
@export_group("Tempo (s)")
## Preparação antes de causar dano.
@export var startup_time: float = 0.033
## Quanto tempo o corte causa dano.
@export var active_time: float = 0.12
## Duração total do golpe (pose na tela; no chão, o herói fica parado).
@export var duration: float = 0.27
## Tempo extra depois do golpe para apertar e continuar o combo.
@export var combo_window: float = 0.2
@export_group("Passo à frente (só no chão)")
## Velocidade máxima (px/s) do passo à frente.
@export var step_speed: float = 90.0
## Quanto tempo (s) dura o passinho.
@export var step_time: float = 0.1
## Tempo até o impulso máximo. Zero mantém a arrancada imediata.
@export var step_peak_time: float = 0.0
## Interrompe uma passada longa antes que o alvo saia da frente da lâmina.
@export var stop_at_target: bool = false
