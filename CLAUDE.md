# MyHeroSon — Guia do Projeto

Fonte da verdade do projeto: arquitetura, padrões de GDScript e regras de trabalho. Leia antes de qualquer tarefa e mantenha atualizado.

**Documentos irmãos:**
- `design/GAME_BRIEF.md`: **o que** é o jogo (história, herói Miguel, chefes e Formas, escopo da 1.0). Decisões de design vivem lá.
- `ROADMAP.md`: **em que ordem** fazer. Lista de tarefas com critério de pronto.
- `docs/godot/`: referência do Godot 4.4 a 4.6 (mudanças de API, boas práticas). Consulte antes de usar uma API de que não tenha certeza.

- **Projeto Godot:** `my-hero-son/` (abrir `my-hero-son/project.godot`)
- **Engine:** Godot **4.6.1** com GDScript. O executável fica em `Godot_v4.6.1-stable_win64.exe/` (é uma pasta).
- **Idioma:** conversa, documentação e comentários de código em **português (PT-BR)**. Identificadores (variáveis, funções, classes, nós, arquivos) em **inglês**.
- **Perfil do dono:** iniciante/intermediário em programação. Explique as decisões de forma curta e didática, sem jargão desnecessário.

---

## 1. Visão do jogo

Jogo 2D de ação e plataforma em pixel art retrô, com estrutura de **metroidvania**. O protagonista, **Miguel Zane**, é inspirado no filho do autor. Resumo abaixo; detalhes e decisões em `design/GAME_BRIEF.md`.

**História:** um cientista perde a esposa e o filho em um atentado. Com tudo o que sabe, reconstrói o filho como um robô, e os dois partem para fazer justiça contra quem destruiu a família. (O conceito em `reference/rival/`, o menino meio ciborgue, combina com essa premissa.)

**Protótipo anterior:** a branch `prototipo-toque` no GitHub guarda uma versão antiga e pequena do jogo (fase em texto, inimigo andador, torre que mira, tiro com limite de 3, barra de vida, parallax, controles de toque). Serve como **referência de design**, não de código: a arquitetura dela não segue este guia.

As referências (Mega Man X5, Mega Man ZX) servem para a **sensação de jogo** (controles, ritmo, estrutura). Personagens, nomes, arte, música e fases são **originais**. Não copie assets, nomes nem design de fases desses jogos.

### 1.1 Movimentação (pilar nº 1: controles "snappy")
- Resposta imediata: aceleração e desaceleração quase instantâneas no chão, sem inércia exagerada.
- **Corrida** com velocidade constante.
- **Pulo com altura variável:** soltar o botão corta a velocidade vertical (ex.: `velocity.y *= jump_cut_multiplier`).
- **Dash** no chão e no ar, com duração e distância fixas. O dash aéreo tem limite de usos por pulo.
- **Dash-jump:** pular durante o dash mantém a velocidade do dash até tocar o chão.
- **Wall-slide:** queda lenta ao encostar na parede segurando a direção dela.
- **Wall-jump:** impulso para longe da parede, com um breve bloqueio de input horizontal (alguns frames) para o salto ter leitura.
- **Tolerâncias obrigatórias:** *coyote time* (pular logo após sair da borda) e *jump buffer* (apertar pulo um pouco antes de tocar o chão).
- Toda a física roda em `_physics_process` com valores ajustáveis via `@export` ou via `FormData`, nunca com números mágicos espalhados.

### 1.2 Progressão e mapa
- Mundo interconectado dividido em **salas** (uma cena por sala), com transições entre elas.
- O mapa é revelado conforme o jogador visita as salas.
- Caminhos bloqueados exigem **habilidades** obtidas em Formas (ex.: quebrar bloco, escalar, nadar).
- Portões e obstáculos checam **tags de habilidade** (`StringName`, ex.: `&"break_blocks"`), nunca o nome da Forma. Assim, mais de uma Forma pode abrir o mesmo caminho.

### 1.3 Chefes e Transformações (mecânica central)
- Derrotar um chefe (ex.: Chefe Tigre) desbloqueia uma **Forma**.
- Cada Forma altera:
  1. **Aparência:** um `SpriteFrames` próprio com todas as animações.
  2. **Proporção e colisão:** tamanho da `CollisionShape2D` e da hurtbox, atualizados em tempo real.
  3. **Atributos físicos:** velocidade, pulo, gravidade/peso, dash.
  4. **Habilidades exclusivas:** ataques e utilidades de exploração.
- **Segurança na troca:** antes de aumentar a colisão, testar se há espaço (`test_move`/`ShapeCast2D`). Sem espaço, a troca é negada com feedback visual/sonoro. A origem do personagem fica **nos pés**, para a troca não afundar nem levantar o corpo.
- A troca de Forma emite `EventBus.form_changed` (HUD, áudio e efeitos reagem a isso).

### 1.4 Estilo visual
- Pixel art com animações fluidas.
- **Resolução base: 640×360** (16:9, escala inteira 3× em 1080p). Era 480×270 até dez/2026; mudou para ver mais da arena. Depois de criar as fases de verdade, não mudar mais.
- Configuração pixel-perfect:
  - `display/window/size/viewport_width=640`, `viewport_height=360` (janela padrão 1280×720)
  - `display/window/stretch/mode="viewport"`, `stretch/scale_mode="integer"`
  - `rendering/textures/canvas_textures/default_texture_filter=0` (Nearest)
  - `rendering/2d/snap/snap_2d_transforms_to_pixel=true`
- Arte de referência (pixel arts do autor e artes de conceito) fica em `reference/<personagem>/`, na raiz do repositório e **fora** da pasta do projeto Godot (o Xogot gratuito tem limite de tamanho de projeto). É **material de referência**, não sprite final; o jogo nunca carrega nada dela.

### 1.5 Guia de sprites (PixelLab)
Trabalhamos **personagem por personagem**: um personagem só avança para o próximo quando estiver completo e testado no jogo.

**Padrão visual (vale para todos):**
- Visão **lateral**, olhando para a **direita** (o jogo espelha para a esquerda).
- **Pés na última linha** do quadro e corpo centralizado na horizontal. Assim a origem fica nos pés, como o código espera.
- Contorno preto de uma cor só, shading *basic/medium*, detail *medium*. Sem anti-aliasing, fundo transparente.
- Paleta limitada e fixa por personagem. Nada de preto puro na armadura: usar cinza-grafite, para destacar no fundo escuro.
- Herói: paleta em `reference/hero/hero_palette.png` (16 cores) e prompts, quadros e FPS de cada animação em `reference/hero/PIXELLAB_PROMPTS.md`. Esse guia é a fonte da verdade para o herói (versão mais fluida, 39 quadros no total).
- O PixelLab tende a gerar a armadura quase preta, mesmo pedindo cinza. Correção: `python tools/recolor_armor.py entrada.png saida.png previa.png` (mantém cabeça, passa a armadura para grafite e realça o vermelho). Sempre conferir a prévia.
- **API da PixelLab:** o Claude gera sprites direto pela API (`tools/pixellab_api.py`). Na nuvem a chave está salva no ambiente MyHeroSon (o proxy injeta; nunca vai para o git). Cada imagem gasta 1 geração da cota do dono: gerar poucas variações e mostrar antes de seguir. Usar a **API v2** (`post2`/`wait_job`): `animate-with-text-v3` (até 256 px, 4–16 quadros, `first_frame` + `last_frame` opcional) é bem melhor que a v1 e mantém o rosto. Para ciclos (corrida), passar a mesma pose como primeiro e último quadro. Ela não move o personagem no quadro (pulo fica no chão) e às vezes erra a ação (wall_slide virou braços abertos): conferir sempre e passar o `recolor_armor.py`. Para **mudar a pose** de um quadro, `edit-image-pixen` mantém rosto e armadura; ajuda desenhar o cenário na imagem (ex.: parede verde à esquerda) e pedir a pose em relação a ele (o fundo é removido no retorno). No wall_slide o Miguel olha para fora da parede (para atirar) e a mão/pé de trás encostam na borda da colisão.
- O PixelLab **não tem campo de negative prompt**: tudo vai num prompt só, e o que evitar entra no fim ("no helmet", "not pure black"...).

**Tamanho do canvas:**
| Tipo | Canvas | Altura aproximada do personagem |
|---|---|---|
| Herói e Formas | 64×64 | ~58–62 px |
| Inimigos comuns | 64×64 | 24–48 px |
| Chefes | 128×128 | 80–120 px |

**Animações por tipo** (quadros sugeridos; os marcados com * vêm depois):
| Herói / Forma | Quadros | | Inimigo comum | Quadros | | Chefe | Quadros |
|---|---|---|---|---|---|---|---|
| idle | 4 | | idle | 2–4 | | idle | 4 |
| run | 8 | | move | 4–6 | | move | 6 |
| jump (subindo) | 2 | | attack | 3–4 | | ataque 1, 2, 3 | 4–6 cada |
| fall | 2 | | hurt | 1–2 | | hurt | 2 |
| dash | 2–3 | | death | 4–6 | | death | 6 |
| wall_slide | 2 | | | | | intro | 4 |
| wall_jump | 2 | | | | | | |
| hurt | 2 | | | | | | |
| shoot* (parado/correndo/no ar) | 2–8 | | | | | | |
| transform* | 4–6 | | | | | | |

**Arquivos:**
- Um PNG por animação: `assets/sprites/<personagem>/<personagem>_<animação>.png` (ex.: `hero/hero_run.png`, `tiger/tiger_idle.png`).
- Quadros do mesmo tamanho, em **faixa horizontal** ou em grade. Se vier em grade, avisar quantas linhas e colunas.
- Nome de pasta = id do personagem em inglês `snake_case` (o mesmo usado em `reference/`).

**Fluxo de cada personagem:**
1. Gerar o personagem base no PixelLab a partir da referência em `reference/<personagem>/`.
2. Aprovar a pose base (o Claude avalia tamanho, contraste e identidade).
3. Gerar as animações da tabela a partir da pose base.
4. Salvar os PNGs em `assets/sprites/<personagem>/`.
5. O Claude monta o `SpriteFrames` (`data/forms/<forma>_frames.tres` ou junto da cena do inimigo/chefe), liga as animações aos estados e testa.

---

## 2. Padrões técnicos (obrigatórios)

### 2.1 GDScript
- **Tipagem estática estrita** em variáveis, parâmetros e retornos:
  ```gdscript
  var speed: float = 200.0
  func jump() -> void:
  func get_form() -> FormData:
  ```
  Use `:=` apenas quando o tipo for óbvio pela expressão (`var dir := Vector2.ZERO`).
- `class_name` em todo script reutilizável (componentes, resources, estados).
- `@onready var` com tipo para referenciar nós. Evite `get_node()` com string fora do `@onready`.
- Ordem dentro do script: `class_name`/`extends` → signals → enums/consts → `@export` → variáveis públicas → variáveis privadas (`_prefixo`) → `@onready` → funções do Godot (`_ready`, `_physics_process`...) → funções públicas → funções privadas.
- Nada de números mágicos: constantes nomeadas, `@export` ou dados em `Resource`.

### 2.2 Nomenclatura
| Item | Padrão | Exemplo |
|---|---|---|
| Arquivos e pastas | `snake_case` | `health_component.gd`, `boss_tiger.tscn` |
| Variáveis e funções | `snake_case` | `max_health`, `apply_form()` |
| Privados | `_snake_case` | `_dash_timer` |
| Constantes | `UPPER_SNAKE_CASE` | `MAX_AIR_DASHES` |
| Classes (`class_name`) | `PascalCase` | `HealthComponent`, `FormData` |
| Nós na árvore | `PascalCase` | `Hurtbox`, `StateMachine` |
| Signals | passado/evento, `snake_case` | `health_changed`, `died` |
| Ações de input | `snake_case` | `jump`, `dash` |

### 2.3 Composição sobre herança
- O `Player` é um orquestrador fino. A lógica fica em componentes (nós filhos):
  - `HealthComponent`: vida, dano, morte, invencibilidade.
  - `HitboxComponent` (`Area2D`): **causa** dano.
  - `HurtboxComponent` (`Area2D`): **recebe** dano e repassa ao `HealthComponent`.
  - `StateMachine` + estados (`Idle`, `Run`, `Jump`, `Fall`, `Dash`, `WallSlide`, `WallJump`, `Hurt`, `Transform`...), um script por estado.
  - `FormComponent`: guarda a `FormData` atual e aplica a troca.
- Inimigos e chefes reaproveitam os mesmos componentes.

### 2.4 Formas orientadas a dados
- `FormData` (`extends Resource`, `class_name FormData`) define cada Forma:
  - `id: StringName`, `display_name: String`
  - `sprite_frames: SpriteFrames`
  - `body_size: Vector2` (colisão) e `hurtbox_size: Vector2`
  - parâmetros de física: `run_speed`, `jump_velocity`, `gravity_scale`, `dash_speed`, `dash_duration`, `max_air_dashes`, `can_wall_jump`...
  - `abilities: Array[StringName]` (tags de exploração) e `attacks: Array[PackedScene]` (ou recursos de ataque)
- Cada Forma é um arquivo `.tres` em `data/forms/`.
- Trocar de Forma = `form_component.apply(form_data)`. Componentes e estados **leem os valores da Forma atual**. Proibido `if form == "tiger"` ou `match` por Forma no Player.

### 2.5 Comunicação
- **Filho → pai:** signals.
- **Pai → filho:** chamada direta de método.
- **Global:** `EventBus` (autoload) apenas para eventos que cruzam sistemas: HUD, troca de Forma, desbloqueio de área, chefe derrotado, sala visitada. Não usar o EventBus como atalho para comunicação local.
- **Estado persistente:** `GameState` (autoload) guarda Formas desbloqueadas, salas visitadas, itens e flags. O save vai em `user://`.

### 2.6 Input
- Nunca usar `ui_*` para gameplay. Ações próprias: `move_left`, `move_right`, `move_up`, `move_down`, `jump`, `dash`, `shoot` (tiro do braço; segurar carrega), `melee` (golpe corpo a corpo), `special`, `form_next`, `form_prev`, `pause`.
- Suportar teclado, controle e **toque na tela** (botões virtuais que disparam as mesmas ações).

### 2.7 Camadas de física (Layers)
| # | Nome | Uso |
|---|---|---|
| 1 | `world` | Tilemap, paredes, plataformas |
| 2 | `player` | Corpo do jogador |
| 3 | `enemy` | Corpos de inimigos |
| 4 | `player_hitbox` | Ataques do jogador |
| 5 | `enemy_hitbox` | Ataques de inimigos e perigos |
| 6 | `player_hurtbox` | Área que recebe dano no jogador |
| 7 | `enemy_hurtbox` | Área que recebe dano nos inimigos |
| 8 | `trigger` | Transições de sala, portões, coletáveis |
| 9 | `hero_platform` | Plataformas finas só do herói (degraus de arena; chefes passam por elas) |

Os nomes devem ser configurados em `project.godot` (`layer_names/2d_physics`) quando o projeto for organizado.

---

## 3. Estrutura de pastas

### 3.1 Estado atual
```
Jogo Antigravit/
├── CLAUDE.md
├── ROADMAP.md                       # tarefas em ordem + registro de entregas
├── design/GAME_BRIEF.md             # visão, história, chefes/Formas, escopo da 1.0
├── docs/godot/                      # referência de APIs do Godot 4.4–4.6 (adaptada, MIT)
├── tools/recolor_armor.py           # clareia armadura escura dos sprites do PixelLab (Python + Pillow)
├── tools/pixellab_api.py            # chamadas à API da PixelLab (gerar imagens/animações daqui)
├── tools/gen_effect_sprites.py      # desenha por código os efeitos do Miguel (tiros, clarão, faísca, arco do golpe)
├── tools/build_blade_attack.py      # monta golpes com a lâmina e o rastro desenhados por código sobre corpos da PixelLab
├── tools/build_blade_flip.py        # monta o mortal para frente do Miguel no ar (slash_air): corpos encolhidos da PixelLab (reference/hero/flip_bodies/) girados por RotSprite, lâmina e rastro em círculo por código; reescreve slash_air no base_frames.tres e imprime o hitbox_path
├── tools/build_claw_attack.py       # monta os golpes de garra laser da Forma Tigre (garras longas, rastro e X por código sobre as poses da PixelLab; giro no ar por RotSprite) e reescreve as animações claw_* do tiger_frames.tres
├── tools/build_tiger_shoot.py      # monta as poses de tiro da Forma Tigre (shoot, shoot_air, shoot_wall, shoot_run, garras curtas na mão) e a escalada (wall_climb), a partir de reference/hero_tiger/shoot_bodies/, e reescreve essas animações no tiger_frames.tres
├── tools/gen_claw_shot_sprites.py  # desenha por código o tiro do Tigre (claw_shot_small/medium/large), a faísca claw_spark e o brilho claw_flash
├── tools/build_giraffe_neck.py      # monta a animação do pescoço periscópio da Forma Girafa (pescoço esticando, por código)
├── tools/build_giraffe_rifle.py     # separa o rifle da pose de mira da Forma Girafa e gera o rifle girado (passos de 15°)
├── tools/build_bat_form.py          # monta os sprites da Forma Morcego (folhas da PixelLab alinhadas pelos pés, idle, pose do grito de boca aberta)
├── tools/build_wing_attack.py      # monta as Asas-lâmina da Forma Morcego (asas mecânicas e rastro vermelho por código sobre poses da PixelLab; giro no ar por RotSprite)
├── tools/build_bat_wings_folded.py  # põe as asas dobradas (mesmo desenho do golpe) nas costas de todas as animações de movimento da Forma Morcego, a partir de reference/hero_bat/no_wings/
├── tools/build_giraffe_neck_attack.py  # monta o pescoço chicote da Forma Girafa (corpo da PixelLab + capacete girado por RotSprite + pescoço e rastro por código); imprime o centro da cabeça de cada quadro para o hitbox_path
├── tools/gen_level_sprites.py       # desenha por código a arte da fase de entrada: atlas de piso (city_tiles), torre (base, cano, tiro), poste de luz e entulho
├── tools/process_background.py     # ajusta as camadas de fundo da PixelLab (amplia 2x, neblina, menos saturação)
├── tools/build_tiger_anims.py      # monta as animações do chefe Tigre (faixas 160×160, pés na última linha, + tiger_frames.tres) a partir de reference/bosses/tiger/gen/anim/
├── tools/build_giraffe_boss.py     # monta as animações da chefe Girafa: trote (12 quadros da PixelLab), mira ampliada ao tamanho da pose parada, idle com cauda/pescoço e pose agachada (por código); mede a passada do trote
├── tools/build_bat_motion.py      # monta as animações de voo da chefe Morcego (bater de asas, pairar inclinada por RotSprite, grito, decolagem/pouso) no tamanho cheio (reference/bosses/bat/full/) e reduz tudo para o jogo (SCALE 0,625, moda por área com contorno preservado), reescrevendo as regiões do bat_frames.tres
├── tools/gen_boss_effects.py       # desenha por código a onda do pisão do Tigre (tiger_quake) e a poeira grande (tiger_dust)
├── tools/build_boss_poses.py       # alinha as poses dos chefes da PixelLab (fontes em reference/bosses/<chefe>/gen/) com a origem do chefe e salva em assets/sprites/<chefe>/
├── tools/gen_world_props.py       # desenha por código os props do mundo: checkpoint (farol do pai, 3 quadros 32×56) e o brilho dele, health_capsule (cápsula de energia, 2 quadros 16×24)
├── tools/build_area_rooms.py      # gera as salas da área do Tigre (room_city_02–06 e secreta) a partir de retângulos de células: TileMap com bordas certas + parede de fundo sem colisão; `smooth()` = parede lisa (`|` no `--ascii`). Rodar de novo SUBSTITUI as cenas; `--ascii` só imprime o desenho
├── tools/gen_jungle_sprites.py     # desenha por código a arte da selva: jungle_tileset (Concreto, Terra, Tronco, Galho de mão única), jungle_tiles (atlas da arena), cipós, folhagem da frente, samambaia, raízes, placa, carro com plantas, cogumelos, vaga-lume, copa e a árvore gigante da PixelLab escurecida
├── tools/build_jungle_rooms.py     # gera room_jungle_01–05 e levels/props/jungle_arena_decor.tscn (usa o RoomDef do build_area_rooms.py; `--ascii`: `#` concreto, `%` terra, `|` tronco, `=` galho). Rodar de novo SUBSTITUI as cenas
├── tools/gen_tower_sprites.py      # processa o fundo da PixelLab do prédio (corta faixas pretas, escurece, rosa vira âmbar, amplia 2x) e desenha por código o tower_tileset e os enfeites tower_*
├── tools/build_tower_rooms.py      # gera room_tower_01–05 e o visual da cobertura (room_boss_giraffe, mesma geometria da luta); usa o RoomDef do build_area_rooms.py + vidro, parede de fundo, janelas, enfeites, vento e smooth_plate. Rodar de novo SUBSTITUI as cenas
├── tools/build_jungle_spitter.py   # monta a planta cuspidora da Selva a partir de reference/enemies/jungle_spitter/ (fechada/aberta da PixelLab; quadro do meio, tranco do cuspe, semente, estouro e brilho por código)
├── tools/build_jungle_mother.py     # monta a Planta-mãe (poses da PixelLab em reference/bosses/jungle_mother/ + respiração) e desenha por código os cipós (mother_vine, mother_vine_tip), a parede de cipós, o brilho do núcleo e a marca de aviso
├── tools/build_rhino_boss.py       # monta as poses do chefe Rinoceronte (fontes da PixelLab em reference/bosses/rhino/gen/, alinhadas pelos pés): brocas dos braços redesenhadas por código (girando, pistão para cavar), afundar/sair do chão por corte na linha do chão, salto e saída pela investida girada (RotSprite); desenha também a pedra do teto, o cristal do minério raro e o caixote de explosivos
├── tools/gen_mine_sprites.py        # desenha por código a arte da mina: mine_tileset, enfeites mine_* (trilho, vagonete, escora, lampião, elevador, cristais, caixotes, placa) e processa o fundo mine_far/mid
├── tools/build_mine_enemies.py      # monta o minerador e a escavadeira (fontes da PixelLab em reference/enemies/mine/)
├── tools/build_mine_rooms.py        # gera room_mine_01–05 (RoomDef do build_area_rooms.py; `--ascii`: `#` rocha, `=` tábua de mão única, `X` bloco rachado). Rodar de novo SUBSTITUI as cenas
├── tools/gen_airbase_sprites.py      # desenha por código a arte da base aérea: airbase_tileset (Pista, Passarela de mão única, paredes de fundo sem colisão), enfeites airbase_*, o drone de patrulha e processa o fundo airbase_far/mid (PixelLab)
├── tools/build_airbase_rooms.py      # gera room_airbase_01–05 (RoomDef do build_area_rooms.py; vento, chapa lisa, drones). Rodar de novo SUBSTITUI as cenas
├── tools/build_eagle_boss.py        # monta a chefe Águia (fontes da PixelLab em reference/bosses/eagle/gen/): cabeça do conceito colada em todos os quadros (olho azul), redução por moda de área (SCALE 0,7, quadros 136×136), pairar inclinada por RotSprite, pose cravada no chão por corte; desenha a pena-lâmina e o céu da pista (eagle_arena_sky) e reescreve o eagle_frames.tres
├── tools/build_eagle_talon.py       # monta os golpes da Forma Águia (corpos da PixelLab em reference/hero_eagle/talon_bodies/, capacete colado, asas, rastro dourado, fogo de reentrada no rider kick)
├── tools/build_eagle_form.py        # monta a Forma Águia: capacete de águia colado em todos os quadros, vermelho → dourado, asas mecânicas dobradas nas costas e abertas no planar, chutes com garras e rastro dourado (perna articulada por RotSprite) e as penas-lâmina do tiro; reescreve eagle_form_frames.tres e feather_shot_frames.tres (`--sheet` gera a prévia)
├── tools/build_rhino_form.py         # monta a Forma Rinoceronte: capacete da PixelLab (reference/hero_rhino/base_raw_11) colado num corpo de brutamontes desenhado por código (ombreiras, peitoral, manoplas), todas as poses (movimento, tiro, investida, socos punch_1..3/punch_air com rastro laranja), a broca do tiro, o impacto e a onda do soco no chão; reescreve rhino_form_frames.tres e os frames dos efeitos (`--sheet` gera a prévia)
├── tools/gen_touch_sprites.py      # desenha por código os controles de toque (botões, ícones, direcional, pausa)
├── tools/run_tests.sh               # roda todos os testes (tests/test_*.tscn)
├── Godot_v4.6.1-stable_win64.exe/   # engine (pasta com o .exe)
├── my-hero-son/                     # projeto Godot
│   ├── project.godot                # main scene: ui/menus/title_screen.tscn (tela de título); tema global em gui/theme/custom
│   ├── addons/github_updater/       # plugin: Projeto > Ferramentas > "Atualizar do GitHub (Dev)" (baixa o zip da Dev e substitui os arquivos)
│   ├── autoload/
│   │   ├── event_bus.gd             # EventBus: Forma, vida do herói, chefe, mensagens da HUD
│   │   └── game_state.gd            # GameState: Formas, chefes vencidos, salas visitadas, checkpoint, chegada pendente e save JSON versionado em user://
│   ├── components/
│   │   ├── state.gd                 # State (base genérica)
│   │   ├── state_machine.gd         # StateMachine (o dono chama start/physics_update)
│   │   ├── health_component.gd      # vida, dano, invencibilidade, morte
│   │   ├── hitbox_component.gd      # causa dano (Area2D)
│   │   └── hurtbox_component.gd     # recebe dano e repassa ao HealthComponent; `shielded` = escudo (o golpe some e não faz dano, sinal `hit_blocked`)
│   │   └── knockback.gd             # Knockback: empurrão que desacelera (inimigos comuns: apply_knockback)
│   ├── resources/form_data.gd       # FormData
│   ├── resources/buster_data.gd     # BusterData: tiro do braço de uma Forma (cena do tiro, limite na tela, espera, carga, revoada na carga máxima)
│   ├── data/weapons/sonic_scream.tres   # grito sônico da Forma Morcego
│   ├── resources/sniper_data.gd     # SniperData: rifle de precisão de uma Forma (dano, velocidade, recarga, ângulo da mira, laser)
│   ├── data/weapons/giraffe_rifle.tres  # rifle da Forma Girafa
│   ├── data/weapons/claw_throw.tres     # garra arremessada da Forma Tigre
│   ├── data/weapons/eagle_feathers.tres  # penas-lâmina da Forma Águia (leque: `shot_count`/`shot_spread`)
│   ├── data/weapons/rhino_drill.tres  # broca giratória da Forma Rinoceronte (máx. 2 na tela, atravessa, quebra bloco rachado)
│   ├── resources/melee_attack_data.gd  # MeleeAttackData: um golpe da lâmina (tempo, dano, alcance, passo, animação, arco)
│   ├── data/attacks/                # slash_1, slash_2, slash_3 (combo no chão) e slash_air (giro no ar); claw_1..3 e claw_air (garras da Forma Tigre); wing_1..3 e wing_air (Asas-lâmina da Forma Morcego); neck_1..3 e neck_air (pescoço chicote da Forma Girafa); talon_1..3 e talon_air (garras dos pés da Forma Águia); punch_1..3, punch_air e punch_slam (socos da Forma Rinoceronte; punch_3 solta ondas pelo chão; punch_air = pancada no chão que emenda o punch_slam)
│   ├── assets/sprites/hero/hero_sheet_v2.png  # sprite sheet PixelLab v2 original (4×4 quadros de 64×64, olhando p/ direita)
│   ├── assets/sprites/hero/hero_sheet_v3.png  # v2 com armadura recolorida em grafite (não é mais usada no jogo; guardada como referência)
│   ├── assets/sprites/hero/hero_idle.png      # idle de respiração (2 quadros: pose base e corpo acima do quadril 1 px abaixo)
│   ├── assets/sprites/hero/hero_<anim>.png    # run (8), jump, fall, wall_jump, hurt (2 cada), dash e wall_slide (1 cada): API v2 + recolor
│   ├── assets/sprites/hero/hero_shoot*.png    # poses de tiro (braço vira canhão): shoot, shoot_air, shoot_run (8, 96 px), shoot_wall (96 px); hero_slash_1/2/3 (combo: corte descendo, corte subindo, estocada longa) e hero_slash_air (giro), quadros de 128×64
│   ├── assets/sprites/effects/      # shot_small/medium/large, muzzle_flash, hit_spark, slash_arc (+ _down, _up, _spin), scream_* (grito sônico), hero_bat, dust_land, dust_puff, wall_spark (gerados por tools/gen_effect_sprites.py), feather_small/medium/large (penas da Forma Águia), drill_small/medium/large, drill_flash, rhino_impact, rhino_wave, rhino_slam_impact, rhino_slam_wave (Forma Rinoceronte)
│   ├── assets/tilesets/city_tiles.png  # atlas 16x16 do piso (topo, recheio, plataforma de metal), usado pelo GreyboxLayout
│   ├── assets/tilesets/city_tileset.png + city_tileset.tres  # TileSet 16x16 da cidade: terrenos "Concreto"/"Metal" (modo lados, bordas automáticas no editor), colisão na camada 1 (gerados por tools/gen_level_sprites.py)
│   ├── assets/fonts/                # press_start_2p.ttf (título e botões) e silkscreen.ttf (textos pequenos), licença OFL (*_OFL.txt), sem anti-aliasing
│   ├── assets/sprites/turret/       # torre inimiga: turret_base (40x56), turret_barrel (2 quadros: normal e aceso), turret_shot
│   ├── assets/sprites/props/        # street_lamp, lamp_glow (luz somada), rubble, checkpoint e checkpoint_glow (farol do pai), car_wreck e shop_facade(_dark) (PixelLab escurecidos), sign_danger, sign_arrow, fence (repete na horizontal), barricade, puddle(_lit)
│   ├── assets/backgrounds/          # camadas de fundo (parallax): city_ruins_far/mid (cidade) e jungle_ruins_far/mid (selva: arranha-céus engolidos, lua verde)
│   ├── assets/tilesets/jungle_tileset.png + .tres, jungle_tiles.png  # TileSet 16x16 da selva (Concreto, Terra, Tronco, Galho de mão única) e atlas da arena
│   ├── assets/tilesets/tower_tileset.png + .tres  # TileSet 16x16 do prédio: terrenos Aço, Metal, Vidro (vigas com 12 px de colisão); linha 7 = paredes de fundo sem colisão (escritório, poço, duto, rodapé, janela)
│   ├── assets/backgrounds/tower_far.png, tower_mid.png  # cidade à noite vista do prédio
│   ├── assets/sprites/props/tower_*  # desk, plant, cabinet, server, duct, scaffold, elevator_door, stair_door, emblem, water_tank, antenna, hvac, railing, windsock, helipad_lights, stairs, cable, elevator_car, catwalk, helicopter; effects/wind_streak.png
│   ├── levels/props/wind_zone.gd/.tscn  # WindZone: vento em rajadas (`force`, `gust_time`, `calm_time`, `ramp_time`), empurra o herói por test_move
│   ├── assets/sprites/props/jungle_*  # vine, vine_tip, foliage_front, fern, roots, sign, car, mushrooms, firefly, canopy, tree
│   ├── levels/props/jungle_fireflies.tscn, jungle_arena_decor.tscn  # vaga-lumes (CPUParticles2D) e enfeites da arena do Tigre
│   ├── assets/sprites/hero_tiger/   # Miguel na Forma Tigre (capacete fechado prata/laranja, visor âmbar): idle, run (8), jump, fall, wall_jump, hurt (2 cada), dash, wall_slide; claw_1..3 e claw_air (garras, quadros 160×128); shoot, shoot_air, shoot_wall (2 quadros 96×64), shoot_run (8 quadros 96×64) e wall_climb (4 quadros 64×64)
│   ├── assets/sprites/hero_giraffe/ # Miguel na Forma Girafa (capacete creme com manchas, chifrinhos, óculos laranja): idle, run (8), jump, fall, wall_jump, hurt (2 cada), dash, wall_slide; periscope (7 quadros 64×128, pescoço esticando, gerado por tools/build_giraffe_neck.py); aim (corpo da pose de mira, sem o rifle) e rifle (faixa de 7 quadros 128×128: rifle + mão da frente girados de -45° a 45°), ambos de tools/build_giraffe_rifle.py; neck_1..3 e neck_air (pescoço chicote, quadros 192×160 com os pés na linha 112)
│   ├── assets/sprites/hero_bat/     # Miguel na Forma Morcego (meia máscara grafite com orelhas de morcego, visor e linhas vermelhas, boca de fora): idle, run (8), jump, fall, wall_jump, hurt (2 cada), dash, wall_slide, shoot (boca aberta); montados por tools/build_bat_form.py; wing_1..3 e wing_air (Asas-lâmina, quadros 128×128, de tools/build_wing_attack.py); todas as animações de movimento com as asas dobradas nas costas; swoop (rasante de asas abertas, 8 quadros 128×128)
│   ├── assets/sprites/hero_eagle/   # Miguel na Forma Águia (capacete branco fechado, bico laranja, olho azul, armadura grafite com dourado, asas grafite dobradas nas costas): idle, run (8), jump, fall, wall_jump, hurt (2 cada), dash, wall_slide, shoot, shoot_air, shoot_wall, shoot_run (8), glide (4 quadros 128, asas abertas), talon_1..3 e talon_air (quadros 128×128, pés na linha 95)
│   ├── assets/sprites/hero_rhino/   # Miguel na Forma Rinoceronte (capacete branco/grafite com chifre, visor laranja, silhueta de gorila como o chefe: peito em placas brancas, ombreira pequena, braços longos com manoplas grandes; ~1,22× o Miguel): idle, run (8), jump, fall, dash, charge (4), wall_slide, wall_jump, hurt, shoot, shoot_air, shoot_wall, shoot_run (8) em quadros de 96×112 (pés na linha 88); punch_1..3, punch_air e punch_slam em 128×128 (pés na linha 96)
│   ├── assets/sprites/tiger/        # chefe Tigre, quadros 160×160 (origem no meio da borda de baixo): idle (8, respiração e cauda), drop (7, cai sobre as 4 patas; ao contrário = stand_up), run (8), leap, stomp_rise (7), stomp_slam (3), recover (7; ao contrário = collapse), claw_windup, claw_strike, claw_recover; tiger_quake (onda, 4 quadros 40×48) e tiger_dust (6 quadros 64×32)
│   ├── assets/sprites/giraffe/      # chefe Girafa 128×128: giraffe_idle (6 quadros: respira, cauda, pescoço), giraffe_trot (12, cascos plantando), giraffe_crouch (2: corpo 2 e 4 px abaixo), giraffe_stomp (pata erguida), giraffe_aim (160×128, rifle no ombro), giraffe_leap (salto)
│   ├── assets/sprites/rhino/        # chefe Rinoceronte: rhino_idle, crouch, charge e run (quadros 160×128, brocas à frente), leap, drill (brocas cravadas em pistões, girando), dig (afunda no chão), emerge (sai do chão com as brocas para cima); rhino_rock (pedra com cristais azuis do minério raro), rhino_ore, rhino_crate (caixote de explosivos, enfeite)
│   ├── assets/sprites/mine_miner/   # minerador robô (mine_miner, brilho, pedra mine_ore e estouro); mine_digger/ escavadeira monstro (+ brilho)
│   ├── assets/tilesets/mine_tileset.png + .tres  # TileSet 16x16 da mina (rocha, tábua de mão única); fundo em assets/backgrounds/mine_far/mid; props mine_*
│   ├── assets/tilesets/airbase_tileset.png + .tres  # TileSet 16x16 da base aérea: terreno Pista, Passarela de mão única (8 px), linha 5 = paredes de fundo do hangar sem colisão; fundo assets/backgrounds/airbase_far/mid (PixelLab); props airbase_* (fence, booth, barrier, container, barrels, floodlight, edge_lights, sign, radar, mast, hangar_lamp, chain, hook, hazard, plane, airship)
│   ├── assets/sprites/patrol_drone/  # drone de patrulha (4 quadros 32×20: normal e olho aceso)
│   ├── assets/sprites/eagle/        # chefe Águia (quadros 136×136, origem no tronco): eagle_hover (8), eagle_hover_lean (16), eagle_wings_up (4; ao contrário = wings_settle), eagle_strike (mergulho), eagle_stuck (2, cravada no chão), eagle_beat (4, batida forte), eagle_feather (pena-lâmina 16×6); fundo da arena em assets/backgrounds/eagle_arena_sky.png (por código)
│   ├── assets/sprites/bat/          # chefe Morcego (robô-morcego fêmea): reduzidos de reference/bosses/bat/full/ (quadros 110×120): bat_hover (6 quadros, asas batendo), bat_hover_lean (12: 6 inclinados p/ frente + 6 p/ trás), bat_dive (mergulho), bat_arrive (9 quadros: freia e abre as asas; ao contrário = tuck), bat_landed (agachada, quadro 110×180 com os pés na linha 90), bat_scream (grito, asas bem abertas), bat_scream_windup (6), bat_takeoff (9 quadros 110×204, agachada → em pé; ao contrário = pouso)
│   ├── assets/sprites/ui/touch/     # touch_button(_lit), touch_icons (faixa 20×20: pulo, dash, tiro, golpe, especial, Forma, pausa), touch_pause(_lit), touch_dpad, touch_dpad_arm_lit, touch_dpad_knob
│   ├── assets/sprites/jungle_spitter/  # jungle_spitter (4 quadros 64×64: fechada, meio, aberta, cuspindo), jungle_spitter_seed (2 quadros 12×12), jungle_spitter_burst (5 quadros 32×32), jungle_spitter_glow (brilho somado)
│   ├── assets/sprites/jungle_mother/  # Planta-mãe 128×128: jungle_mother (5 quadros: fechada, fechada respirando, ataque, aberta, aberta respirando), jungle_mother_glow, mother_vine(_tip), mother_vine_wall, mother_warning
│   ├── assets/sprites/soldier_walker/  # soldado robô 64×64: soldier_walker_walk (6 quadros)
│   ├── data/forms/base_form.tres    # Forma base (valores de física ajustáveis)
│   ├── data/forms/base_frames.tres  # SpriteFrames da Forma base (idle, run, jump, fall, dash, wall_slide)
│   ├── data/forms/bat_form.tres     # Forma Morcego (grito sônico, revoada de morceguinhos, rasante, 2 dashes no ar, echo)
│   ├── data/forms/bat_frames.tres   # SpriteFrames da Forma Morcego (movimentos + `shoot` de boca aberta)
│   ├── data/forms/tiger_form.tres   # Forma Tigre (20×54, sem dash aéreo, garra arremessada, escalada `wall_climb`)
│   ├── data/forms/giraffe_form.tres # Forma Girafa (pulo alto, rifle de precisão, periscópio, long_shot)
│   ├── data/forms/eagle_form.tres   # Forma Águia (planar, penas-lâmina, garras dos pés, 1 dash no ar); SpriteFrames em eagle_form_frames.tres (nome diferente do eagle_frames da chefe)
│   ├── data/forms/rhino_form.tres   # Forma Rinoceronte (brutamontes 22×60, lenta, pulo baixo, sem dash no ar, broca, socos, investida, tags break_blocks e heavy); SpriteFrames em rhino_form_frames.tres
│   ├── data/forms/giraffe_frames.tres # SpriteFrames da Forma Girafa (movimentos, periscópio e `aim`: corpo segurando o rifle; o rifle é uma peça à parte)
│   ├── data/forms/tiger_frames.tres # SpriteFrames da Forma Tigre (movimentos + garras; tiro ainda sem pose própria)
│   ├── entities/player/
│   │   ├── player.gd / player.tscn  # Player (sprite se a Forma tiver arte, senão retângulo greybox)
│   │   ├── form_component.gd        # FormComponent: Formas liberadas, ciclo C/Q, checagem de espaço
│   │   ├── buster_component.gd      # tiro do braço (normal, limite 3 na tela; carregado em 2 níveis); se a boca do canhão estiver dentro de uma parede, o tiro nasce encostado nela
│   │   ├── input_defaults.gd        # cria ações de input que faltarem (shoot, melee, special, pause) num project.godot antigo; usado com preload
│   │   ├── sniper_component.gd      # rifle de precisão (Forma com FormData.sniper): segura = mira laser, solta = tiro que atravessa; desenha o rifle girado na mão
│   │   ├── rifle_materialize.gdshader  # rifle se materializando a partir da mão (borda de energia)
│   │   ├── periscope_component.gd   # pescoço periscópio: segura especial = câmera desliza (FormData.periscope_distance)
│   │   ├── melee_component.gd       # golpes da lâmina: combo de 3 no chão (para e dá um passinho) e giro no ar
│   │   ├── player_camera.gd         # PlayerCamera: olha à frente, folga vertical, tremor (EventBus.screen_shake_requested); mexe só na position
│   │   ├── movement_fx_component.gd # poeira, faíscas no wall-slide e rastro do dash/rasante
│   │   └── states/                  # player_state.gd + idle, run, jump, fall, dash, wall_slide, wall_jump, hurt, swoop (rasante), wall_climb (escalada + subida na borda), glide (planar), charge (investida com o chifre)
│   ├── entities/projectiles/        # projectile.gd (impact_scene opcional), buster_shot.tscn + buster_shot_frames.tres, shockwave.tscn, sniper_shot.tscn (rifle da Girafa), sonic_wave.tscn (onda do Morcego: atravessa paredes), giraffe_shot.tscn (tiro mirado em diagonal: `aim_direction`), scream_shot.* (grito sônico que cresce), hero_bat.* (morceguinho da revoada do Miguel: vai atrás do inimigo mais perto), claw_shot.* (garra arremessada do Tigre; X carregado que atravessa), feather_shot.* (pena-lâmina da Forma Águia), drill_shot.* (broca da Forma Rinoceronte; quebra bloco rachado), rhino_wave.tscn (onda do soco no chão, usa tiger_quake.gd), rhino_slam_wave.* (onda maior da pancada no chão)
│   ├── entities/effects/            # explosion.* (círculos), one_shot_effect.gd (OneShotEffect: toca uma vez e some), muzzle_flash, hit_spark, slash_arc(_down, _up, _spin), claw_swipe_(down, up, x, spin) (riscos âmbar das garras), dust_land, dust_puff, wall_spark, claw_spark, claw_flash (OneShotEffect), afterimage.gd/.gdshader (rastro na cor FormData.trail_color), rhino_impact, rhino_slam_impact.* (clarão e rachaduras da pancada no chão), drill_flash
│   ├── entities/enemies/mini_bat/   # morceguinho do enxame do Morcego: persegue o herói, 1 de vida, estoura ao encostar
│   ├── entities/enemies/turret/     # torre: gira o cano (passos de 22,5°) para o herói perto e à vista, acende e atira (turret_shot); 5 de vida
│   ├── entities/enemies/jungle_spitter/  # planta cuspidora: jungle_spitter.gd/.tscn (JungleSpitter), spitter_seed.gd/.tscn (SpitterSeed: semente-granada em arco), spitter_burst.tscn
│   ├── entities/enemies/soldier_walker/  # soldado andador: anda, vira na borda/parede, dano por contato, 3 de vida
│   ├── entities/bosses/boss.gd      # Boss: base comum dos chefes (vida, alvo, fúria, HUD, vitória, avisos, tremor, derrota com explosões); a BossArena usa só ela
│   ├── entities/bosses/effects/boss_glint.gd  # BossGlint: estrelinha de aviso de ataque desenhada por código
│   ├── entities/bosses/giraffe/     # boss_giraffe.gd/.tscn, giraffe_frames.tres (sprite) + states/ (intro, idle, snipe, stomp, trot, perch, descend, dead)
│   ├── entities/bosses/bat/         # boss_bat.gd/.tscn, bat_frames.tres (sprite: hover, hover_lean_fwd/back, dive, tuck, arrive, landed, land, takeoff, scream, scream_windup/recover) + states/ (intro, hover, sonic, dive, landed, swarm, dead)
│   ├── entities/bosses/jungle_mother/  # boss_jungle_mother.gd/.tscn (subchefe da Selva), mother_vine_sweep.* (cipó rasteiro), mother_vine_drop.* (cipó do alto com marca) + states/ (intro, idle, sweep, drop, seeds, summon, open, dead)
│   ├── entities/bosses/tiger/       # boss_tiger.gd/.tscn, tiger_frames.tres (sprite), tiger_quake.* (TigerQuake, onda do pisão), tiger_dust.tscn + states/ (intro, idle, stomp, dash, pounce, claw, stunned, dead)
│   ├── entities/bosses/rhino/       # boss_rhino.gd/.tscn, rhino_frames.tres, rhino_rock.* (RhinoRock: pedra do teto com marca, vira obstáculo e a investida arrebenta) + states/ (intro, idle, charge, stunned, leap, rocks, burrow (cavar), dead)
│   ├── entities/bosses/eagle/       # boss_eagle.gd/.tscn (BossEagle), eagle_frames.tres, eagle_feather.* (EagleFeather: pena que finca no cenário) + states/ (intro, hover, talon_dive, feathers, gale, dead)
│   ├── entities/enemies/mine_miner/  # MineMiner: joga pedra em arco (mine_ore), 3 de vida; entities/enemies/mine_digger/ MineDigger: mordida com aviso, 10 de vida
│   ├── levels/props/mine_elevator.*  # MineElevator: plataforma de carga que sobe e desce
│   ├── entities/enemies/patrol_drone/  # PatrolDrone: patrulha voando, aviso âmbar, mergulho em linha reta no herói e volta; 3 de vida
│   ├── levels/
│   │   ├── greybox_layout.gd        # GreyboxLayout: blocos sólidos a partir de Array[Rect2] (opção one_way; `tile_texture` pinta com tiles 16x16)
│   │   ├── room.gd                  # Room: põe o herói na entrada da chegada, prende a câmera (`camera_limits`), marca a visita; morrer volta ao checkpoint
│   │   ├── room_entry.gd            # RoomEntry: ponto de entrada nomeado (pés do herói, lado, borda, checkpoint)
│   │   ├── room_arrival.gd          # RoomArrival: Forma, vida e movimento levados para a sala nova
│   │   ├── room_transition.gd/.tscn # RoomTransition: fade com o jogo pausado, sobrevive à troca de cena
│   │   ├── subboss_encounter.gd     # SubbossEncounter: luta de subchefe numa sala comum (área que liga a luta, paredes, câmera, marca no GameState na vitória)
│   │   ├── boss_arena.gd            # BossArena (herda de Room): câmera da luta; morrer recomeça na entrada da arena; portas abrem na vitória
│   │   ├── props/breakable_block.*  # bloco rachado: quebra com dash + tag de habilidade (break_blocks)
│   │   ├── props/vine_gate.*        # VineGate: parede de cipós que brota/afunda (colisão world) e fecha saídas durante uma luta
│   │   ├── props/smooth_wall.*      # SmoothWall: parede lisa; ninguém desliza nem dá wall-jump nela, só a escalada (`wall_climb`) sobe
│   │   ├── props/street_lamp.tscn   # poste de luz com brilho (enfeite)
│   │   ├── props/scene_door.*       # SceneDoor: saída (porta ou borda) para `target_scene` + `target_entry` (`active`; a BossArena liga as portas na vitória)
│   │   ├── props/checkpoint.*       # Checkpoint: farol do pai, acende, avisa na HUD e grava
│   │   ├── props/health_capsule.*   # HealthCapsule: recompensa de segredo, vida máxima +`health_bonus`, coletada uma vez (`GameState.collect_capsule`)
│   │   └── rooms/                   # room_city_01 (fase de entrada: TileMapLayer `Ground` com chão em y = 352, 3200 px, fachadas no Parallax2D `NearBuildings`, soldados, torres, porta para a 02), room_city_02 (avenida das torres), room_city_03 (poço do prédio rachado, farol `climb`, chaminé lisa do segredo), room_city_04 (telhados, cratera com saída por baixo), room_city_05 (passagem subterrânea), room_city_06 (prédio da arena, farol `top`, porta para a selva), room_jungle_01 (avenida engolida, árvore gigante), room_jungle_02 (prédio tomado, subida, farol `hollow`), room_jungle_03 (copas), room_jungle_04 (clareira da Planta-mãe, farol `clearing`, saliência lisa), room_jungle_05 (portão da selva, farol `gate`, porta do Tigre), room_tower_01 (térreo invadido, porta do Tigre), room_tower_02 (escritórios), room_tower_03 (poço do elevador, farol `shaft`), room_tower_04 (andaimes, vento, chapa lisa e cápsula), room_tower_05 (escada de serviço, farol `roof`, porta da cobertura), room_city_secret (cápsula), room_test_01 (movimento), room_boss_tiger (arena do Tigre, fundo e piso da selva), room_boss_giraffe (cobertura: heliponto, caixa d'água, antena), room_boss_bat, room_mine_01 (boca da mina) a room_mine_05 (depósito, farol `depot`; 03 tem o farol `lift`), room_boss_rhino (arena da mina, porta para a mina), room_airbase_01 (portão da base) a room_airbase_05 (doca dos dirigíveis, farol `dock`, porta da Águia; 03 hangar com o farol `hangar` e o segredo), room_boss_eagle (arena da Águia na pista da base aérea, porta para a 05)
│   ├── ui/hud/                      # hud.gd/.tscn, segment_bar.gd (barras de vida), aviso de controles em teclas desenhadas (some sozinho), o menu de pausa e os controles de toque
│   ├── ui/menus/                    # menu_list.gd (MenuList: botões por teclado, controle, mouse e toque), title_screen.* (TitleScreen), pause_menu.* (PauseMenu, instanciado pela HUD)
│   ├── ui/touch/                    # touch_controls.* (TouchControls: na HUD, aparece no 1º toque, multitoque), touch_dpad.gd (TouchDpad: d-pad que segue o polegar), touch_button.gd (TouchButton)
│   ├── ui/theme/game_theme.tres     # tema global (fonte pixel, botões com faixa vermelha no foco)
│   ├── tests/test_boss_tiger.*      # teste automático do protótipo do Tigre
│   ├── tests/test_boss_giraffe.*    # teste automático da Girafa (mira, desvio, pisão, trote, rajada, vitória)
│   ├── tests/test_giraffe_form.*    # teste automático da Forma Girafa (pulo, mira, tiro que atravessa, recarga, periscópio)
│   ├── tests/test_tiger_form.*      # tiro e escalada da Forma Tigre (garra arremessada, X que atravessa, sobe/desce/borda, parede lisa)
│   ├── tests/test_tiger_melee.*     # garras da Forma Tigre (poses, dano, ritmo, alcance, troca de Forma cancela, giro no ar)
│   ├── tests/test_bat_melee.*       # Asas-lâmina da Forma Morcego (poses, dano, giro atrás, giro no ar, troca de Forma cancela, rasante)
│   ├── tests/test_giraffe_melee.*   # pescoço chicote da Girafa (combo, dano, alcance maior que a lâmina, troca de Forma cancela, giro no ar)
│   ├── tests/test_bat_form.*        # teste automático da Forma Morcego (grito, espera, limite, revoada)
│   ├── tests/test_boss_bat.*        # teste automático do Morcego (pairar, ondas, rasante, pouso, degrau, enxame, vitória)
│   ├── tests/test_boss_rhino.*      # teste automático do Rinoceronte (investida bate na parede e fica tonto, salto com ondas, pedras na marca, cavar por baixo da terra e desviar, furioso, vitória)
│   ├── tests/test_boss_eagle.*      # Águia (mergulho que crava e janela, leque de penas e o vão, ventania que empurra + penas, degrau x chão, furiosa, vitória)
│   ├── tests/test_eagle_form.*      # Forma Águia (planar só com a tag, soltar volta a cair, vão que só ela atravessa, penas, leque carregado que atravessa, poses, asas nas costas)
│   ├── tests/test_eagle_melee.*     # garras dos pés da Águia (combo, dano, ritmo, troca de Forma cancela, mergulho que acerta embaixo e quica)
│   ├── tests/test_rhino_form.*      # Forma Rinoceronte (tamanho, física, troca negada, broca que atravessa e quebra bloco, investida que empurra/para na parede, vento não empurra, cofres da mina abrem)
│   ├── tests/test_rhino_melee.*     # socos da Forma Rinoceronte (poses, dano, ritmo, ondas para os dois lados, troca de Forma cancela, pisão no ar)
│   ├── tests/test_mine_area.*       # mina: ligações (cidade 05 → 01–05 → Rinoceronte e volta), entradas, faróis, inimigos no chão, elevador, cofres
│   ├── tests/test_mine_enemies.*    # minerador e escavadeira
│   ├── tests/test_airbase_area.*    # base aérea: ligações (cidade 04 → 01–05 → Águia e volta), entradas, faróis, inimigos no chão, vento, subida do Tigre, robô ida e volta
│   ├── tests/test_patrol_drone.*    # drone de patrulha (patrulha, parede bloqueia, aviso, desvio, mergulho, volta, espera, morte)
│   ├── tests/test_turret.*          # teste automático da torre (gira, avisa, atira, parede no meio, limite da mira, explode)
│   ├── tests/test_movement.*        # teste automático de pulo, dash, coyote, buffer, parede, tolerâncias, câmera, tremor, hit-stop e efeitos
│   ├── tests/test_room_city.*       # fase de entrada (TileMap, inimigos no chão, porta, câmera)
│   ├── tests/test_touch_controls.*  # controles de toque (direcional, multitoque, carga, deslizar, pausa, esconder)
│   ├── tests/test_rooms.*           # portas, entradas, fade, checkpoint, morte, arena, borda e save
│   ├── tests/test_jungle_area.*     # selva: ligações, entradas, inimigos no chão, faróis, clareira plana, galho de mão única, saliência só da Tigre, robô ida e volta
│   ├── tests/test_jungle_mother.*   # Planta-mãe (escudo, abre depois do ataque, cipó rasteiro x pulo, cipós caem na marca, sementes, cuspidoras com limite, vitória abre e grava, volta sem luta)
│   ├── tests/test_jungle_spitter.*  # planta cuspidora (escudo fechada, aviso, arco perto do herói, estouro, morte, sem visão)
│   ├── tests/test_tower_area.*      # arranha-céu: ligações (incl. Tigre → 01), entradas, inimigos no chão, faróis, vento só na rajada, geometria da cobertura, robô ida e volta, chapa lisa só da Tigre
│   ├── tests/test_tiger_area.*      # área do Tigre: ligações, entradas, faróis, parede rachada, cápsula, rotas de robô ida e volta
│   ├── tests/test_menus.*           # tela de título e pausa
│   ├── tests/test_enemy_walker.*    # teste automático do soldado andador
│   └── tests/test_hero_attacks.*    # teste automático das poses e efeitos de tiro e golpe
└── reference/                       # arte de referência (fora do projeto Godot para ele ficar leve no Xogot gratuito)
    ├── hero/                    # pixel arts do autor (hero_pixelart_*), conceitos, hero_palette.png, PIXELLAB_PROMPTS.md
    │   ├── attack_bodies/       # corpos dos golpes sem lâmina + mão/ângulo do antebraço (fonte do build_blade_attack.py)
    │   └── flip_bodies/         # corpos encolhidos do mortal (tuck_1, tuck_3) e gen_flip.py (fonte do build_blade_flip.py)
    ├── backgrounds/<fundo>/     # camadas cruas da PixelLab (far_raw, mid_raw), fonte do process_background.py
    ├── hero_giraffe/            # pose base da Forma Girafa (base_raw = saída da PixelLab; base = óculos laranja por código), folhas enviadas/recebidas e neck_attack/ (poses do corpo do pescoço chicote)
    ├── hero_bat/                # pose base da Forma Morcego (base_raw = PixelLab; base = vermelho + boca por código), folhas enviadas/recebidas wing_bodies/ (poses do corpo das Asas-lâmina e glide_raw, corpo de planador do rasante) e no_wings/ (quadros de movimento sem asas, fonte do build_bat_wings_folded.py)
    ├── hero_tiger/              # pose base da Forma Tigre, folhas enviadas/recebidas da PixelLab claw_bodies/ (poses-chave das garras + tweens/ com os quadros do meio) e shoot_bodies/ (poses da PixelLab do tiro e da escalada)
    ├── hero_eagle/              # pose base da Forma Águia (base_src → base_raw_7 da PixelLab → base fechada por código), folhas enviadas/recebidas (run, moves, actions) e gen_eagle_form.py
    ├── hero_rhino/              # fontes da PixelLab da Forma Rinoceronte (base_raw_11 = capacete usado; as outras descartadas) e gen_rhino_form.py
    ├── rival/                   # menino meio ciborgue
    ├── bosses/bat/full/         # folhas da chefe Morcego no tamanho cheio (176 px), fonte da redução
    ├── bosses/<animal>/         # 19 temas: bat, bee, butterfly, capybara, cobra, eagle, fish, fox,
    │                            #   giraffe, lion, mantis, mermaid, polar_bear, rat, rhino,
    │                            #   samurai_pig, spider, tiger, wolf
    ├── backgrounds/tower/       # far_raw, mid_raw e gen_tower_art.py (fundo do arranha-céu); props/tower/helicopter_raw
    ├── backgrounds/airbase/, props/airbase/  # fontes da PixelLab da base aérea (far_raw, mid_raw, gen_airbase_art.py; plane_raw, airship_raw)
    ├── bosses/eagle/gen/        # fontes da PixelLab da Águia (prep_concept.py recorta o conceito 1, gen_eagle.py gera base e animações) + base.png
    ├── bosses/jungle_mother/    # fontes cruas da PixelLab da Planta-mãe + gen_mother.py
    ├── enemies/jungle_spitter/  # fontes da PixelLab da planta cuspidora (closed_raw, open_raw) e gen_spitter.py
    ├── enemies/soldier_robots/  # soldados robôs (inimigos comuns)
    ├── allies/dogs/             # cachorros (possíveis aliados/ajudantes)
    └── legacy_prototype/        # primeiro teste: node_2d.tscn, new_script.gd, sprite sheet antiga
```
A classificação das artes de conceito por pasta é uma sugestão inicial; mover à vontade.

### 3.2 Estrutura alvo (dentro de `my-hero-son/`)
```
autoload/          event_bus.gd, game_state.gd
components/        health_component.gd, hitbox_component.gd, hurtbox_component.gd, state_machine.gd, state.gd
entities/
  player/          player.tscn, player.gd, form_component.gd, states/
  enemies/<nome>/
  bosses/<nome>/
resources/         form_data.gd (classes de Resource customizadas)
data/forms/        base_form.tres, tiger_form.tres...
levels/
  rooms/           room_<area>_<nn>.tscn
  tilesets/
ui/                hud/, menus/, map/
assets/
  sprites/<personagem>/  tilesets/  audio/sfx/  audio/music/  fonts/
(fora de my-hero-son/: ../reference/<personagem>/, arte conceitual não usada no jogo)
```
**Atualize a seção 3.1 sempre que criar, mover ou remover pastas.**

---

## 4. Regras de trabalho para o Claude

O dono tem pouco tempo. O Claude trabalha de forma **autônoma** pelo `ROADMAP.md` e só para quando precisa de uma decisão que é do dono.

1. **Fluxo autônomo:**
   - Pegue a próxima tarefa `[ ]` do `ROADMAP.md` (pule as bloqueadas, como 🎨 sem arte, usando placeholder).
   - Implemente direto na `Dev`, em commits pequenos, valide (item 4), marque `[x]` e registre na tabela "Registro de entregas" o que o dono deve testar.
   - Siga para a próxima tarefa sem esperar, se o dono pediu para continuar o roteiro.
2. **Quando parar e perguntar** (só nesses casos):
   - Decisão de **design ou história** que não está no `GAME_BRIEF.md` (nomes, novos chefes, mudar mecânica central).
   - **Mudança estrutural grande** (trocar arquitetura, renomear pastas inteiras, apagar trabalho existente).
   - Algo que **contradiz** o `GAME_BRIEF.md` ou este arquivo.
   - Na dúvida pequena, escolha o padrão mais simples, siga e **anote a decisão** na seção 5.
3. **Arquivos `.tscn`, `.tres` e `project.godot`:**
   - Pode criar e editar cenas e resources em texto, com cuidado de manter o formato do Godot.
   - Nunca inventar `uid://`. Em `ext_resource`, referenciar por `path` e deixar o Godot gerar o UID ao abrir.
   - Nunca editar nada dentro de `.godot/` (é cache).
   - Ao mudar o `project.godot`, dizer no resumo o que mudou.
4. **Definição de pronto** (vale para toda tarefa):
   - O projeto importa sem erro: `godot --headless --path my-hero-son --import` (no Windows: `"Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe"`; na nuvem: ver seção 5).
   - O jogo roda alguns segundos sem erro (`--headless --quit-after 120`).
   - Quando der, há **teste automático** (cena de teste headless) que confere o comportamento.
   - Quando for visual, uma imagem do jogo foi conferida (`--write-movie`).
   - O `ROADMAP.md` foi atualizado e o `CLAUDE.md` também, se a estrutura ou uma decisão mudou.
   - Se algo não pôde ser validado, dizer claramente.
5. **Incremental e jogável:** placeholder (retângulos) primeiro, arte depois. O jogo deve continuar jogável a cada commit.
6. **Sensação de jogo é do dono:** ajuste fino de pulo, dash, tiro e dificuldade fica marcado com 🎮 no roteiro. O Claude implementa com valores razoáveis e expostos em `@export`/`FormData`, e lista o que testar.
7. **Explicar de forma didática:** ao entregar, resumir em poucas linhas o que foi feito, por quê e o que testar.
8. **Manter os documentos vivos:** decisões novas na seção 5, estrutura de pastas na seção 3.1, progresso no `ROADMAP.md`.

---

## 5. Decisões tomadas
- Git: repositório `paulomiguelmg/MyHeroSon` no GitHub. O trabalho do dia a dia vai para a branch **`Dev`** (com D maiúsculo, como está no GitHub); a **`main`** só recebe a versão fechada, quando o dono pedir explicitamente. Nunca enviar nem fazer merge para `main` sem esse pedido.
- Resolução 640×360, janela padrão 1280×720, escala inteira, filtro Nearest (já configurado no `project.godot`). Mudou de 480×270 em dez/2026 (o dono pediu "zoom out"; zoom na câmera deixaria os pixels irregulares, por isso a resolução inteira mudou). Salas de chefe: a área da luta tem pelo menos 640×360 (`fight_camera_limits`; o teto das arenas fica em y = -90). Os fundos se repetem na horizontal e acima deles fica a cor do topo do céu. Com a câmera puxando (`camera_boss_pull`), a `BossArena` limita o deslocamento para a tela não passar das paredes. A HUD usa âncoras (barra e nome do chefe presos à borda direita, mensagem no centro), então funciona em qualquer resolução. Mudanças no `project.godot` só valem depois de reabrir o projeto no editor/Xogot.
- Input: setas/WASD mover, Z/Espaço pular, X/Shift dash; controle: A pula, B/RB dash. (Tiro, golpe e pausa: definidos na tarefa 1.1 do roteiro.)
- Sprites do herói: canvas 64×64 (PixelLab), personagem ~60 px de altura, pés na última linha do quadro. Colisão da Forma base 16×48. Física e sala de teste foram escaladas 1,5× em relação ao greybox inicial (mesmo "tempo" de pulo/dash).
- Troca de Forma: `FormComponent.cycle()` testa o espaço com `intersect_shape` (pés fixos, 1 px de folga do chão); se não couber, tenta empurrar para os lados; senão nega (sinal `form_change_denied`, Player pisca vermelho). Trocar de Forma nunca recarrega o dash aéreo. Input: C/E/botão Y = próxima, Q/LB = anterior.
- Testes automáticos: scripts com `extends SceneTree` (`--script`) **não** enxergam autoloads como `EventBus`. Rodar testes como cena dentro do projeto (`godot --headless --path my-hero-son res://tests/x.tscn`).
- Validação na nuvem (sessões no tablet): usar o ambiente de nuvem **MyHeroSon**, cujo script de setup instala o Godot 4.6.1 em `/opt/godot` com o comando `godot` no PATH. Se `godot` não existir (outro ambiente), baixar o zip Linux da release 4.6.1 no GitHub. Validar com `godot --headless --path my-hero-son --import`. Para ver uma imagem do jogo: `xvfb-run` com `--rendering-method gl_compatibility --write-movie`.
- Versão web (para jogar no navegador do tablet): preset `Web` em `my-hero-son/export_presets.cfg` (sem threads, não precisa de cabeçalhos especiais no servidor). Exportar com `--headless --path my-hero-son --export-release "Web" ../build/web/index.html`; a pasta `build/` não vai para o git. O zip da pasta é enviado ao itch.io como projeto HTML em rascunho (privado).
- Testar no iPad (Xogot): o Xogot gratuito só **clona** o repositório (pega a branch padrão do GitHub) e não atualiza sozinho. Para testar uma versão nova: no editor do Xogot, **Projeto > Ferramentas > Atualizar do GitHub (Dev)** (plugin `addons/github_updater`, ativado no `project.godot`). Ele baixa o zip da `Dev` (repo público, sem senha), escreve só o que mudou (pula `.godot/` e `reference/`) e lista arquivos que sumiram do GitHub. Alternativas: abrir a cena `addons/github_updater/update_button.tscn` e apertar o botão "Atualizar do GitHub (Dev)" no Inspetor; ou abrir `run_update.gd` e Arquivo > Executar. O plugin usa `preload` (não `class_name`) para funcionar na primeira abertura de um clone. Se nada disso funcionar, apagar e clonar de novo.
- Protótipo do chefe Tigre (dez/2026): a cena principal era `room_boss_tiger.tscn` (hoje é a tela de título). Teclas: J/V tiro (segurar carrega), K/F golpe, L/G especial (ação criada, sem uso ainda), Esc/P pausa (ação criada, sem menu ainda). No controle: X tiro, RT golpe, LT especial, Start pausa.
- Testes automáticos: `bash tools/run_tests.sh` roda todas as cenas `tests/test_*.tscn` (cada uma imprime PASSOU/FALHOU e sai com código 1 se falhar). Rodar antes de cada commit. Os valores esperados do teste de movimento vêm da `FormData`, então ajustes de física não quebram o teste.
- Bloco quebrável: quebra se o herói tem a tag e está em dash ou acabou de sair dele (0,1 s de tolerância, `is_dash_impact()`).
- Sprite do Tigre (dez/2026): pose A gerada pela API a partir de `reference/bosses/tiger/` com a paleta `tiger_palette.png`. Idle = pose base + corpo acima do quadril (linha 72) descido 1 px. As poses antigas (`crouch`, `charge`, `cannon_high`) foram substituídas pela arte sem canhão (ver "Tigre sem canhão").
- Renderizador: *Compatibility* (gl_compatibility) no PC e no mobile, o mesmo do navegador e do iPad (dez/2026).
- Ataques do Miguel (dez/2026): o braço vira canhão ao atirar, energia vermelha (carga: vermelho → laranja → branco), golpe com lâmina de energia. Golpe em 3 tempos (`MeleeComponent`): preparação (`startup_time`), corte com dano enquanto o arco grande de 128×128 varre do alto até a frente e a estocada estica a lâmina (~60 px, `active_time`) e volta à pose normal (só visual). O Player mostra a pose de ataque por cima do estado (`SHOOT_ANIMATIONS`, `slash`) por `shoot_pose_time`/`slash_pose_time`. A boca do canhão de cada pose fica em `FormData.muzzle_offsets` (animação → posição). Poses de tiro com o canhão longo usam quadros de 96×64 (centralizados, os pés não mudam). A `shoot_run` foi montada: tronco da pose de tiro + pernas da corrida (sem gastar geração).
- Combo da lâmina (dez/2026): no chão, 3 golpes (corte descendo, corte subindo, estocada final com mais dano); apertar de novo depois do corte encadeia (aperto guardado por 0,2 s), e depois de cada golpe ainda há `combo_window` para continuar. Cada golpe no chão para o Miguel e dá um passinho à frente que desacelera até zero e aproveita o embalo de quem vem correndo (o Player aplica `MeleeComponent.get_ground_velocity()` nos estados Idle/Run). Depois do corte, o fim do golpe é cancelável: direção nova, pulo, dash ou tiro soltam o Miguel na hora (o combo continua valendo). Os golpes 1 e 2 passam por uma pose intermediária (lâmina reta à frente) para não pular de pose. No ar, um giro de 360° sem travar o movimento. Pular, dar dash ou tomar dano cancela. Os dados de cada golpe ficam em `data/attacks/*.tres` (`MeleeAttackData`).
- Golpes com lâmina desenhada por código (dez/2026, começando pelo golpe 1): a PixelLab gera só as poses do corpo (pulso firme, lâmina na linha do antebraço); `tools/build_blade_attack.py` tira a lâmina gerada, mede mão e ângulo do antebraço e redesenha a lâmina na linha do antebraço e um rastro curvo que segue a ponta (sem arco separado). Arco limpo (`ARC_RADIUS`): o comprimento da lâmina de cada quadro se ajusta para a ponta cair num círculo em volta do ombro, e nada passa do chão (`GROUND_Y`). O golpe 1 vai do alto, pela frente, até atrás da perna de trás. Regra de animação: **o arco vem do ombro e do tronco, nunca do pulso**. Quadros de 128×128 (32 px de folga em cima e embaixo; os pés não mudam).
- Fundo da área do Tigre (dez/2026): **cidade à noite em ruínas**. Duas camadas da PixelLab (`generate-image-pixflux`) ajustadas por `tools/process_background.py` (2x, neblina azul, sem vermelho forte para não brigar com o Miguel) e postas na sala com `Parallax2D`: céu e prédios ao longe com `scroll_scale` 0,15 e ruínas perto com 0,4. A largura de cada camada precisa cobrir 640 + (largura da câmera percorrida × scroll_scale). O greybox da arena ficou concreto azul-escuro até o tileset. Na `room_test_01` (sala grande) as camadas se repetem na horizontal (`repeat_size` = largura da imagem, `repeat_times` 3) e acima da cidade o fundo é a cor do topo do céu.
- Forma Tigre visual (dez/2026): o Miguel continua reconhecível, com **capacete fechado estilo tokusatsu** (prata e laranja, linha âmbar no visor, orelhinhas de tigre) e armadura grafite com listras laranja. Sem cabeça de tigre. Truque barato para animar Formas: montar uma folha com a pose base pronta no 1º quadro + quadros do Miguel e pedir ao `edit-image-pixen` para repintar todos (1 geração para até ~11 quadros); depois alinhar os pés com os quadros originais. `generate-image-v2` devolve 16 opções e custa **10 gerações**: evitar.
- Garras laser da Forma Tigre **refeitas** (dez/2026, o dono achou as garras curtas e o combo estranho e rápido): combo de **3 golpes** (garra descendo; a mesma garra subindo, com os quadros do golpe 1 ao contrário; corte em X com avanço; dano 2/2/4) e cambalhota no ar. Garras de 26 px em todos os quadros e rastro de 3 riscos que segue as pontas em volta do ombro, sem passar do chão, tudo por código. Tempos 0,5/0,5/0,6 s a 20 fps (combo emendado ~1,2 s, como o pescoço da Girafa). O golpe da mão esquerda saiu porque a PixelLab virava o corpo para a câmera. A área de dano segue as garras (`hitbox_path`); os `claw_swipe_*` não são mais usados pelo herói (o `claw_swipe_down` continua no chefe Tigre). O texto abaixo é a versão original (4 golpes), mantido pelas regras que continuam valendo.
- Garras laser da Forma Tigre, versão original (dez/2026): no lugar da lâmina, **fúria alternada com as duas mãos, como um animal**: direita descendo, esquerda descendo, direita subindo e corte em X com as duas garras (3 de dano, passo longo) + giro no ar. Mais rápidas e com menos alcance que a lâmina; energia âmbar. Cada Forma pode trocar os golpes por dados: `FormData.melee_combo` e `melee_air_attack` (vazio = lâmina padrão do `MeleeComponent`, que lê tudo por `get_combo()`/`get_air_attack()`). Trocar de Forma no meio cancela o combo. Poses-chave com `edit-image-pixen` + guia desenhado; os quadros do meio vêm do `animate-with-text-v3` com `first_frame` e `last_frame` (1 geração por golpe, 7 quadros, já com borrão de movimento amarelo que vira âmbar por código). **Golpes encadeados:** cada um começa na pose em que o anterior terminou, sem voltar ao parado entre golpes (é isso que deixa fluido); garras e riscos por código (`build_claw_attack.py`, `claw_arcs()` no `gen_effect_sprites.py`).
- Chefe Girafa (dez/2026): 5º chefe da 1.0, centauro-robô com rifle, "atiradora do alto". Todo chefe herda de `Boss` (`entities/bosses/boss.gd`). A mira é um `Line2D` que para na primeira parede (raio na camada world); o tiro segue a linha travada, então quem sai dela depois da trava escapa. Arena larga (768 px, a câmera anda) com um **poleiro** alto em cada canto (camada world, 128 px acima do chão, dá para ela trotar embaixo) e **degraus** finos no meio na camada 9 `hero_platform` (só o herói pisa; o `GreyboxLayout` aceita `one_way`). Ataque do poleiro: ela trota até perto do poleiro mais longe do herói, salta (`start_leap_to`, arco calculado), atira 3 vezes (5 furiosa) e desce; do chão o tiro do Miguel passa por baixo dela, do degrau alto acerta. A `BossArena` pode puxar a câmera para o lado do chefe (`camera_boss_pull`), mas o dono preferiu a câmera no herói: na Girafa está desligado (0). A barriga da arte fica baixa (o Miguel não cabe embaixo), então, encurralada na parede, ela **salta por cima** do herói. Arte: pose base gerada por `generate-image-pixflux` com `init_image` = conceito 3 espelhado (1 geração), trote por `animate-with-text-v3` com 1º e último quadro iguais, pata erguida por `edit-image-pixen` (1); a poeira clara nos pés que a PixelLab desenha é apagada por código. Fontes em `reference/bosses/giraffe/gen/`. A Forma Girafa está descrita abaixo.
- Forma Girafa (dez/2026): prêmio da Girafa. **Rifle de precisão** (`FormData.sniper` → `SniperData`): com ele, o `BusterComponent` fica desligado e o `SniperComponent` atira (segurar = mira laser que para na parede, cima/baixo giram até `max_aim_angle`, soltar = tiro que atravessa, grupo `long_shot`). **Periscópio** (`FormData.periscope_distance` > 0): segurar `special` no chão desliza o `offset` da câmera para a frente (ou para cima com `move_up`), limitado à sala e sem tirar o herói da tela (`player_margin`, 56 px da borda; perto da parede a câmera já começa longe dele). Velocidade calma a pedido do dono: câmera 320 px/s, pescoço sobe a 12 fps (~0,6 s) e desce a 16 fps. Mirando ou no periscópio, no chão o Miguel não anda (`Player.is_movement_locked()`; esquerda/direita só viram). Pula mais alto (560) e corre mais devagar (120). Se uma sala usar `camera_boss_pull`, ela também mexe no `offset` (hoje nenhuma usa). **Visual (escolha do dono):** capacete fechado creme com manchas marrons, dois chifrinhos e **óculos laranja** com brilho creme; corpo creme com manchas (versão "A", bem diferente das outras Formas). A pose base partiu da pose base do Tigre (`edit-image-pixen`, 1 geração, de lado); o visor laranja foi pintado por código. Movimentos com o truque das folhas (2 gerações: corrida e demais). **Pescoço periscópio animado** (pedido do dono): segurando o especial parado, o capacete sobe num pescoço de girafa que estica (`periscope`, 7 quadros de 64×128); ao soltar, desce (`periscope_down`, os mesmos quadros ao contrário). Feito por código (`tools/build_giraffe_neck.py`: corta na linha 27 seguindo o queixo, que desce até a linha 29 na frente, sobe o capacete até 30 px, pescoço creme com manchas presas ao capacete e base mais larga). O Player toca as duas no estado Idle se a Forma tiver essas animações. **Rifle (pedido do dono):** o rifle **se materializa na mão** ao mirar (escolha do Claude no lugar de ficar sempre na mão, que exigiria redesenhar todas as animações com ele): borda de energia creme que corre da mão até a ponta (`rifle_materialize.gdshader`, `materialize_time` 0,12 s). Depois do tiro ele fica `hold_time` (0,35 s) e some voltando para a mão, com o Miguel ainda na pose. O rifle **segue o laser**: a mira anda em passos de `aim_step` (15°) e cada passo tem um quadro do rifle girado em volta da mão (`rifle_pivot`), gerado por código com o truque do RotSprite (Scale2x 8× + giro + redução); a boca do tiro (`muzzle_offset`) gira junto. Pose de mira (`aim`, 1 geração `edit-image-pixen`) no chão e no ar (Idle, Run, Jump, Fall); na parede, no dash e no dano o rifle some na hora.
- Chefe Morcego (dez/2026): 4º chefe da 1.0, robô humanoide com asas mecânicas, **voador que mergulha**. Origem no centro do corpo (voa). Paira ao lado do herói (`hover_offset`, nunca em cima) na altura `hover_y`; ataques: **leque de ondas sonoras** (3, furioso 5) que atravessam paredes e degraus, e **rasante em "V"** (aviso, trava a mira no peito do herói, mergulha, sobe espelhado); a cada `dives_per_landing` rasantes ele **pousa** e fica `landed_time` no chão, alvo fácil. **Furioso: enxame** de 3 morceguinhos (`MiniBat`, máx. 5 vivos) que perseguem o herói e estouram ao encostar; somem na derrota. Arena 640×360 com dois degraus finos (camada 9): do degrau o tiro reto acerta; do chão é preciso pular. Fundo provisório: as ruínas da cidade tingidas de roxo. **Arte (dez/2026): robô-morcego fêmea** a partir do conceito 1 (`reference/bosses/bat/`, ela sozinha; o dono achou o conceito lindo e recusou versões que fugiam dele). Pose base: `generate-image-pixflux` com `init_image` = conceito 1 recortado (sem fundo) num quadro com folga (160×160), depois `edit-image-pixen` para completar pernas/botas (o conceito corta os pés na borda) e acender olhos e núcleo rosa. Animações: `hover` com `animate-with-text-v3` (1º = último quadro, 8 quadros, bater de asas sutil; o enxame acelera com `speed_scale`), `dive` e `landed` com `edit-image-pixen`. **Chegada como míssil** (ideia do dono): ela entra na diagonal pelo alto na pose `dive` (asas fechadas; sem colisão, porque nasce acima do teto), freia na altura de voo e toca `arrive` (abre as asas; `animate-with-text-v3` com 1º quadro = mergulho e último = pairar), depois `intro_time` de pausa. Uma pose "míssil de cabeça para baixo com asas enroladas" falhou 2 vezes: o `edit-image-pixen` não fecha asas abertas da pose base (fica como coroa). 12 gerações no total (6 em tentativas descartadas). Lições: usar a imagem de referência em que o personagem está **sozinho** e inteiro; não forçar outra vista ("de frente simétrica" ficou ruim); dar folga no quadro para nada sair cortado. Origem no tronco (offset do sprite (1, 24)); a arte (botas a ~100 px abaixo da origem) fez a altura de voo subir para `hover_y` 110 e a hurtbox virar 36×110 (tronco e pernas), mantendo: do chão o tiro passa por baixo das botas, do degrau ou pulando acerta. A pose `landed` usa quadro mais alto para os pés caírem no chão com a mesma origem. Fontes em `reference/bosses/bat/gen/`. A Forma Morcego (`echo`) vem depois. Sequência de salas: Tigre → Girafa → Morcego (portas ligadas só depois da vitória).
- Forma Morcego (dez/2026, ideia do dono): **meia máscara** (a boca fica de fora) e o tiro vira **grito sônico**: atira menos (no máximo 2 na tela, `fire_cooldown` 0,35 s), cada grito dá 2 de dano e é uma onda curta que cresce e some (~140 px). Carga média = grito maior; **carga máxima = revoada** de 5 morceguinhos em leque (`HeroBat`, 1 de dano cada) que viram para o inimigo mais perto (área `Sense`, camada `enemy_hurtbox`). Por dados: `FormData.buster` → `BusterData` (vazio = canhão padrão, que o `BusterComponent` monta com os próprios `@export`). O grito sai da boca (`muzzle_offsets` na altura da cabeça). **Rasante** (pedido do dono): apertar `special` no chão ou no ar = mergulho em "V" para a frente (estado `Swoop`, velocidade vertical em cosseno: desce e sobe), intocável e com o corpo dando dano (`SwoopHitbox`); um por pulo. Valores em `FormData` (grupo Rasante, `swoop_speed` 0 = sem rasante). Sem animação própria, usa a do dash (`ANIMATION_FALLBACKS`). Energia **vermelha** (escolha do dono), como a do Miguel. **Visual (escolha do dono, opção A):** meia máscara grafite com orelhas de morcego e visor vermelho, armadura grafite com linhas vermelhas; a PixelLab gerou rosa e sem boca, então o vermelho e a boca (2 px; aberta na pose `shoot`) foram feitos por código. 3 gerações (pose base: 2 opções; folhas: corrida e demais movimentos, 1 cada). Física: 2 dashes no ar, queda mais lenta. Tag `echo` (revelar paredes falsas: o portão vem depois). Liberada pelo chefe Morcego (`reward_form`).
- Fase de entrada (dez/2026, pedido do dono: "tela inicial" com mais inimigos, uma torre e estética melhor): `room_city_01` virou a cena principal (antes era a arena do Tigre) e termina numa porta para o Tigre. Até o TileMap (2.7), os blocos do greybox são pintados com um atlas de 16×16 feito por código (`tools/gen_level_sprites.py`, paleta noturna azul-arroxeada do fundo); blocos de até 12 px de altura viram vigas de metal. Postes de luz com brilho somado (`CanvasItemMaterial` add) e entulho como enfeite. A câmera fica presa na sala (`Room.camera_limits`). O texto do estado em cima do herói só aparece com `Player.show_state_label`. **Torre** (2.6): parada, gira o cano em passos de 22,5° (robótico) na direção do peito do herói se ele estiver a até 280 px e sem parede no meio (`RayCast2D`); acende a ponta (`warn_time` 0,4 s) e atira a cada 1,8 s; mira para cima e até 30° abaixo da horizontal (`max_below_horizon`), para acertar o herói no chão quando está num pedestal. Acha o herói pelo grupo `Player.GROUP`.
- Ações de input que faltam (dez/2026): no Xogot o `project.godot` pode ficar velho (o editor guarda as configurações na memória e regrava a versão antiga por cima da baixada), e a ação `special` sumiu lá. Por isso o Player chama `input_defaults.gd` no `_ready`: se `shoot`, `melee`, `special` ou `pause` não existirem, são criadas com as teclas padrão (e um aviso no Output). Ao adicionar uma ação nova ao jogo, incluir ela também em `DEFAULTS`.
- Pasta `reference/` fora do projeto (dez/2026): o Xogot gratuito recusou o projeto por tamanho. A `reference/` (~18 MB, 90% do projeto) saiu de `my-hero-son/` para a raiz do repositório; o projeto Godot ficou com ~2 MB. **Nada de arte crua, fontes ou imagens grandes dentro de `my-hero-son/`**: só o que o jogo usa. Fontes da PixelLab e conceitos vão em `reference/` na raiz.
- Xogot pago (dez/2026): o dono assinou o Xogot e agora testa direto no tablet. O limite de tamanho do gratuito não vale mais, mas a regra de deixar `reference/` e arte crua fora de `my-hero-son/` continua (projeto leve abre e atualiza mais rápido). O atualizador `addons/github_updater` continua sendo o caminho principal de atualização (escolha do dono). O Xogot não tem pull próprio; a alternativa testada é o app Working Copy (Pull manual; o Auto-Sync é pago), mas o dono achou o atualizador mais prático.
- Suco dos chefes (dez/2026): a base `Boss` cuida do que é comum: piscar branco e tremer ao levar dano, brilho de aviso (`spawn_glint`) na arma, nos olhos ou na pata antes de cada ataque, faíscas, tremor de tela (`request_screen_shake`, pelo `EventBus.screen_shake_requested`) e a derrota (pisca branco com explosões em sequência, explosão final e some; `begin_defeat`/`update_defeat`, `defeat_time` 1,8 s). Tiros e ondas dos chefes entram no grupo `boss_projectile` (`add_projectile`) e somem na derrota. Nenhum chefe machuca por contato na apresentação nem na morte. **Tigre:** a pose do canhão avisa a altura do tiro (quadril = tiro baixo, pule; ombro = tiro alto, fique no chão), com 0,75 s entre os dois (mais que um pulo inteiro); a garra tem pose erguida + brilho e depois o bote. A PixelLab não pôs a boca do canhão abaixo de ~57 px, então o tiro baixo usa a pose parada (canhão no quadril). **Girafa:** pose de mira com o rifle no ombro, laser grosso na trava (`lock_time` 0,35 s), brilho na pata antes do pisão, pose de salto. **Morcego:** o rasante mostra uma linha de mira que segue o herói e trava nos últimos `dive_lock_time` (0,18 s); chegada com rastro de míssil, faíscas e tremor ao frear e olhos acendendo; grito com a pose `scream`. 9 gerações (3 descartadas).
- Tigre sem canhão (dez/2026, pedido do dono): o canhão virou o **Pisão**: ergue as garras (aviso: tom vermelho logo no começo e brilho quando as garras chegam lá em cima), bate no chão (tremor, poeira, faíscas) e solta uma onda de energia âmbar de 30 px pelo chão (`TigerQuake`, pule por cima); levanta devagar (janela). Furioso: dois pisões, o 2º com aviso mais curto, e mais de um pulo inteiro entre as ondas. Arte nova sem o canhão (PixelLab, 16 gerações): pose base por `edit-image-pixen` e transições por `animate-with-text-v3` com 1º/último quadro. `BossTiger.play_pose(a, b, duração)` emenda animações (nada de troca seca). A corrida acompanha a velocidade (`run_stride`), a investida acelera e freia escorregando, a virada tem reação e pose, o tonto balança sem virar.
- Movimento da Girafa (dez/2026, "parece que anda de patins"): o trote antigo tinha os cascos parados no quadro (só a cauda mexia). O trote novo tem 12 quadros (`animate-with-text-v3` com 1º = último = pose parada; 3 gerações, 2 descartadas) e passada medida de 3,9 px por quadro (`trot_stride_per_frame`). **Regra para todo chefe que anda:** `speed_scale = velocidade real / (passada × fps da animação)`, recalculado a cada quadro de física, para os pés ficarem presos ao chão acelerando, freando e furioso. A Girafa trota a 120 px/s, sai acelerando e freia com poeira. Agacha antes de todo salto e assenta no pouso (`land`). As transições entre poses ficam em `POSE_TRANSITIONS` ("de>para" → animação curta) e `TRANSITION_ENDS`. Virar desliza o desenho em `turn_time` (o Sprite fica 8 px atrás da origem; espelhar seco fazia pular 16 px). Poses intermediárias por código (corpo acima do joelho descido 2 ou 4 px), sem squash. A mira foi ampliada 1,082× (Scale2x 8× + redução) com cascos alinhados aos da parada.
- Movimento do Morcego (dez/2026, "chefes travados"): o voo tem peso (`steer_toward` com aceleração, freada perto do ponto, deriva e o corpo subindo na batida das asas, `flap_lift`, deslocando só o Sprite). Ela inclina 7° na direção do voo com quadros feitos por RotSprite (`get_pose()` trata as variações inclinadas como `hover`). Cada ataque tem antecipação e recuperação: rasante = `tuck` (a `arrive` ao contrário), mergulho que acelera, curva no fundo e `arrive` freando; grito e enxame = `scream_windup` e depois `scream_recover`. Pouso e decolagem usam a mesma folha (`takeoff`; `land` = ao contrário), com a origem da pose agachada; a pose em pé tem o tronco 80 px acima (`STAND_TORSO_RISE`). O rasante para a `dive_floor_clearance` (84 px) do chão, porque as botas ficam ~100 px abaixo do tronco. Poeira por `BossBat.spawn_dust`. Na derrota ela cai com gravidade e desaba agachada. 18 gerações (5 descartadas).
- Chefe Morcego menor (dez/2026, pedido do dono: "está gigantesca"): arte reduzida a 62,5% por código (`SCALE` no `build_bat_motion.py`); pairando tem 96×84 px (27% da altura da tela, antes 43%), ainda ~1,6× o Miguel. **Método de redução para pixel art: moda por área com contorno preservado** (cada pixel novo pega a cor que mais ocupa a área dele; o contorno escuro ganha com 40% da área; brilhos pesam 1,5×). Ganhou do vizinho mais próximo e do Scale2x com amostragem: usar o mesmo para encolher outros chefes. Medidas novas (substituem as da decisão "Chefe Morcego"): offset do Sprite (1,15), botas 65 px abaixo do tronco, hurtbox 22×70 em (0,9), `hover_y` 120, `hover_offset` 130, `dive_floor_clearance` 52, `land_dive_height` 65, `STAND_TORSO_RISE` 50. A regra "do chão o tiro passa por baixo, do degrau acerta" continua; o `test_boss_bat` confere o tamanho na tela (< 35% da altura).
- Custo real da PixelLab (dez/2026): o `animate-with-text-v3` cobra por quadro, cerca de 1 geração a cada 2 quadros (4 a 5 por animação), e não 1 por chamada. Contar assim ao planejar.
- Ideia para depois: `play_pose`, `sync_run_animation`/`speed_scale` pela passada, `steer_toward` e `spawn_dust` hoje vivem em cada chefe; podem subir para a base `Boss` quando o 4º chefe precisar.
- Salas (dez/2026): cada sala tem `RoomEntry` com id. Uma `SceneDoor` aponta para `cena + entrada`. A `RoomTransition` escurece com o jogo pausado e guarda a `RoomArrival` no `GameState.pending_arrival`; a `Room` nova a consome no `_ready`. O herói mantém Forma e vida; em entrada de borda (`keep_air_motion`) mantém também a velocidade vertical. O `snap_to_player` da câmera já posiciona no 1º quadro. Ligação atual: fase (`start`, `from_city_02`) → cidade (02 → 06) → selva (01 → 05) → Tigre (`start`, `from_giraffe`) → arranha-céu (01 → 05) → Girafa na cobertura (`start`, `from_bat`) → Morcego (`start`), e de volta; portas de arena abrem só na vitória. EventBus: `room_entered(room_path)` e `checkpoint_activated(room_path, entry_id)`. "Recomeçar sala" da pausa faz o mesmo que morrer (volta ao checkpoint; na arena, à entrada da luta).
- **Como criar uma sala:** (1) raiz Node2D com `room.gd` (ou `boss_arena.gd` para chefe) e `camera_limits`; (2) instanciar `player.tscn` e `hud.tscn`; (3) um Marker2D com `room_entry.gd` para cada lugar de chegada (id único, `facing` para dentro da sala, posição = pés); (4) para cada saída, `scene_door.tscn` com `target_scene` + `target_entry` (borda: `show_frame` desligado e `size` alto; a entrada do outro lado fica fora da área da saída, senão o herói volta na hora); (5) checkpoint: `checkpoint.tscn` com `entry_id` único; (6) incluir a sala na lista do `_test_links` do `test_rooms`, que confere se toda porta aponta para uma entrada que existe.
- Checkpoint e save (dez/2026): morrer numa sala comum volta ao último checkpoint com vida cheia e a mesma Forma; numa arena recomeça a luta na entrada dela (`retry_entry`, que também é checkpoint). O checkpoint não cura ao encostar (só a volta ao morrer). Save JSON em `user://save.json` (`SAVE_VERSION` 1; recusa versão mais nova), grava ao ativar checkpoint e ao vencer chefe, só em jogo começado pelo título (`GameState.autosave_enabled`), então testes e salas abertas direto no editor não apagam o save do dono (testes usam `GameState.save_path` próprio). Título: CONTINUAR (só com save, em 1º) e JOGAR (do zero; o save antigo só é substituído no próximo checkpoint). O save guarda também `flags` (marcas do mundo: `set_flag`/`has_flag`) e `max_health_bonus` (cápsulas); saves antigos carregam sem esses campos.
- Controles de toque (dez/2026): ficam na HUD (`TouchControls`), escondidos no PC; aparecem no primeiro toque na tela e somem ao usar teclado ou controle (o estado vale para a sessão). Cada botão envia um `InputEventAction` (`Input.parse_input_event`), então o jogo não sabe de onde veio o aperto. Cada dedo fica ligado a um controle (multitoque); deslizar troca de botão; escorregar para um lugar vazio mantém o botão apertado (para não perder a carga). Direcional: d-pad fixo no canto que segue o polegar (tocando perto aperta direto; tocando longe pula para o dedo; passando de `follow_radius` o centro vai junto); cima/baixo pedem um ângulo maior que esquerda/direita. Ao pausar, os controles somem e soltam tudo. Forçar a exibição: `TouchControls.force_visible` ou `-- --touch-controls`. Nos testes, a posição do toque vai em coordenadas da janela (`get_viewport().get_screen_transform() * ponto`).
- Sensação de movimento (dez/2026): tolerâncias extras no Player (wall-jump até 0,1 s depois de soltar a parede, correção de quina de 4 px na cabeça e no pé, flutuada no topo do pulo segurando o botão, queda rápida segurando baixo), todas em `@export` e desligáveis. A câmera do herói (`PlayerCamera`) só mexe na `position`; o `offset` é do periscópio e da `BossArena`. Tremor de tela pelo `EventBus.screen_shake_requested(strength, duration)`. O hit-stop usa `Engine.time_scale` 0,05 (não 0, porque há código que divide pelo delta) com timer em tempo real; o Player volta a escala para 1 ao sair da árvore. Rastro do dash na cor `FormData.trail_color`. Squash/stretch descartado (deformaria o pixel art).
- Tile de 16×16 (dez/2026): o herói tem 48 px de colisão (3 tiles) e pula ~85 px (5 tiles), então o grid fino dá degraus e plataformas em mais alturas (com 32×32 o pulo seria só 2,6 tiles). O chão das salas com TileMap fica numa linha do grid (`room_city_01`: y = 352). O `GreyboxLayout` continua nas salas de teste e de chefe; salas novas usam TileMapLayer + `city_tileset.tres`. O chão escurece para baixo com um degradê (`GroundShade`) por cima do TileMap, e abaixo dele há um `ColorRect` escuro (`Underground`) para buracos não mostrarem o céu.
- Menus (dez/2026): a tela de título é a cena principal; "Jogar" vai para a `room_city_01`. A pausa vive na HUD (`process_mode` Always), então vale em todas as salas; ela e o título despausam no `_ready` por segurança. Continuar solta o jogo depois de `resume_delay` (0,08 s), para o botão de pulo que confirmou não virar pulo. A navegação é do `MenuList` (aceita `ui_*` e `move_up/move_down/jump`). O aviso de controles aparece uma vez por sessão (`static var` na HUD); a lista completa fica na pausa. Fontes pixel livres (OFL); tema global por `gui/theme/custom`. "VOLTAR AO TITULO" sem acento: o Í da Press Start 2P parece minúsculo.
- Área do Tigre (dez/2026): fase → 02 → 03 → 04 → 05 → 06 → Tigre, e de volta. A porta da fase leva a `room_city_02`/`from_city_01`; a porta de volta da arena leva a `room_city_06`/`from_tiger`. Saídas de borda: 02→03 correndo, 03→04 no alto e 04→05 **caindo pela cratera** (a volta 05→04 é por porta). Faróis no meio da subida (03, `climb`) e antes da arena (06, `top`). **Regras de geometria:** degraus de até 64 px; 1 célula de vão entre plataformas que sobem; nada logo acima de onde se pula (o pulo cheio sobe ~85 px); vigas finas logo acima de um piso pedem 2 colunas livres ao lado para pular reto; quem cai num vão sobe escalando. **Segredo:** uma chaminé de paredes lisas na 03 (144 px, mais que o pulo de qualquer Forma) só se sobe escalando com a Forma Tigre e leva à sala secreta com a cápsula de energia (vida máxima +4, marca `capsule_city_secret`); a `Room` aplica o bônus ao abrir. Os nomes das salas ("Avenida das torres"...) são só descritivos, não decisão de história. O teste `test_tiger_area` tem um "robô" que atravessa cada sala com a Forma base, ida e volta.
- Selva (dez/2026, pedido do dono: "cidade tomada pela selva"): fica entre o prédio da arena e o Tigre: 06 (`DoorToJungle`) → `room_jungle_01` → 02 → 03 → 04 → 05 (`DoorToTiger`) → Tigre; a porta de volta da arena (`DoorToJungle`) leva à 05/`from_tiger`. Faróis `hollow` (02) e `gate` (05). A clareira (04) é larga e plana (720 px de chão livre), reservada para um subchefe (a decidir), com uma saliência alta de parede lisa que só a escalada sobe (lugar para um prêmio futuro). Paleta verde e azul-petróleo escura, sem vermelho, para o Miguel e o Tigre se destacarem. Galhos são plataformas **de mão única** (sobe-se por baixo), então podem ser empilhados de 48 a 64 px. Folhagem da frente baixa e 90% opaca, para nunca esconder perigos. A arena do Tigre ganhou fundo e piso da selva (geometria igual). A cidade (01–06) talvez vire a área da Morcega (a decidir). 3 gerações.
- Planta cuspidora (dez/2026): primeiro inimigo comum da Selva (`JungleSpitter`). Presa no chão ou num galho, fechada até o herói estar perto (240 px) e à vista; abre com aviso e brilho (0,4 s), cospe uma semente-granada em arco mirada nos pés do herói (tempo de voo pela distância, velocidade limitada), fica aberta 0,7 s e fecha. A semente estoura no cenário ou no herói (dano 2, área pequena). 4 de vida. **Fechada é escudo:** `HurtboxComponent.shielded` faz o golpe contar como acerto para quem bateu (o tiro some com faísca) sem tirar vida; serve para outros inimigos com escudo. Ritmo: espere abrir. 4 nas salas 01, 02, 03 e 05 da selva (a clareira fica livre). 2 gerações.
- Planta-mãe (dez/2026, escolha do dono): subchefe da clareira da Selva (`room_jungle_04`), "mãe" das cuspidoras, enraizada no lado direito. O bulbo fechado e o tronco são escudo (`HurtboxComponent.shielded`); o núcleo só leva dano na janela aberta depois de cada ataque (`open_time` 1,6 s), a ~78 px do chão (do chão pule; do galho do meio o tiro reto acerta). Ataques: cipó rasteiro (só a ponta machuca: pule), cipós do alto (marca no chão antes; um cai em cima do herói), chuva de sementes (`SpitterSeed`). Furiosa: até 2 cuspidoras vivas (somem na derrota) e tempos 1,25× mais rápidos. 24 de vida. **Subchefe em sala comum:** `SubbossEncounter` liga a luta quando o herói entra na `trigger_area`, fecha as `VineGate`, desliza a câmera até `fight_camera_limits` e, na vitória, grava a marca (`subboss_jungle_mother`); com a marca a sala nasce aberta e sem ela. Morrer volta ao farol `clearing` (entrada da 04). Reaproveitar o `SubbossEncounter` em outros subchefes. 3 gerações.
- Chefe Rinoceronte (dez/2026, ideia do dono): o **minerador** que tomou a mina da cidade e extrai a pedra rara (cristais azuis) que vira armas e bombas do exército do inimigo. Robô-rinoceronte bípede, de chão, com chifre-broca, capacete com lanterna; 32 de vida, herda de `Boss` (estados como o Tigre, `play_pose` e corrida pela passada). Ataques: **investida com a broca** (raspa a pata 0,75 s, corre a 300 até a parede, bate com tremor, caem 2 pedras e fica tonto 1,4 s; o corpo fica baixo na corrida, `charge_body_size`, então dá para pular por cima ou subir no degrau), **salto** com duas ondas pelo chão no pouso (pule) e **pedras do teto** (crava a broca; sombra e poeira marcam onde caem; no chão viram obstáculo e a investida arrebenta). Furioso: duas investidas seguidas (vira no meio), mais pedras e avisos mais curtos. Arena com caixotes de explosivos e cristais (enfeite). `reward_form` vazio até a Forma Rinoceronte (3.6). 7 gerações (1 descartada). **Cabeça (dez/2026):** o dono testou trocar a broca do focinho por cabeça de rinoceronte de verdade e por broca curta e recusou as duas: o Rinoceronte deve seguir o **conceito 2** dele (`reference/bosses/rhino/rhino_concept_02.jpeg`), sem broca no focinho e sem lanterna, com **braços de broca** (ideia do dono) e um ataque novo com eles. Nova pose base: `generate-image-pixflux` com `init_image` = conceito 2 espelhado, sem fundo, reduzido a 128 px, com as brocas rabiscadas (`init_image_strength` 450, segue bem o conceito); as brocas foram redesenhadas por código com volume (`paint_drill_arms.py`). **Lição:** o `edit-image-pixen` troca o rosto do chefe por um rinoceronte animal; para manter o rosto, partir do conceito com `pixflux` + `init_image`. Todas as poses passaram para o visual novo (investida e corrida da PixelLab; parado, agachado, brocas cravadas, afundar, salto e saída por código). **Ataque novo "Cavar"** (estado `Burrow`): crava as brocas girando (aviso avermelhado), afunda e some (sem hurtbox nem contato), anda por baixo da terra até o herói (`burrow_speed` 170, rastro de poeira e tremor), para embaixo dele, o chão treme e solta pedras (`burrow_warn_time` 0,6 s; furioso 0,45) e sai pulando para cima com dano 3 (`emerge_damage`); pousa e levanta devagar (janela). As pedras do teto agora vêm das brocas cravadas. 14 gerações no visual novo e nas tentativas.
- Rinoceronte brutamontes (dez/2026, pedido do dono: "tipo o dobro"): a arte final é ampliada 2x por vizinho mais próximo no `build_rhino_boss.py` (`SCALE`; quadros 256×256, 320×256 na investida, corrida, salto e saída do chão). Em pé ~204 px (57% da tela); medidas do corpo dobradas (corpo 96×184, investida 112×128, sprite em (0,-128)); passada medida de novo: 11 px por quadro. Como ninguém pula por cima de 128 px de corpo, a arena virou 768 px (câmera anda) com **três andaimes** de dois degraus finos (`hero_platform`, y 172 e 104): do degrau de cima (144 px acima do chão) a investida passa por baixo; do de baixo ainda pega. Investida com aviso de 1,0 s (furioso 0,75), 270 px/s, arrancada 0,35 s; o herói sobe os dois degraus em ~1 s. O chefe é desenhado atrás das tábuas e do herói (z -2). No salto e ao sair do chão ele alcança os andaimes: sair para o lado. O teste aceita até 65% da tela (o salto chega a 63%). 0 gerações.
- Mortal no ar do Miguel (dez/2026, o dono: "está muito girando em pé; precisa dar um mortal para frente com a espada"): o `slash_air` virou um **mortal para frente** de 360° (11 quadros 128×128 a 30 fps, 0,367 s; pés na linha 96, centro do giro 30 px acima dos pés), lâmina vermelha na linha do antebraço e rastro que fecha um **círculo de corte** (raio da ponta 54 px). Área de dano 44×44 que segue a lâmina (`hitbox_path`: frente → embaixo → atrás → em cima), dano 2, sem travar o movimento no ar e sem impulso (um impulso por golpe deixaria subir com golpes seguidos). O `slash_arc_spin` não é mais usado. Corpos encolhidos: 1 geração (`edit-image-pixen` com guias por código); giro por RotSprite (`tools/build_blade_flip.py`).
- Forma Rinoceronte v3 (dez/2026, o dono: "o peito é tão largo que o braço mal passa dele" e "o golpe aéreo deveria bater no chão com muito dano e ficar ~1 s parado"): peito mais estreito de lado, volume no deltoide/ombreira; **braço inteiro de aço** (tom médio `STEEL`, distinto do peito branco e das pernas grafite); ombro gira nos socos (`twist`); corrida com 56° de balanço; idle de 4 quadros. **Punho novo** (`draw_fist`): mão grafite, capa branca com 4 nós na silhueta, polegar de aço, placa com luz laranja. **Pancada no chão** (o `punch_air`): para 0,2 s no ar com os punhos erguidos, cai a 600 px/s na vertical (3 de dano na descida), no chão emenda o `punch_slam` (6 de dano em 96×44, tremor forte, clarão, poeira e 2 ondas grandes de 3 de dano) e fica **1,1 s travado**. Genérico no `MeleeAttackData`: `air_hang_time`, `dive_until_floor` (cai até o chão de qualquer altura), `landing_attack` (golpe ao tocar o chão) e `locks_hero` (`Player.is_attack_locked()`: não anda, pula, atira, troca de Forma nem emenda golpe; tomar dano cancela). 0 gerações.
- Corpo novo da Forma Rinoceronte (dez/2026, o dono achou os braços curtos e escondidos atrás da ombreira): silhueta de **gorila no estilo do chefe** (tronco em V curvado, peito em placas brancas com costuras grafite e luz laranja, ombreira pequena só em cima do ombro), braços longos (14+12 px; parado, o punho fica perto do joelho) sempre na frente do corpo, manoplas brancas e punhos grafite grandes. Capacete, pernas, colisão e quadros iguais. Socos com mais alcance (`hitbox_path`/`hitbox_offset` dos `punch_*`) e boca da broca mais à frente (`muzzle_offsets`). Como o braço longo punha a boca do tiro do outro lado de blocos finos, o `BusterComponent` traça um raio (camada world) do corpo até a boca e, se achar parede, o tiro nasce encostado nela (vale para todas as Formas). 0 gerações.
- Forma Rinoceronte (dez/2026, escolhas do dono): prêmio do chefe Rinoceronte (`reward_form`). **Brutamontes "bem bombado"**, ~1,22× o Miguel (37×77 px parado), colisão 22×60. Capacete fechado branco/grafite com chifre para cima (conceito 2) e visor laranja, ombreiras e peitoral grandes, braços grossos. A PixelLab não acertou o corpo musculoso (5 gerações, 4 descartadas): só o capacete veio dela (`base_raw_11`); o corpo é um rig desenhado por código (`tools/build_rhino_form.py`). Lento: corre 110, pula ~63 px, cai a 560, sem dash no ar. **Broca** (`rhino_drill.tres`): máx. 2 na tela, dano 2/3/5, atravessa inimigos e quebra blocos rachados (`DrillShot`). **Socos:** jab, uppercut e soco no chão com uma onda curta para cada lado (`MeleeAttackData.ground_wave_scene`), dano 2/2/4, combo ~1,5 s; no ar, pisão em diagonal que quica. **Investida com o chifre** (especial no chão, estado `Charge`, grupo Investida na `FormData`): 300 px/s por 0,45 s, intocável, dano 3, quebra blocos, empurra inimigos comuns (`Knockback`/`apply_knockback`) e para com tremor na parede ou num inimigo. Tag `heavy`: o vento não empurra (`WindZone.heavy_push_scale`). Abre os cofres da mina (investida na 02, broca na 04). Nenhuma rota de robô exige a Forma.
- Forma Águia (dez/2026, escolhas do dono): prêmio da chefe Águia (`reward_form`). **Visual:** capacete branco fechado com bico laranja e olho azul, armadura grafite com dourado e asas mecânicas grafite dobradas nas costas em todos os movimentos; pose base por `edit-image-pixen` a partir da base do Tigre (a PixelLab abriu o capacete: fechado por código e colado em todos os quadros); asas, chutes e penas por código. 4 gerações. **Planar** (tag `glide`, estado `Glide`, `FormData` grupo Planar): no ar, segurar o especial abre as asas e a queda freia até `glide_fall_speed` 50, andando a `glide_speed` 150; soltar, encostar na parede ou dar dash sai; atravessa vãos de ~300 px (ainda nenhum caminho exige `glide`). **Penas-lâmina** (`BusterData.shot_count`/`shot_spread`: vários tiros em leque): até 3 na tela, dano 1; carga média 3 penas (±15°), máxima 5 penas (±24°) que atravessam. **Garras dos pés (refeitas em dez/2026, o dono achou "zero fluidez"):** o corpo inteiro bate, não só a perna. Corpos da PixelLab (poses-chave por `edit-image-pixen` + quadros do meio por `animate-with-text-v3`, golpes encadeados); capacete colado por código, asas acompanhando (abrem no chute alto, batem na voadora) e rastro dourado em arco por código (`tools/build_eagle_talon.py`, fontes em `reference/hero_eagle/talon_bodies/`). Chute frontal, chute alto que desce cortando e pulinho com voadora de pé em brasa (dano 2/2/4, 0,4/0,5/0,6 s a 20 fps, combo ~1,25 s); no ar, **mergulho "rider kick"** (ideia do dono) em diagonal (`MeleeAttackData.air_velocity` (140,400), dano 3) com a sola queimando como reentrada na atmosfera (núcleo branco, chama em cone, faíscas e riscos somados, por código; o brilho cresce na descida), acaba no chão com tremor e quica ao acertar (`bounce_on_hit`). A área de dano segue as garras (`hitbox_path`). O corpo da Forma não mudou. **Lição:** o pixen não desenha poses no ar (vira chute em pé); o salto/voo vem do `animate-with-text-v3` entre uma pose de chão e uma encolhida. 11 gerações (3 descartadas). Corre a 150, 1 dash no ar, rastro dourado. A troca de Forma agora cancela o combo também entre golpes.
- Chefe Águia (dez/2026): robô-águia **fiel ao conceito 1** do dono (cabeça branca, bico laranja, olho azul, asas escuras com dourado, corpo creme/grafite, garras). Voadora, herda de `Boss`; 28 de vida, origem no tronco, pairando ~100 px (< 35% da tela), voo com peso (`steer_toward`, inclinação 7° por RotSprite). Ataques: **mergulho de garras** (linha de mira e marca no chão 0,75 s, furiosa 0,55; trava 0,25 s; cai a 560, 3 de dano; **crava no chão** 1,6 s, furiosa 1,1, sem contato = janela de dano), **leque de penas-lâmina** (5 penas de -26° a 26°, 2 de dano, com um vão; fincam no cenário; furiosa 2 rajadas) e **ventania** (vai para o lado oposto, `WindZone` força 90 por 2,6 s empurra o herói para a borda enquanto caem penas; andar contra o vento resiste; furiosa emenda num mergulho). Arena `room_boss_eagle`: pista à noite, 640×360, céu aberto (teto invisível), dois degraus finos (do degrau o tiro acerta, do chão não); porta `DoorToAirbase` → `room_airbase_05`/`from_eagle`. `reward_form` vazio até a Forma Águia. Arte: `pixflux` + `init_image` = conceito 1 recortado e espelhado + paleta de 16 cores (strength 600); a cabeça do conceito é colada por código em todos os quadros (a PixelLab perdia o olho azul e o bico); pedir "asas fechadas" no `animate-with-text-v3` deu asas erguidas, que viraram `wings_up` e a pose do mergulho. 13 gerações (1 descartada). Ideia para depois: placas das asas mais bronze, como no conceito; fundo da arena com a arte da base aérea.
- Base aérea (dez/2026, escolha do dono: área da Águia): do telhado do prédio 2 da `room_city_04` (`DoorToAirbase`) → `room_airbase_01`/`from_city` (portão) → 02 (pista com aviões, vento) → 03 (hangar, farol `hangar`) → 04 (mastro de atracação, passarelas em zigue-zague, vento) → 05 (doca dos dirigíveis, farol `dock`) → `room_boss_eagle`/`start`; a porta de volta da arena leva à 05/`from_eagle`. Paleta noturna aço-azulado e grafite com luzes âmbar e verdes, sem vermelho forte. Passarelas de mão única. Inimigo novo: **drone de patrulha** (`PatrolDrone`): voa, avisa com o olho âmbar (0,45 s) e mergulha em linha reta no peito do herói. Segredo: chapa lisa no hangar (só a escalada do Tigre) com a cápsula `capsule_airbase_hangar` (+4). Salas geradas por `tools/build_airbase_rooms.py`. 5 gerações (1 descartada).
- Mina (dez/2026, pedido do dono: área do Rinoceronte): a passagem subterrânea da cidade (`room_city_05`, poço no chão `ExitMine`) desce para `room_mine_01` (boca) → 02 (galeria dos trilhos) → 03 (poço do elevador de carga, farol `lift`) → 04 (salão de extração) → 05 (depósito, farol `depot`) → arena do Rinoceronte (`start`); a porta de volta da arena leva à 05/`from_rhino`. O minério raro **violeta** (armas e bombas do exército) aparece em veios, vagonetes e caixotes. Inimigos: **minerador** (joga pedra em arco, 3 de vida) e **escavadeira monstro** (mordida com aviso, 10 de vida). Dois **cofres** atrás de blocos rachados (`break_blocks`, `BreakableBlock.persist_id` grava que quebrou) com cápsulas (`capsule_mine_vault`, `capsule_mine_hall`): ficam para quando a Forma Rinoceronte existir. Salas geradas por `tools/build_mine_rooms.py`.
- Arranha-céu (dez/2026, pedido do dono: "invadir um arranha-céu e matar a Girafa na cobertura"): Tigre (`DoorToGiraffe`) → `room_tower_01`/`from_tiger` → 02 → 03 → 04 → 05 → cobertura (`room_boss_giraffe`/`start`); a porta de volta da cobertura (`DoorToTower`) leva à 05/`from_giraffe` e a `DoorToTiger` da 01 leva ao Tigre/`from_giraffe`. Prédio-sede da organização do vilão, à noite: escritórios, poço do elevador (wall-jump entre parede e pilar), andaimes com vento e escada de serviço; paleta grafite e azul-petróleo com âmbar. Fundo com `scroll_scale` y = 0 (as janelas mostram sempre a cidade). Faróis `shaft` (03) e `roof` (05). A cobertura mudou só o visual (poleiros = caixa d'água e torre de antena, heliponto); os blocos do `GreyboxLayout` ficaram invisíveis. **Vento** (`WindZone`) nos andaimes: 60 px/s para a esquerda, rajada 1,6 s, calma 2,2 s. 2ª cápsula `capsule_tower_ledge` (+4) no alto de uma chapa lisa na 04, opcional (só a escalada do Tigre). 3 gerações.
- Forma Tigre 2 (dez/2026, pedido do dono): **tiro "garra arremessada"** (`FormData.buster` → `claw_throw.tres`): risco de 3 garras âmbar (até 3 na tela, espera 0,12 s, dano 1); cargas média e máxima são um X de garras (2 e 4) que **atravessa** (`BusterData.pierce_level` = 1; o padrão 2 = só o tiro grande). Poses próprias com garras curtas na mão. **Especial "escalar paredes"** (tag `wall_climb` + `FormData.climb_speed` > 0, estado `WallClimb`): na parede, segurando o especial, as garras cravam; cima/baixo sobem (90) e descem (150); soltar volta ao wall-slide; pular = wall-jump; no topo, com chão, sobe na borda. No chão: cima + especial encostado na parede. `FormData.special_hint` dá o texto do especial na pausa. **Quebrar paredes saiu do Tigre** (vai para o Rinoceronte; o `BreakableBlock` continua no projeto); o bloco rachado da arena do Tigre foi tirado. **Parede lisa** (`SmoothWall`): como dá para subir uma parede única com wall-jumps seguidos (estilo MMX), caminhos de escalada usam chapas lisas, onde ninguém desliza nem dá wall-jump (`Player.can_grip_wall`). 5 gerações.
- Golpes próprios de cada Forma (dez/2026, pedido do dono: "o corpo a corpo só está certo no Tigre"): a Girafa e o Morcego atacavam com a lâmina padrão **sem pose** (os SpriteFrames deles não tinham `slash_*`). **Regra: toda Forma com golpe precisa de pose própria em cada golpe** (`FormData.melee_combo`/`melee_air_attack` + animações no SpriteFrames dela).
  - **Asas-lâmina (Forma Morcego):** asas mecânicas grafite com borda vermelha abrem das costas: asa da frente descendo, asa de trás subindo por baixo, giro com as duas asas (dano 4, acerta também atrás); no ar, cambalhota com as asas como hélice. Corpo: 5 poses `edit-image-pixen` (5 gerações); asas e rastro por código (`build_wing_attack.py`, ajuste pelas `TIMELINES`). As asas saem do ombro de trás e a cabeça fica sempre na frente delas.
  - **Asas sempre nas costas (Forma Morcego,** pedido do dono, "as asas saem do nada"): dobradas em todas as animações de movimento (`FOLDED`: braço para trás do ombro, dedos colados às costas, energia apagada; ombro achado pelo rosto, balanço por quadro; no wall_slide cortadas na borda das costas). Todo golpe começa com elas dobradas, desdobra e, no chão, dobra de volta. O rasante tem animação própria `swoop` (corpo de planador da PixelLab + asas abertas, inclinado no "V" por RotSprite; 8 quadros a 16 FPS = `swoop_duration`; se mudar o `swoop_duration`, ajustar o FPS da `swoop`, o teste avisa). 2 gerações.
  - **Pescoço chicote (Forma Girafa):** o "necking" das girafas: chicote por cima, chicote de baixo para cima e cabeçada final (dano 4, passo e tremor); no ar o pescoço dá uma volta inteira. Mais lento e com mais alcance que a lâmina (~92 px contra 63). Corpo: 2 poses da PixelLab; capacete sempre o da pose base, girado por RotSprite e limitado a 55° no chão; pescoço e rastro creme/laranja por código.
  - `MeleeAttackData` ganhou `hitbox_path` (a área de dano segue um caminho durante `active_time`, ex.: a cabeça da Girafa) e `hit_shake` (tremor ao acertar). O `MeleeComponent._begin()` já posiciona a área desligada no lugar do golpe novo (antes ela podia acertar no 1º quadro onde estava o golpe anterior).
  - Ainda não há empurrão em inimigos (o soldado regrava a velocidade a cada quadro).
- Nome do herói (dez/2026, pedido do dono): **Miguel Zane** (antes Max). Nos documentos, comentários e textos do jogo: "Miguel". Identificadores continuam `hero`/`player`.
- Cena principal no Xogot (dez/2026): o dono rodou o projeto e abriu direto na arena do Tigre (a cena principal antiga), porque o editor do Xogot guarda o `project.godot` na memória. O atualizador agora copia `application/run/main_scene` do arquivo baixado para a memória do editor e grava (`GitHubUpdater.SYNCED_SETTINGS`). Outras configurações que precisarem disso entram nessa lista.
- Trabalho com agentes (dez/2026): o Claude pode dividir o trabalho em frentes, cada uma num agente com worktree própria (`.claude/worktrees/`, fora do git). Os agentes fazem commits locais e não mexem no `CLAUDE.md`/`ROADMAP.md`; o Claude junta cada frente na `Dev` com `--no-ff`, roda todos os testes, confere imagens e atualiza os documentos. **Esforço dos agentes (dez/2026, o dono delegou ao Claude):** o Claude escolhe o esforço de cada agente pela dificuldade. Padrão para trabalho braçal (salas, portas, documentos, props, inimigos simples com teste); `high` para frentes difíceis (IA de chefe, física/movimento do herói, mudança de arquitetura, bug que já falhou uma vez). No máximo 3 agentes ao mesmo tempo, para gastar menos (pedido do dono).
- Ordem do frame do Player: buffer de pulo → estado decide velocidade → `move_and_slide()` → atualiza chão/coyote. A `StateMachine` não se processa sozinha; o dono chama `physics_update`.

## 6. Decisões em aberto
- **Idle do herói (provisório):** respiração feita a partir de 1 quadro (pose base + corpo acima do quadril descido 1 px, 2 quadros a 2,2 FPS). Regra para animações: rosto/cabeça idênticos entre quadros (só deslocados), o movimento fica no corpo. Depois dá para enriquecer com idle do PixelLab (cabelo balançando, brilho do circuito), conferindo quadro a quadro.
- Lista de chefes e Formas, com a habilidade de exploração de cada uma.
