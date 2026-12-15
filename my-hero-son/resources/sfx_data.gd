class_name SfxData
extends Resource

## Um efeito sonoro: o arquivo e como ele entra na mixagem.
## Os sons são gerados por código (tools/gen_sfx.py), que também escreve a
## biblioteca (data/audio/sfx_library.tres) com estes valores. Para ajustar
## a mixagem, mude a receita no gen_sfx.py e rode de novo.

## Nome usado no jogo: `Audio.play(&"jump")`.
@export var id: StringName = &""
@export var stream: AudioStream
## Volume relativo (dB). Todo arquivo sai com pico em -1 dBFS; é aqui que
## um som fica mais baixo que outro (passos baixinhos, explosão alta).
@export var volume_db: float = 0.0
## Quantos deste som tocam ao mesmo tempo. Passou disso, o mais antigo é
## cortado (ex.: tiros seguidos não empilham).
@export var max_voices: int = 4
## Variação aleatória da altura a cada toque (0,04 = ±4%), para o mesmo som
## repetido não soar robótico demais.
@export var pitch_jitter: float = 0.04
## Toca mesmo com o jogo pausado (menus, troca de sala).
@export var ignore_pause: bool = false
## Som contínuo (carga, wall-slide): toca com `Audio.start_loop`.
@export var loop: bool = false
