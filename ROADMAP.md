# Roteiro de desenvolvimento

Lista de tarefas **em ordem**. O Claude pega a primeira tarefa `[ ]` que não estiver bloqueada, implementa na `Dev`, valida e marca `[x]`, anotando a data e o que testar.

- Visão e escopo: `design/GAME_BRIEF.md`. Regras técnicas: `CLAUDE.md`.
- **Pronto** = segue a "Definição de pronto" do `CLAUDE.md` (seção 4).
- 🎨 = depende de arte do dono (PixelLab). Enquanto ela não chega, usar placeholder e seguir.
- 🎮 = o dono precisa jogar e dar opinião antes de fechar de vez (o Claude segue para a próxima tarefa e volta depois).

---

## Marco 1: protótipo de movimento (pronto)
- [x] Física do herói: corrida, pulo variável, dash (chão e ar), dash-jump, wall-slide, wall-jump, coyote time e jump buffer.
- [x] Troca de Forma com checagem de espaço (Forma Tigre greybox).
- [x] Sprite do herói com armadura grafite e idle de respiração.
- [x] **1.1 Organizar o projeto:** nomes das camadas de física no `project.godot` (seção 2.7 do `CLAUDE.md`), ações de input `shoot`, `melee`, `special` e `pause` (teclado e controle), renderizador *Compatibility* (o mesmo do navegador e do iPad).
  - Pronto quando: o projeto importa sem erro, as camadas aparecem com nome no editor e as ações novas existem.
  - Feito: camadas com nome, ações `shoot`, `melee`, `special` (L/G, LT) e `pause`; renderizador *Compatibility*.
- [x] **1.2 Testes automáticos de movimento:** cena de teste headless que simula input e confere pulo, dash e wall-jump (alturas e distâncias dentro do esperado).
  - Pronto quando: um comando roda os testes e mostra passou/falhou. Fica documentado no `CLAUDE.md`.

## Marco 2: fatia vertical ("jogo em miniatura")
Meta: uma área curta, com inimigos, vida e dano, o chefe Tigre, ganho da Forma Tigre e um caminho que só ela abre.

### Combate básico
- [x] **2.1 Componentes de vida e dano:** `HealthComponent`, `HitboxComponent`, `HurtboxComponent` (seção 2.3), invencibilidade após dano, estado `Hurt` no herói (empurrão para trás).
  - Pronto quando: um bloco de espinhos de teste tira vida do herói, ele pisca e é empurrado; com vida 0 a sala reinicia.
  - Feito no protótipo do Tigre (o chefe faz o papel dos espinhos). Falta o bloco de espinhos, que entra com os tiles (2.7).
- [x] **2.2 HUD de vida:** barra de vida do herói (reage a `EventBus`).
- [x] **2.3 Tiro do braço:** tiro normal (limite de tiros na tela) e **tiro carregado** (segurar para carregar, com brilho de aviso). Funciona parado, correndo, no ar e na parede. 🎮
- [x] **2.4 Golpe corpo a corpo:** golpe curto à frente, com hitbox ativa por poucos quadros e pequena trava. 🎮
- [x] **2.5 Inimigo andador (soldado robô):** anda, vira na borda e na parede, causa dano ao encostar, morre com tiro ou golpe e mostra efeito de explosão. 🎨
- [x] **2.6 Inimigo atirador (torre):** mira no herói e atira em intervalos. 🎨

### Mundo
- [x] **2.7 Tiles e salas:** decidir o tamanho do tile (aberto na seção 6 do `CLAUDE.md`), criar um TileSet greybox e converter a sala de teste. 🎨
  - Tile de 16×16. TileSet `city_tileset.tres` com terrenos (bordas automáticas no editor); a fase de entrada foi convertida. A `room_test_01` e as arenas seguem com o `GreyboxLayout`.
  - Provisório (dez/2026): o `GreyboxLayout` pinta os blocos com um atlas de 16×16 desenhado por código (`city_tiles.png`). Falta o TileMap de verdade.
- [x] **2.8 Transição entre salas:** portas ou bordas levam para outra cena de sala, com o herói entrando na posição certa e câmera presa aos limites da sala.
- [x] **2.9 `GameState` e checkpoint:** autoload com salas visitadas, Formas desbloqueadas e último checkpoint. Morrer volta ao checkpoint.
  - Portas ligam fase → Tigre → Girafa → Morcego e de volta (as de arena abrem só na vitória); checkpoint no meio da fase; save em `user://` com CONTINUAR no título.
- [x] **2.10 Portão de habilidade:** bloco quebrável que só abre com a tag `break_blocks` (Forma Tigre).
- [x] **2.11 Área do Tigre (greybox):** 5 a 8 salas com plataformas, inimigos, um segredo e a sala do chefe. 🎮 _5 salas (room_city_02–06) + sala secreta, 2 faróis, parede rachada só da Forma Tigre levando à cápsula de vida máxima; teste com rotas de robô._

### Chefe
- [x] **2.12 Chefe Tigre:** vida própria, barra de vida, 2 a 3 ataques (investida, garras, salto), padrões legíveis, intro e morte. 🎨🎮
- [x] **2.13 Ganhar a Forma Tigre:** ao vencer, a Forma é desbloqueada (`GameState`), com aviso na tela. A Forma Tigre ganha a investida que quebra blocos.

### Controles e acesso
- [x] **2.14 Botões de toque na tela:** direcional, pulo, dash, tiro, golpe e troca de Forma. Aparecem só em telas de toque. 🎮
- [x] **2.15 Pausa simples:** pausar, continuar e reiniciar a sala.
  - Com tela de título e volta ao título; botão de pausa por toque (2.14).

### Fechamento do marco
- [ ] **2.16 Revisão da fatia vertical:** o dono joga do começo ao chefe e anota as impressões. O Claude transforma as notas em tarefas. 🎮

## Marco 3: rumo à 1.0 (detalhar ao fim do Marco 2)
- [ ] **3.1 Área da Selva (Tigre):** cidade tomada pela selva entre a cidade e a arena do Tigre; arena com visual de selva; espaço reservado para um subchefe (ideia do dono, a decidir). _Em andamento (dez/2026)._
- [ ] **3.2 Arranha-céu (Girafa):** invadir um arranha-céu, subindo andar por andar, até a luta com a Girafa na cobertura. _Pedido do dono (dez/2026)._
- [ ] **3.3 Área da Cidade vira da Morcega:** decidir com o dono (ideia: a cidade atual leva à Morcega).
- Laboratório do pai (base: save, conversas, upgrades).
- Áreas e chefes: Águia, Rinoceronte, Morcego. Área final e chefe vilão.
- Rival (mini-chefe recorrente).
- Mapa, menus, salvar e carregar.
- Som e música.
- Arte final das áreas (tilesets) e de todos os personagens.

---

## Registro de entregas
| Data | Tarefa | O que testar |
|---|---|---|
| 2026-12-01 | Armadura grafite + idle de respiração | Herói legível no fundo escuro; respiração com rosto fixo |
| 2026-12-02 | Protótipo do chefe Tigre (2.1–2.4, 2.10, 2.12, 2.13 em greybox) | Vencer o Tigre com tiro (J, segure para carregar) e golpe (K); ver a Forma Tigre ser liberada; trocar com C e quebrar o bloco rachado com dash (X). Opinar sobre dificuldade, dano e tempos dos ataques 🎮 |
| 2026-12-03 | Tigre em pé (como a referência) + canhão; investida de 4 patas rara | Ele luta em pé: canhão (pule o tiro baixo; furioso, fique no chão no tiro alto), garras e salto. Só às vezes cai nas 4 patas para a investida. A frequência está boa? 🎮 |
| 2026-12-03 | Sprite do Tigre (PixelLab pela API): em pé, respiração, inclinado e investida | Ver o Tigre com arte no lugar dos retângulos. Conferir se a pose abaixada da investida é legível. Garras e canhão ainda sem animação própria 🎨 |
| 2026-12-03 | Animações do Miguel pela API v3: corrida (8 quadros), pulo, queda, dash, salto da parede e dano | Correr, pular, dar dash, saltar da parede e levar dano. A corrida está fluida? O dash parece dash? Faltam: wall_slide novo, pouso e arrancada 🎨🎮 |
| 2026-12-03 | Novo deslize na parede do Miguel (pose com a mão e o pé na parede, olhando para fora) | Encostar numa parede no ar segurando a direção dela: a mão e a bota tocam a parede? |
| 2026-12-03 | Novo dash do Miguel (pose rasteira com rastros vermelhos, feita por edição de pose) | Dar dash no chão e no ar: parece rápido? Os rastros vermelhos agradam? |
| 2026-12-03 | Plugin "Atualizar do GitHub (Dev)" para o Xogot (sem precisar clonar de novo) | Clonar uma última vez; depois usar Projeto > Ferramentas > Atualizar do GitHub (Dev) e recarregar o projeto |
| 2026-12-03 | 1.1 (ação `special` L/G/LT, renderizador Compatibility) e 1.2 (teste de movimento: 14 itens) | Nada novo para jogar; conferir se o jogo roda igual no Xogot e no PC com o renderizador novo |
| 2026-12-03 | 2.5 Soldado robô andador (sprite PixelLab com caminhada), explosão, sala de teste com HUD e reinício ao morrer | Na sala de teste (`room_test_01`): o soldado vira na borda e na parede? Encostar tira vida? 3 tiros destroem com explosão? |
| 2026-12-03 | Ataques do Miguel com arte: braço vira canhão (parado, correndo, no ar e na parede), tiros vermelhos em 3 tamanhos, clarão, faísca no impacto, carga com faíscas e Miguel piscando, golpe com lâmina e arco vermelho | Atirar parado, correndo, pulando e na parede; segurar J para carregar; golpear com K. A pose de tiro some rápido demais ou devagar? O tiro pequeno está visível? 🎮 |
| 2026-12-03 | Golpe de lâmina refeito: 8 quadros fluidos (preparação, rastro, corte e volta), arco grande do alto até a frente e alcance de ~48 px | Golpear (K) parado, correndo e no ar: está fluido? O alcance agrada? A preparação (0,06 s) atrasa demais? 🎮 |
| 2026-12-03 | Golpe virou estocada: braço esticado para a frente, lâmina longa (~60 px), arco do alto até a frente, lâmina recolhendo no fim | Golpear (K) inimigos um pouco longe: o alcance agora agrada? O braço ainda parece travado? 🎮 |
| 2026-12-03 | Combo da lâmina: 3 golpes no chão (descendo, subindo, estocada final com 4 de dano), passinho à frente, giro no ar | Apertar K três vezes no ritmo: o combo encadeia bem? A janela para continuar (0,22 s) está boa? Golpear correndo agora para o Miguel. No ar, o giro agrada? 🎮 |
| 2026-12-03 | Combo menos travado: pose intermediária nos golpes 1 e 2, fim do golpe cancelável (direção nova, pulo, dash, tiro), passinho que desacelera e aproveita a corrida | Fazer o combo e, no meio, apertar para o outro lado, pular ou atirar: o Miguel responde na hora? Golpear vindo correndo: o embalo agrada? 🎮 |
| 2026-12-03 | Golpe 1 refeito: pulso firme (lâmina na linha do braço), o tronco acompanha o corte, termina numa estocada firme à frente, rastro que segue a ponta da lâmina | Golpe 1 (K uma vez): parece humano agora? O rastro acompanha a lâmina? Depois seguimos para o golpe 2 🎮 |
| 2026-12-03 | Golpe 1 em arco grande: começa no alto, passa pela frente, desce, raspa o chão e termina atrás da perna de trás; a ponta da lâmina segue um círculo em volta do ombro (arco limpo); dano cobre o arco inteiro | Golpe 1 (K uma vez): o arco ficou limpo? A pose final (braço atrás do quadril) agrada? Depois seguimos para o golpe 2 🎮 |
| 2026-12-03 | Golpe 1 um pouco mais lento: 24 quadros/s em vez de 30 (0,375 s no total); o tempo do dano acompanha | O ritmo ficou bom? Dá para mudar o `speed` da animação slash_1 em base_frames.tres 🎮 |
| 2026-12-04 | Fundo da arena do Tigre: cidade à noite em ruínas em 2 camadas com parallax (céu com lua e prédios ao longe; ruínas perto com neblina); chão e paredes em concreto escuro | O fundo agrada? O Miguel e os tiros continuam fáceis de ver? Depois do chefe, andar para a direita: as camadas se movem em velocidades diferentes 🎨 |
| 2026-12-04 | Mesmo fundo de cidade em ruínas na sala de teste (room_test_01), com as camadas se repetindo na horizontal | Andar a sala inteira e subir na plataforma alta: o fundo acompanha sem emendas feias? 🎨 |
| 2026-12-04 | Forma Tigre com arte: capacete fechado prata/laranja com visor âmbar, armadura grafite com listras; parado, corrida, pulo, queda, dash, parede, pulo da parede e dano | Trocar para o Tigre (C) e se mexer: as animações combinam? O visual agrada? Tiro e golpe ainda usam a pose parada 🎨 |
| 2026-12-05 | Garras laser na Forma Tigre: combo de 3 (arranhão descendo, subindo, investida com 3 de dano) e giro no ar, energia âmbar; a lâmina continua na Forma base | No Tigre, K três vezes: o ritmo das garras agrada? Alcance curto está bom? A investida final empurra o suficiente? 🎮 |
| 2026-12-05 | Garras com as duas mãos: fúria alternada (direita descendo, esquerda descendo, direita subindo) e corte em X com as duas garras (3 de dano) | No Tigre, K quatro vezes: parece um animal atacando? O X final tem impacto? 🎮 |
| 2026-12-05 | Combo das garras mais fluido: quadros do meio com borrão de movimento âmbar, golpes encadeados (cada um começa onde o anterior parou) e mais rápidos | No Tigre, K quatro vezes no ritmo: ficou fluido e leve? Qual golpe ainda parece duro? 🎮 |
| 2026-12-05 | Chefe Girafa em greybox (5º chefe): mira com laser e tiro de precisão, pisão de perto, trote para longe, rajada furiosa. Sala nova `room_boss_giraffe` (porta no fim da sala do Tigre) | Vencer o Tigre e seguir pela porta à direita (ou abrir `room_boss_giraffe.tscn` direto). Dá para ler a mira e sair da linha a tempo? Pisão e trote são justos? Vida 36 está boa? 🎮 Arte vem depois 🎨 |
| 2026-12-05 | Girafa com arte (PixelLab, 3 gerações): parada respirando, trote, pata erguida no aviso do pisão. Encurralada, salta por cima do Miguel | A arte agrada? O salto por cima é justo (dá para ficar parado embaixo)? O laser sai da ponta do rifle certo? 🎨🎮 |
| 2026-12-05 | Girafa: arena larga (a câmera anda e puxa para o lado dela), poleiro alto em cada canto e degraus finos no meio. Novo ataque: sobe no poleiro, atira 3 vezes (5 furiosa) e desce; o Miguel precisa subir nos degraus para acertá-la | Subir nos degraus é fácil? Dá para acertar e desviar lá de cima? 3 tiros no poleiro é muito ou pouco? A câmera puxando incomoda? 🎮 |
| 2026-12-05 | "Zoom out": o jogo inteiro passou para 640×360 (vê ~33% a mais; janela 1280×720). Arena do Tigre mais larga e mais alta, Girafa e sala de teste com mais céu, HUD reposicionada | Tudo cabe bem na tela? O Miguel ficou pequeno demais? A luta do Tigre na arena maior ficou fácil? 🎮 |
| 2026-12-05 | Câmera da Girafa volta a seguir só o Miguel; barra e nome do chefe presos à borda direita da tela (aparecem em qualquer resolução) | Reabrir o projeto no Xogot depois de atualizar (a resolução nova só vale ao reabrir). A barra da Girafa aparece? 🎮 |
| 2026-12-05 | Forma Girafa em greybox (prêmio da Girafa): pula mais alto, corre um pouco mais devagar. **Rifle**: segure tiro para mirar (laser), cima/baixo ajustam até 45°, solte para um tiro que atravessa inimigos (4 de dano, recarga 0,6 s). **Periscópio**: segure L/G (especial) e a câmera desliza 240 px para a frente (com cima, para o alto). Tag `long_shot` | Vencer a Girafa, trocar com C/Q até o retângulo amarelo. A mira é fácil de controlar? Recarga e dano bons? O periscópio ajuda a ver longe? Pulo alto demais? 🎮 Arte (capacete laranja/creme com manchas e chifrinhos) vem depois 🎨 |
| 2026-12-05 | Chefe Morcego em greybox (4º chefe): voa ao lado do Miguel, leque de ondas sonoras que atravessam paredes, rasante em "V" (sair da linha depois do aviso vermelho escapa), pousa a cada 2 rasantes; furioso solta enxame de morceguinhos. Sala nova `room_boss_bat` (porta na Girafa depois de vencê-la) com 2 degraus para atirar nele | Vencer a Girafa e seguir pela porta à direita (ou abrir `room_boss_bat.tscn` direto). Dá para ler o rasante? As ondas são fáceis de desviar? O pouso dá tempo de bater? Enxame chato demais? Vida 32 está boa? 🎮 Arte vem depois 🎨 |
| 2026-12-05 | Forma Girafa com arte (PixelLab, 4 gerações): capacete creme com manchas, chifrinhos e óculos laranja; parada, corrida, pulo, queda, parede, dano e dash | Trocar para a Girafa (C/Q) e correr, pular e deslizar na parede: a arte agrada? Ficou bem diferente do Tigre? 🎨 A pose de mira com o rifle vem depois |
| 2026-12-05 | Correção: no Xogot a ação `special` (L/G) não existia e a Forma Girafa dava erro no periscópio. Agora o jogo cria sozinho as ações que faltarem (tiro, golpe, especial, pausa) | Atualizar no Xogot, trocar para a Girafa e segurar L/G: o erro sumiu e a câmera desliza? |
| 2026-12-05 | Forma Girafa: pescoço periscópio animado. Segurando L/G parado, o pescoço estica e o capacete sobe enquanto a câmera desliza; ao soltar, desce (feito por código, sem gastar geração) | Na Girafa, segurar e soltar L/G: o pescoço subindo ficou legal? Muito rápido ou devagar? Alto demais? 🎨🎮 |
| 2026-12-05 | Periscópio: o Miguel não some mais da tela perto da parede (fica a 56 px da borda); pescoço e câmera mais lentos | Segurar L/G perto da parede e no meio da arena: o Miguel continua visível? A velocidade ficou boa? 🎮 |
| 2026-12-05 | Forma Girafa com rifle (PixelLab, 1 geração): parado e mirando (J/V), o Miguel segura um rifle longo cinza com faixas laranja, como o da chefe; o laser e o tiro saem da ponta do cano | Na Girafa, segurar J/V parado e soltar: a pose com o rifle agradou? O tamanho do cano está bom? 🎨 Poses inclinadas (mirando para cima/baixo) e no ar vêm depois |
| 2026-12-05 | Rifle da Girafa: se materializa na mão ao mirar (borda de energia da mão até a ponta) e some depois do tiro; gira junto com o laser em passos de 15° (7 posições, feitas por código, sem gastar geração); a pose de mira vale também no ar | Na Girafa, segurar J/V e girar com cima/baixo: o rifle acompanha o laser? O efeito de aparecer/sumir agrada? Passos de 15° ficaram bons ou preferia mais suave? 🎨🎮 |
| 2026-12-05 | A pasta `reference/` (artes de conceito e fontes, ~18 MB) saiu de dentro do projeto Godot para a raiz do repositório: o projeto ficou com ~2 MB por causa do limite de tamanho do Xogot gratuito | No Xogot: apagar o projeto e clonar de novo; ele abre e roda? |
| 2026-12-05 | Chefe Morcego com arte (PixelLab, 9 gerações): robô-morcego fêmea do conceito 1, pairando com as asas batendo, mergulho com as asas fechadas e agachada quando pousa; voa um pouco mais alto (y 110) porque a arte é maior | Lutar contra o Morcego: ela ficou bonita no jogo? O tamanho assusta do jeito certo? Do chão o tiro passa por baixo dela e do degrau acerta? 🎨🎮 |
| 2026-12-05 | Morcego: chegada como míssil. Ela entra pelo alto na diagonal, de asas fechadas, freia e abre as asas antes da luta (3 gerações: 2 tentativas de pose de cabeça para baixo descartadas + a animação de abrir as asas) | Entrar na sala do Morcego: a chegada impressiona? Rápida ou lenta demais? 🎨🎮 |
| 2026-12-05 | Forma Morcego (`echo`) em greybox (retângulo roxo; arte da meia máscara em andamento): o tiro vira **grito sônico** (onda rosa-violeta que abre e some perto, 2 de dano, no máximo 2 na tela e 0,35 s entre gritos); carga média = grito maior; **carga máxima solta uma revoada de 5 morceguinhos** em leque que vão atrás do inimigo mais perto. Pula um pouco menos, cai mais devagar e tem 2 dashes no ar. Liberada ao vencer o Morcego | Vencer o Morcego e trocar com C: o grito é gostoso de usar? Alcance curto demais? A espera entre gritos incomoda? A revoada é forte demais (5×1 de dano)? 🎮 |
| 2026-12-05 | Forma Morcego: **rasante** no especial (L/G, no chão ou no ar): mergulha em "V" para a frente e sobe, intocável e dando 3 de dano em quem estiver no caminho, um por pulo. Grito e morceguinhos agora vermelhos | Na Forma Morcego, apertar L/G no ar perto de um inimigo: o "V" é fundo/rápido o bastante? Dá para atravessar o chefe sem tomar dano: forte demais? 🎮 |
| 2026-12-05 | Forma Morcego com arte (PixelLab, 4 gerações: 2 opções da pose base + 2 folhas): meia máscara com orelhas de morcego, visor e linhas vermelhas; boca feita por código, que abre no grito | Trocar para a Forma Morcego: o visual agradou correndo, pulando e na parede? A boca abrindo no grito aparece? 🎨 |
| 2026-12-06 | **Fase de entrada** `room_city_01` (agora é a primeira tela do jogo): cidade em ruínas de 2560 px com piso de concreto e vigas de metal (textura desenhada por código), postes de luz, entulho, 6 soldados, 3 **torres** novas e um buraco; a câmera não sai da fase e a porta no fim leva ao Tigre. **Torre (2.6):** gira o cano para o herói quando ele está perto e à vista, acende a ponta laranja como aviso e atira (2 de dano, 5 de vida). O texto de debug em cima do herói ("Idle") sumiu | Abrir o jogo e atravessar a fase até a porta: as torres são justas (dá tempo de ver o aviso)? Muitos ou poucos inimigos? O piso e os postes combinam com o fundo? 🎨🎮 |
| 2026-12-07 | Movimento e efeitos do Miguel: wall-jump até 0,1 s depois de soltar a parede, correção de quina (4 px), flutuada no topo do pulo segurando o botão, queda rápida segurando baixo; poeira, faíscas na parede, rastro no dash/rasante na cor da Forma; câmera que olha à frente com folga vertical; tremor de tela e hit-stop curto ao tomar dano e em golpe forte | Pular, cair segurando baixo, soltar a parede e pular, bater a cabeça na quina: está mais gostoso? A câmera ao virar e pular incomoda? Tremor e congelada do golpe: fortes ou fracos? Os efeitos nas 4 Formas 🎮🎨 |
| 2026-12-07 | Tela de título, menu de pausa, fase de entrada com TileMap (16×16), nova ordem de inimigos e cenário (carros, lojas com janelas acesas, placas, grades, poças), aviso de controles que some (2 gerações da PixelLab) | Abrir o jogo: título com JOGAR/SAIR (setas + Z/Enter, ou clique). Jogar a fase até a porta: o ritmo soldado → torre → combinações está bom? Esc/P/Start pausa: Continuar, Recomeçar sala, Voltar ao título. O aviso de teclas no topo some depois de uns segundos? 🎨🎮 |
| 2026-12-07 | Chefes mais legíveis e com impacto (9 gerações da PixelLab): poses de garra e canhão no ombro do Tigre, mira e salto da Girafa, grito do Morcego; brilho de aviso antes de cada ataque; linha de mira que trava no rasante do Morcego; chegada do Morcego com rastro de míssil; tremor de tela; derrota com explosões; sem dano de contato na apresentação | Tigre furioso: dá para pular o tiro baixo (canhão no quadril) e pousar antes do alto (canhão no ombro)? Trava do rasante (0,18 s) e do laser da Girafa (0,35 s) justas? Poses novas (garra, grito, mira) e explosões da derrota agradam? 🎮🎨 |
| 2026-12-07 | Tigre sem canhão: **pisão** que solta uma onda âmbar pelo chão (furioso: dois seguidos) e movimento vivo (respira com a cauda, vira com reação, investida que arranca e freia escorregando, salto que assenta, garra com preparação e recolhida, rugido na apresentação). Arte nova sem o canhão (16 gerações) | Pular a onda do pisão (furioso: dá para pousar antes da segunda?); investida, virada, salto; as patas deslizam na corrida? (`run_stride`) 🎮🎨 |
| 2026-12-07 | Girafa sem "patins": trote novo com cascos plantados (patas no ritmo da velocidade, inclusive furiosa), aceleração e frenagem com poeira, agacha antes de saltar e assenta no pouso, transições parada↔mira e do pisão, virada deslizando, parado com cauda/pescoço, mira sem pulinho (3 gerações) | Velocidade do trote (120, furiosa 150), aceleração/frenagem, tempos de antecipação e pouso 🎮; cascos sem patinar, transições 🎨 |
| 2026-12-07 | Morcego com voo vivo: pairar com peso, inclinação e batida de asas; rasante com antecipação, aceleração e curva de saída; pouso com poeira e decolagem com impulso; grito e enxame com antecipação; queda com peso na derrota (18 gerações) | Peso do voo (`hover_accel`), tempos do rasante e do pouso 🎮; inclinação de 7° (agrada ou fica "tombada"?), asas, poeira 🎨 |
| 2026-12-08 | 2.14 Botões de toque: direcional que segue o polegar (esquerda), pulo/dash/tiro/golpe/especial/Forma (direita) e pausa (canto de cima); aparecem no primeiro toque e somem com teclado/controle | No iPad (navegador e Xogot): tamanho e posição, correr + pular + atirar juntos, segurar o tiro (carga), wall-slide, mira da Girafa, periscópio, deslizar do tiro para o pulo, pausa por toque 🎮 |
| 2026-12-08 | 2.8/2.9 Transição, checkpoint e save: fade entre salas mantendo Forma e vida; farol do pai no meio da fase; morrer (e "Recomeçar sala") volta ao checkpoint, na arena recomeça a luta; CONTINUAR no título | Atravessar fase → Tigre com outra Forma e vida baixa; morrer antes e depois do checkpoint; fechar o jogo e CONTINUAR. Duração do fade e espera ao morrer 🎮; visual do farol 🎨 |
| 2026-12-08 | 2.11 Área do Tigre: 5 salas entre a fase e o Tigre (avenida das torres, poço com escalada, telhados com cratera, túnel, prédio da arena) + sala secreta com cápsula de vida máxima (0 gerações) | Jogar da fase até o Tigre; escalada do poço (03), vãos dos telhados (04), vigas do prédio (06), quantidade de inimigos 🎮; vencer o Tigre, voltar à parede rachada da 03, quebrar com a investida da Forma Tigre e pegar a cápsula (a barra cresce); visual greybox dos prédios 🎨 |
| 2026-12-09 | Golpes próprios das Formas Girafa (pescoço chicote: chicote por cima, de baixo para cima, cabeçada e giro no ar) e Morcego (Asas-lâmina: asa da frente, asa de trás, giro com as duas asas e giro no ar), cada golpe com pose do corpo; herói renomeado para Miguel Zane; atualizador do Xogot acerta a cena principal (7 gerações) | Golpe (K/F) na Girafa e no Morcego, no chão e no ar 🎨; ritmo e força em `data/attacks/neck_*.tres` e `wing_*.tres`, cabeçada da Girafa, giro do Morcego acertando atrás 🎮; no Xogot, atualizar 2 vezes e rodar o projeto (deve abrir no título) |
| 2026-12-09 | Forma Morcego com asas sempre dobradas nas costas (golpes desdobram e dobram; rasante com animação própria de asas abertas) e Forma Tigre com garras mais longas e combo mais lento e fluido (3 golpes: descendo, subindo, X com avanço; cambalhota no ar) (3 gerações) | 🎨 asas dobradas no movimento, abrir e fechar nos golpes, rasante; 🎮 ritmo do combo do Tigre (`data/attacks/claw_*.tres`), avanço do X e alcance contra soldados; 🎨 tamanho das garras e rastro |
| 2026-12-09 | Chefe Morcego menor (62,5%): arte reduzida por código, colisão, voo, rasante e pouso ajustados (0 gerações) | 🎨 a arte menor ficou limpa (rosto, asas no grito)? 🎮 a luta respira? Do chão o tiro passa por baixo, do degrau acerta; rasante e pouso com os pés no chão |
| 2026-12-09 | Forma Tigre 2: tiro "garra arremessada" (normal + X carregado que atravessa, poses próprias), especial escalar paredes (sobe, desce, sobe na borda), parede lisa e segredo da 03 pela chaminé lisa; quebrar paredes saiu do Tigre (vai para o Rinoceronte) (5 gerações) | 🎮 subir a chaminé lisa na 03 com a Tigre (segurar especial + cima); Base e Girafa não sobem; velocidade da escalada (90 sobe / 150 desce); tiro normal e carregado; texto do especial na pausa |
