# My Hero Son: visão do jogo

> Documento curto que define **o que** é o jogo e **até onde** ele vai. O `CLAUDE.md` diz **como** construir. O `ROADMAP.md` diz **em que ordem**.
> Itens marcados com ❓ ainda dependem de uma decisão do dono. O resto já foi decidido (dez/2026).

## 1. Em uma frase
Um metroidvania 2D em que Miguel, reconstruído pelos pais cientistas, enfrenta chefes animais e ganha as Formas deles para buscar justiça pela família.

## 2. História (base)
- Os pais de Miguel são um casal de cientistas. Depois do atentado, os dois reconstroem o filho como um **robô ciborgue**.
- Miguel é o herói jogável. Os pais o ajudam a enfrentar os responsáveis a partir do QG.
- A história se passa em outro mundo. A cidade tecnológica tem torres, vias suspensas e um planeta com anéis no céu.
- **Vilão: uma organização terrorista** que lucra com exércitos privados, drogas sintéticas e jogos de azar. Os soldados robôs e os chefes animais (híbridos de máquina) são produtos dela. ❓ Nome da organização e do líder (o chefe final).
- **Rival: rival que vira aliado.** Outro menino meio ciborgue, criado pela organização. Enfrenta o Miguel como mini-chefe recorrente e, no fim, muda de lado. Espelho do Miguel: o que ele seria sem o pai.
- **Família e QG.** Do laboratório, os pais enviam informações e reforços ao Miguel e melhoram os equipamentos dele. A mãe tem cabelos cacheados em ruivo escuro, com reflexos acobreados. A referência visual é `my-hero-son/levels/hq/pais_miguel.png`.
- **Tom: sério e dramático.** Perda, vingança contra justiça, o que restou de humano no Miguel. Sem violência gráfica: a carga vem da história, não do sangue (pixel art, robôs).

## 3. Pilares (o que nunca pode faltar)
1. **Controles precisos e rápidos:** correr, pular, dash e parede no estilo dos clássicos de ação.
2. **Transformações:** cada chefe derrotado vira uma Forma com visual, física e habilidades próprias.
3. **Exploração:** um mundo conectado em que as Formas abrem caminhos novos.
4. **Coração:** a relação de Miguel com os pais. O jogo é uma homenagem.

## 4. Herói
- **Nome: Miguel Zane** (era Max até dez/2026). No texto do jogo e nos documentos: "Miguel".
- **Ataque: os dois.** Tiro do braço (com tiro carregado) para distância e golpe corpo a corpo para perto. Cada Forma pode trocar ou turbinar esses ataques.
  - **Canhão da Forma Base** — Ao atirar, a mão direita se recolhe e o antebraço vira um canhão. Ao segurar o tiro, Miguel mantém o braço erguido e a energia se concentra na boca do canhão. O recuo é visual.
  - **Plasma** — Com o módulo padrão, o tiro simples causa 1 PV de dano. A carga média fica dourada aos 0,45 s e causa 2 PV. A máxima fica azul aos 1,20 s, causa 4 PV e atravessa inimigos.
  - **Corpo a corpo na Forma Base.** Miguel saca a katana de energia das costas.
  - **Combo de 3 golpes no chão.** Miguel corta na diagonal para baixo, gira o fio para dentro na altura da cintura e firma as duas mãos no cabo. No último golpe, dá uma passada mais longa e lança o corpo para a frente num arco descendente até o chão. No ar, gira a katana em volta do corpo.
- Movimentos base: correr, pular (altura variável), dash (chão e ar), wall-slide, wall-jump.

## 5. Chefes e Formas
Há conceitos de 19 temas em `reference/bosses/`: morcego, abelha, borboleta, capivara, cobra, águia, peixe, raposa, girafa, leão, louva-a-deus, sereia, urso-polar, rato, rinoceronte, porco samurai, aranha, tigre e lobo.

- **Versão 1.0: 5 chefes / 5 Formas** (jogo pequeno, ~1–2 h). Os outros conceitos ficam guardados para expansões ou inimigos especiais.
- **Chefes da 1.0: Tigre, Águia, Rinoceronte, Morcego e Girafa.** Cada Forma tem uma habilidade de exploração:

| Chefe | Forma | Habilidade de exploração (tag) | Ideia de combate |
|---|---|---|---|
| Tigre | Tigre (garras laser âmbar: garra descendo, subindo e corte em X + cambalhota no ar; tiro "garra arremessada", carregado vira um X que atravessa; especial: escalar paredes) | `wall_climb` (crava as garras e sobe paredes lisas; quebrar paredes ficou para o Rinoceronte, dez/2026) | robô bípede: pisão com onda pelo chão, garras, salto; de vez em quando cai sobre as 4 patas para uma investida |
| Águia | Águia | `glide` (planar) | ataque em mergulho |
| Rinoceronte | Rinoceronte | `heavy` + `break_blocks` (pesado: afunda em plataformas frágeis, ativa placas de pressão, resiste a empurrões; a chifrada/dash arrebenta paredes de rocha) | **minerador** que tomou a mina da cidade: chifre-broca, investida que arrebenta paredes, onda de choque ao pousar, pedras caindo do teto |
| Morcego | Morcego | `echo` (revela paredes falsas e caminhos escondidos) | robô humanoide com asas mecânicas, voador que mergulha: paira ao lado do herói, solta leque de ondas sonoras que atravessam paredes, dá rasantes em "V" e de vez em quando pousa (vulnerável); furioso, solta um enxame de morceguinhos que perseguem e estouram |
| Girafa | Girafa | `long_shot`: **rifle de precisão** (segurar o tiro mostra a mira laser, cima/baixo mudam o ângulo até 45°, soltar dispara um tiro que atravessa inimigos e vai longe) e **pescoço periscópio** (segurar o especial desliza a câmera para a frente ou para cima, para ver longe). Pula mais alto e corre um pouco mais devagar | centauro-robô: corpo de girafa de patas compridas e tronco de robô com rifle. Atiradora do alto: laser de mira segue o herói, trava e dispara (sair da linha depois da trava); de perto empina e pisoteia, depois trota para longe; furiosa dá rajada de 3 tiros e o pisão solta ondas de choque |

- **Visual das Formas:** o Miguel continua reconhecível; cada Forma muda armadura e capacete (Tigre: capacete fechado prata e laranja com visor âmbar e orelhinhas, listras laranja na armadura grafite).

A ordem dos chefes é livre (estilo Mega Man), mas o mapa deve ter caminhos que sugerem uma ordem natural.

## 6. Mundo
- Salas conectadas (uma cena por sala), mapa revelado ao visitar.
- **Áreas:** 1 área inicial (tutorial) + 4 áreas (uma por chefe) + 1 área final (vilão). Total: 6.
- **Área do Tigre: cidade à noite em ruínas** (prédios destruídos, outdoor quebrado, lua), lembrando o atentado (dez/2026). Ela termina num **pedaço da cidade tomado pela selva** (ruínas engolidas por árvores, raízes, cipós, neblina verde), onde fica a arena do Tigre. A clareira da selva tem um **subchefe: a Planta-mãe** (dez/2026, escolha do dono), uma planta monstro enraizada, mãe das plantas cuspidoras: só leva dano com o núcleo aberto depois de cada ataque; cipó rasteiro, cipós do alto e chuva de sementes; furiosa, faz nascer cuspidoras. Vencida, a passagem para o portão da selva fica aberta para sempre.
  - **Campanha na Dev** — [Jungle Royale Casino](JUNGLE_ROYALE.md). Da Recepção ao Cofre, as cinco salas atravessam um cassino tomado pela vegetação até o Santuário do Tigre. A Planta-mãe assume a identidade de Rainha de Copas no Jardim Imperial. Os identificadores da Selva permanecem para preservar os saves.
- **Visual do Rinoceronte:** fiel ao conceito 2 do dono (robô branco, grafite e laranja, chifre pontudo para cima, sem broca no focinho), com **braços de broca** (ideia do dono). Ataque com eles: **cavar** (afunda, vai por baixo da terra até o herói e sai rasgando o chão; saia de cima quando o chão tremer).
- **Área do Rinoceronte: a mina da cidade** (dez/2026, ideia do dono). O Rinoceronte é um minerador que tomou a mina de onde saem os minérios raros usados no dia a dia da população. Ele está minerando uma **pedra rara usada para fazer armas e bombas** que fortalecem o exército do inimigo (dez/2026, ideia do dono). Inimigos: **mineiros robôs** e **escavadeiras monstro**. Entrada pela passagem subterrânea da cidade (`room_city_05`). Na luta, as pedras que caem do teto trazem cristais azuis desse minério e há caixotes de explosivos na arena.
- **Visual da Águia:** fiel ao **conceito 1** do dono (`reference/bosses/eagle/eagle_concept_01.jpeg`: cabeça branca de águia, asas escuras com detalhes dourados, corpo creme e grafite), escolha do dono (dez/2026).
- **Forma Águia** (dez/2026, escolha do dono): capacete fechado branco com bico laranja estilizado no visor e olho azul, armadura grafite com detalhes dourados e asas mecânicas escuras dobradas nas costas. Tiro: **penas-lâmina** (carga = leque). Golpe: **garras nos pés** (chutes em arco; no ar, mergulho de garras para baixo). Especial: **planar** segurando (`glide`).
- **Forma Rinoceronte** (dez/2026, escolha do dono): o Miguel fica **maior, brutamontes** (~1,25x): capacete fechado branco/grafite com chifre pontudo para cima (como o chefe, conceito 2), visor laranja, ombreiras e peitoral grandes, braços grossos. Tiro: **broca giratória lançada** (lenta, atravessa e quebra blocos rachados; carga = broca grande). Golpe: **socos pesados** (combo lento de 3, o último um soco no chão com onda). Especial: **investida com o chifre** que quebra blocos (`break_blocks`) e empurra. Pesado (`heavy`).
- **Área da Águia: base aérea** do exército do vilão (dez/2026, escolha do dono): hangar, pista, aviões e dirigíveis; é de lá que saem os ataques aéreos. A arena fica no alto (pista ou dirigível).
- **Agapórnis ciborgue** (dez/2026, ideia do dono, inspirado no agapórnis dele; fotos e vídeo em `reference/bosses/lovebird/`): monstro **gigante** do mal que solta mísseis e atira lasers; a **bicada** é obrigatória e é um baita ataque (pedido do dono). Visual **A, "pássaro blindado"** (escolha do dono): silhueta e cores do agapórnis dele, com placas de metal, olho vermelho de cara de mau (sem o anel branco, escolha do dono), bico de agapórnis rosa-salmão em gancho com a ponta creme (redesenhado por código), garras de metal e lançadores de mísseis. **Não dá Forma ao Miguel**; vencê-lo **abre caminho** para progredir. A luta é uma **fase inteira de perseguição**: o Miguel vai atrás dele (ideia: de moto, `reference/vehicles/bike/`) e no fim ele para numa arena para lutar. Em discussão: o visual (primeiro), o estilo da perseguição (moto no chão com tela andando, recomendado; moto voadora; a pé) e onde ele entra no mapa.
- **Porco samurai e Macaco ninja** (dez/2026, pedido do dono): uma **arena de chefe nova com os dois**. O Porco segue o conceito do dono (`reference/bosses/samurai_pig/`; versão limpa da PixelLab, sem as gotas da espada, em `samurai_pig/gen/base.png`); o **Macaco** é novo: ninja-robô ágil da mesma equipe (armadura grafite e vermelha, kunai, cauda), opção 1 da PixelLab deixada **mais robótica** a pedido do dono; escolhida a versão **B** (crânio de aço, uma lente vermelha, mandíbula de metal, cauda de segmentos), com pés e orelha de metal por código (`reference/bosses/monkey/gen/base.png`). **Lutam juntos ao mesmo tempo** (confirmado pelo dono) (porco no chão com a espada, macaco no alto jogando kunais; quando um cai, o outro fica furioso). Prêmio: talvez habilidades em vez de Forma (a decidir depois). **Lugar (dono, dez/2026):** eles estão **tomando a cidade** e ocupam lugares estratégicos: a dupla tomou a **central da polícia** e fez os policiais de **reféns**, usando **porcos e macacos robôs menores** (inimigos comuns da área). A arena da dupla fica na central. **Reféns (dono):** o Miguel **salva 4 ou 5 policiais no caminho** (objetivo extra, gravado no save, como as cápsulas). Cada refém salvo **ajuda na luta da dupla** (aparecem na arena e dão apoio: cápsulas de vida, tiro que quebra a guarda do porco), e salvar **todos** dá um prêmio extra (a decidir). Entrada por uma porta na **avenida das torres** (`room_city_02`), **aberta desde o começo** (a dupla pode ser o 1º chefe); **visual próprio de delegacia**. Design completo em `docs/superpowers/specs/2026-12-16-central-policia-design.md`. **Status (dez/2026): feito e jogável.** Salas `room_police_01–05` e arena `room_boss_police`, os 5 reféns (2 escondidos: um pede a escalada do Tigre, outro a investida/broca do Rinoceronte), porquinhos e macaquinhos, Porco samurai com movimento e golpes novos (arte de lado) e Macaco ninja com a pose base parada. A luta é vencível com 0 reféns. **Em aberto:** prêmio de salvar os 5, recompensa da dupla (habilidade em vez de Forma?) e animação do Macaco.
- **Área da Girafa** — Miguel invade a [Torre Vértice](TORRE_VERTICE.md), hotel que serve de sede à organização do vilão. À noite, sobe do saguão pelas suítes, pelo poço do elevador, pelos andaimes da fachada com vento forte e pela cúpula de segurança. Enfrenta a Girafa no heliponto. Cabines ligam os setores. Portas minadas, serras e carrinhos de malas sabotados guardam o percurso. Os apoios finos cedem sob os pés e se recompõem depois da queda.
- Inimigos comuns: soldados robôs (`reference/enemies/`).
- **Cão ninja do QG.** O companheiro inspirado em `reference/allies/dogs/dogs_concept_03.jpeg` tem pelo marrom-chocolate e focinho creme. Corre até Miguel, senta e dá a pata. Fica no laboratório e deixa a pista de treino livre. A participação dos cães nas missões fica para depois.
- **Apoio dos pais em teste.** Na saída pelo mapa, a mãe transmite uma orientação. O pai envia uma cápsula se Miguel estiver com até um terço da vida. A entrega é única por saída e recupera 4 PV ao ser recolhida. A reserva passa pelas portas comuns e termina na entrega, na morte, na entrada de uma arena ou no retorno ao QG.

## 7. Escopo
- **Duração da 1.0: ~1–2 h.**
- Plataformas: PC (Windows), navegador e iPad (Xogot).
- Controles: teclado, controle e **toque na tela** (botões virtuais, para jogar no iPad sem teclado).

## 8. Marcos
1. **Protótipo de movimento:** herói com física completa e sala de teste. *(quase pronto)*
2. **Fatia vertical:** uma área curta com inimigos, vida e dano, um chefe (Tigre), ganho da Forma e um caminho que só ela abre. É o "jogo em miniatura" para validar a diversão.
3. **Versão 1.0:** todas as áreas, chefes, mapa, save, menus, som e música.
