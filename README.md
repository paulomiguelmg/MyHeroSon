# My Hero Son

Um jogo de plataforma 2D em homenagem a um filho. Um cientista perde a esposa e o filho em um atentado, reconstrói o filho como um robô e os dois partem para fazer justiça.

Feito em **Godot 4** (GDScript, renderizador Compatibility, então roda no iPad com Xogot, no Android e na web).

## Controles
| Ação | Teclado | Controle | Toque |
|---|---|---|---|
| Andar | Setas / A-D | Direcional / analógico | ◀ ▶ |
| Pular | Z / Espaço | A | PULO |
| Atirar | X / J | X ou B | TIRO |

## Estrutura
- `scenes/main.tscn`: cena inicial
- `scripts/level.gd`: a fase, desenhada em texto (`#` bloco, `E` inimigo, `T` torre, `^` espinho, `G` chegada)
- `scripts/player.gd`: o herói
