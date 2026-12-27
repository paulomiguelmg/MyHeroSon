# Girafa no heliponto da Torre Vértice

A [sala de avaliação](../../../../my-hero-son/tests/girafa_vertice/duelo.tscn) herda o heliponto da campanha. Abra a cena no Godot 4.8 e pressione F6. A prévia usa progresso próprio. A revisão de referência é `4deb914`.

## O que observar em movimento

- **Mira.** No alto, o rifle antigo continuava horizontal enquanto o laser descia. Agora a direção sai do eixo do ombro até o peito de Miguel. A ponta do cano fica a 63 px do eixo. O laser, o brilho de trava e o tiro partem dali. Quando o laser engrossa, a direção fica fixa por 0,35 s para permitir a esquiva.
- **Pisão.** A pata se eleva, segura no alto e cai. O dano começa na aterrissagem, 0,4 s após o início do aviso. Teste parado junto às patas e depois escapando antes do impacto.
- **Trote.** Os pares diagonais se alternam. Durante o apoio o casco recua 3,9 px por quadro no espaço local. O jogo multiplica esse deslocamento pela velocidade da animação para compensar o avanço do corpo. Confira também a frenagem de frente para a parede.
- **Escala.** O plano aberto de 768 px permanece fixo. Compare os dois poleiros em 16∶9 e com `-- --ipad`. A simulação verifica a composição e os comandos de toque. Para medir desempenho é preciso usar o aparelho.

## Teste de demolição

A campanha mantém a chefe original. A arena de avaliação acrescenta duas decisões ao combate. O rifle passa de 480 para 650 px/s, ou 740 px/s na fúria. A preparação inicial cai de 1 s para 0,62 s, com mais 0,29 s de mira travada. O dano do tiro continua em 3.

- **Salvar os apoios.** A Girafa lança uma carga em arco e salta. Um tiro comum ou um golpe de espada desarma a carga no ar ou durante os 2,2 s de pavio. A explosão quebra um dos três apoios e causa 2 de dano em um raio de 66 px. O terceiro apoio perdido derruba a cobertura, mesmo com vida sobrando. Vencer antes que o pavio acabe cancela o ataque. A próxima tentativa começa com os três apoios.
- **Mudar de posição.** A partir de 18 dos 36 pontos de vida, a Girafa pode saltar sobre a posição de Miguel. Ela trava o destino na decolagem. Corra para o lado e pule a onda de choque na aterrissagem. Depois do impacto há 0,46 s de recuperação.

O [teste de demolição](../../../../my-hero-son/tests/test_giraffe_siege.gd) exercita os dois desarmes, a interrupção antes e depois do lançamento, o pouso com e sem esquiva e a perda dos três apoios. As armas e o dano usam os componentes da campanha. A carga reutiliza o núcleo da serra e os apoios usam a viga do Vértice.

## Arquivos de produção

[Conceito 03](../giraffe_concept_03.jpeg) → [malha original](atalaia.glb) → [renderização local](render.py) → [quadros e encaixes](../../../../my-hero-son/tests/girafa_vertice/poses.gd). Uma geração de imagem para 3D no Tripo HD 3.5 com textura padrão, PBR e limite de 240 mil faces. Saldo observado de 2330 para 2285 créditos.

O fluxo de personagem e arma do Canvas orientou a separação das peças. A geração foi feita diretamente no Tripo Studio via MCP. A malha veio sem esqueleto, com duas armas. A biblioteca de quadrúpedes oferecia caminhada. Os movimentos de combate usam articulações específicas dessa malha no Blender. A arma principal é isolada e nivelada na renderização. A arma traseira fica fora dos quadros. Nenhuma geração externa é necessária para repetir a renderização.

A partir da raiz do repositório, com Blender 5.2 e FFmpeg disponíveis no terminal, use uma pasta de saída vazia. Os comandos escrevem só nessa pasta.

```powershell
blender -b --factory-startup --python-exit-code 1 --python reference/bosses/giraffe/vertice/render.py -- body build/girafa
blender -b --factory-startup --python-exit-code 1 --python reference/bosses/giraffe/vertice/render.py -- rifle build/girafa
ffmpeg -i build/girafa/pose%02d.png -vf tile=8x7 -frames:v 1 build/girafa/atalaia.png
```

Compare `atalaia.png` e `marksman.png` com o atlas e o rifle da prévia. O atlas tem 51 poses únicas em células de 480 × 432, exibidas a 1/3 do tamanho. O rifle usa escala 1/4. O arquivo `seq.json` descreve os clipes com velocidade, repetição e linhas de índice, X, Y e inclinação. Se alterar a ordem das poses ou a posição do ombro, atualize a tabela `CLIPS` em `poses.gd` antes de avaliar o resultado.

```powershell
godot --headless --path my-hero-son res://tests/test_boss_giraffe.tscn
godot --headless --path my-hero-son res://tests/test_giraffe_vertice.tscn
godot --headless --path my-hero-son res://tests/test_giraffe_siege.tscn
godot --headless --path my-hero-son --resolution 1024x768 res://tests/test_giraffe_vertice.tscn -- --ipad
```
