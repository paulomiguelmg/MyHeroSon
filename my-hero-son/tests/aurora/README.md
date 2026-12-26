# Aurora · campanha 2D

Abra `my-hero-son/project.godot` no Godot 4.8 e pressione F5. Depois da abertura, escolha **Jogar**. Para abrir direto a primeira rua use F6 em `res://levels/rooms/room_city_01.tscn`. A antiga cena de teste herda essa sala.

A Forma Base usa os sprites do Aurora em toda a campanha. A Rua 01 e a Avenida das Torres compartilham o céu, a chuva e os reflexos. O combo terrestre usa os recursos `data/attacks/aurora_slash_*.tres`. A versão jogável anterior está na branch `backup/miguel-pre-aurora` (1252d6c).

## Abertura em anime · corte provisório 2

A cena inicial `res://ui/menus/intro_screen.tscn` toca `res://assets/video/opening.ogv` (17,46 s, 1280 × 720, 24 fps). O trecho de ação já inclui música e efeitos juntos. Ambos seguem o volume de **Música** salvo na pausa.

1. Assista sem pular. Entre 2,5 e 5,5 s, a esquiva corta para a garra no piso e Miguel reaparece de perfil, sem voltar para trás da mão. Confira o impacto perto de 6,3 s e a transição para a moto em 9,5 s.
2. No fim, o motor deve dar lugar à música do título. Repita usando **Pular**, uma tecla, um botão do controle ou um toque. O jogo deve parar o vídeo e ficar no título, sem confirmar **Jogar** com o mesmo comando.
3. Escolha **Jogar**, entre na Cidade e visite o QG pela pausa. Volte à Cidade pelo mapa para conferir o rádio da família.

## QG da família

Na Cidade, aperte Esc e escolha **Ir ao QG**. Para abrir a sala isolada, use F6 em `res://levels/rooms/room_hq.tscn`. A visita ao QG preserva o último farol. O mapa leva à entrada de cada região já visitada ou ao checkpoint da campanha.

Espere oito segundos junto à entrada. O pai deve examinar a ferramenta e ajustar os óculos. A mãe consulta o tablet e toca o comunicador. O cão ninja corre até Miguel, dá a pata e muda de lado. Atravesse a sala até o alvo e volte. Confira se os pais interrompem o trabalho ao receber Miguel, se as botas ficam firmes no piso e se o cão acompanha a corrida sem bloquear o treino. Esc deve congelar os três até a retomada.

1. Vá para a esquerda e aperte ↑ ao lado do pai. Escolha **Carga rápida**. Na Forma Base, a carga máxima deve ficar pronta em 0,90 s e o limite deve cair de três para dois tiros simples. **Rajada** permite quatro, com carga de 1,50 s. **Padrão** restaura três e 1,20 s. As outras armas conservam os próprios dados.
2. Ataque o alvo da direita com J e K. O mostrador deve somar o dano dos dois ataques. Depois de 2,5 s sem acertos, o próximo ataque abre uma sequência nova e mantém o recorde da visita.
3. Aperte ↑ junto à mesa holográfica da mãe e selecione **Desafio de precisão**. O primeiro acerto inicia a contagem de 15 segundos. O objetivo é causar 20 de dano. Esc deve fechar o mapa sem abrir a pausa ao mesmo tempo.
4. Retome a campanha pelo mapa. Confira o farol, a Forma e o módulo escolhido. Ao iniciar uma partida nova, mudar o módulo antes do primeiro salvamento deve preservar o arquivo da partida anterior.

O teste `res://tests/test_hq.tscn` usa um arquivo próprio para validar a migração de saves, as estações, a pontuação e os destinos. Para a conferência visual, use o tamanho de jogo de 640 × 360. As duas figuras devem ficar inteiras no chão e os retratos nos painéis devem manter o ruivo escuro da mãe e os cabelos grisalhos do pai.

## Contato com inimigos

Use F6 em `res://levels/rooms/room_city_02.tscn`. Encoste no primeiro Vigia antes da investida. A barra deve passar de 16 para 15 PV com recuo de cerca de 9 px. Em uma nova tentativa, pare a 62 px dele e espere o soco. O golpe tira 2 PV e lança Miguel. Aproxime-se na recuperação para contra-atacar sem dano de contato. A torre só machuca com o tiro. Na Sala 03, atravesse a patrulha de um Falcão e compare com o mergulho.

O teste `res://tests/test_enemy_walker.tscn` confere o toque pelas costas, a prioridade do golpe simultâneo e a estocada. Os testes da Mina e da Central verificam contato de 2 PV na escavadeira e 1 PV no porquinho, além das janelas de recuperação. Com 1 s de invencibilidade compartilhada, um toque anterior ao ataque protege o herói até esse prazo acabar.

## Apoio dos pais

No QG, aperte ↑ junto à mãe e escolha **Cidade / Avenida**. A mãe deve orientar Miguel uma vez, sem interromper seus movimentos. Entre em outra sala antes de receber a entrega e confira se a dica não se repete. Ao ficar com 5 PV ou menos de 16, pouse num trecho plano. O pai avisa pelo rádio e a cápsula verde cai perto de Miguel. A vida só deve subir quando ele tocar nela. A cápsula dura oito segundos e recupera quatro pontos.

Volte a perder vida. O pai só pode enviar outra cápsula depois de uma nova partida pelo mapa. Confira também a pausa, a morte e a entrada na arena do Tigre. O teste `res://tests/test_hq.tscn` cobre os seis destinos iniciais do mapa e a entrega na Cidade.

## Corrida

O ciclo de 32 poses cobre 64,8 px (2,4 unidades do modelo × 27 px). A 135 px/s, dura 0,48 s. A fase segue a distância horizontal percorrida após a colisão e continua ao alternar entre corrida e tiro. Ao encostar em uma parede, as pernas e o som dos passos param.

Execute `godot --headless --path my-hero-son res://tests/test_hero_attacks.tscn`. O teste lê a sola de cada bota nos dois atlas durante o apoio, confere a fase nas duas direções com troca de tiro e verifica a parada na parede. A tolerância de 0,6 px vale para as poses amostradas na distância ideal. No jogo a 60 Hz, o corpo avança 2,25 px por atualização e cada pose representa 2,025 px. Confira também a oscilação residual em vídeo com a câmera fixa.

## Katana tecnológica

Dê três toques em **K**. Nas costas, o pomo vermelho fica acima do ombro e o emissor azul fica encaixado para baixo. Miguel o alcança antes de acender a lâmina e o guarda na recuperação. O primeiro corte desce na diagonal para fora. No segundo, Miguel gira o antebraço para orientar o fio para dentro, roda o tronco e varre a altura da cintura. A ponta continua o corte enquanto o cotovelo volta a dobrar e termina do lado oposto. Ao pressionar K pela terceira vez, Miguel arma a katana junto ao ombro, segura o cabo com as duas mãos e desfere o corte descendente com avanço. A retomada não tem rastro nem dano. Contando do zero a 60 Hz, as janelas de dano são 6–10, 4–9 e 11–15. A pausa de impacto pode prolongar uma pose. A animação usa 24, 22 e 32 poses, respectivamente. O teste com alvos a 31 px à frente e 18 px atrás verifica o dano acumulado de 2, 4 e 8 só à frente, nas duas orientações. O giro aéreo mantém a própria área de dano.

No combo terrestre, a luva abre na aproximação, envolve o cabo e volta a abrir ao soltar. O GLB tem uma articulação comum aos quatro dedos. O gerador cria duas poses de fechamento na própria malha da luva e desativa os adornos de dedos do cabo. O encaixe fica fixo na mão direita durante a pega, inclusive com a lâmina apagada. O gerador verifica a transformação completa após a pose, a flexão do punho e a distância até a mão de apoio quando ela segura o cabo. Em `slash_3`, o pomo recua para dar espaço à outra luva. O gerador verifica o contato das duas mãos do quadro 6 até o 19, inclusive durante a descida. A mão esquerda solta o cabo na recuperação. Use `python3 .agents/skills/myheroson-dev/scripts/empunhadura.py punho.png` na raiz para comparar as articulações sem precisar gerar novos sprites.

A lâmina aberta mede 4,56 unidades na base e 4,10 no meio. O chanfro da ponta começa a 84% do comprimento. O gerador preserva as posições do emissor e da ponta, reduz a curvatura no recolhimento e registra o arco para o brilho acompanhar o fio. Confira a saída do cabo nas poses 0 a 5 do primeiro golpe e o encaixe nas poses 26 a 31 do terceiro, contando a partir de zero.

Para avaliar o movimento, compare os quadros 3, 7, 11, 13 e 16 do terceiro golpe com o chão fixo. O quadril avança, o peito inclina e o ombro conduz a mão até a extensão. A lâmina termina à frente da perna. Para separar os golpes, dê só dois toques e confira a saída em arco. Do quadro 3 ao 9 do segundo golpe, a ponta precisa se afastar mais de 16 px da reta que une as duas posições e recuar mais de 35 px depois da extensão. Até o quadro 10 ela deve cobrir mais de 78 px em largura e 75 px em profundidade. Confira o giro também sem rastro. A primeira diagonal desce mais de 62 px. No golpe final, o ombro desce mais de 13 px. O arco da ponta cobre mais de 98 px em largura e 80 px em altura. No giro, a lâmina deve ficar totalmente aberta do quadro 5 ao 16. O crescente é visual e ultrapassa a área de dano.

O terceiro golpe acelera até 0,15 s e freia até 0,25 s. Com espaço livre, Miguel avança 30 px a 60 Hz. O teste do Aurora confirma que só o último golpe alcança o alvo a 70 px e que o de 76 px fica intacto. Confira também o alvo fixo a 30 px em `test_movement`. O avanço deve parar antes de ultrapassar o alvo, mantendo os três impactos.

Para conferir o cotovelo, compare o fim de cada golpe com a entrada do seguinte e com a recuperação isolada. O gerador usa ângulos do braço, antebraço e katana no espaço do personagem. Ele verifica a projeção dos dois segmentos, a variação da flexão entre quadros consecutivos, a orientação do fio no contato e o encaixe na palma. O teste de transições confirma a ordem dos golpes. Veja também o vídeo, pois esse teste por si só não detecta uma dobra brusca.

## Origem da arte

A opção 04 usa cel shading pré-renderizado. O jogo carrega 243 quadros 2D em 16 atlas. Abra `res://tests/aurora/galeria.tscn` com F6 para inspecionar os dois grupos de animações. A página muda a cada três segundos e a direção inverte a cada seis.

O céu e o modelo articulado vieram do Mirante no commit `4cc5333`. O gerador calcula a posição das mãos, da lâmina e dos bocais das botas. A renderização ortográfica usa seis amostras por eixo para cada unidade lógica. O acabamento reduz para quatro, adiciona contorno e luz e remove as áreas transparentes externas. As margens de cada `AtlasTexture` restauram a célula virtual de 768 × 768. Com `sprite_density = 4`, ela ocupa 192 × 192 unidades e mantém os pés em (96, 128). A janela usa `canvas_items` para preservar detalhe acima de 640 × 360. O Tigre Solar usa densidade 2. As demais Formas usam densidade 1.

### Regenerar os sprites

Só a geração requer o Mirante importado, Godot 4.8 com saída gráfica e Python com Pillow, NumPy e SciPy. Na raiz do repositório, defina `MIRANTE` com o caminho absoluto de ZaneLab. Use uma pasta de trabalho nova.

```sh
OUT=$(mktemp -d)
mkdir "$OUT/poses"
godot --path "$MIRANTE" --fixed-fps 60 --script "$PWD/tools/aurora_render.gd" -- "$OUT/poses"
python3 tools/aurora_atlas.py "$OUT/poses" "$OUT/pronto"
```

Para regenerar só o combo, acrescente `--combo` ao final dos dois comandos. Nesse caso, copie apenas `slash_1.png`, `slash_2.png`, `slash_3.png` e o recurso `base_frames.tres` correspondente.

Na geração completa, confira as imagens antes de copiar os 16 PNGs para `my-hero-son/assets/sprites/aurora/` e o arquivo `base_frames.tres` para `my-hero-son/data/forms/`. Atualize os dois juntos, pois as regiões dos atlas dependem de cada recorte. Reimporte e rode as verificações abaixo.

## Verificações a partir da raiz do repositório

```sh
godot --headless --path my-hero-son --import
godot --headless --path my-hero-son res://tests/aurora/verificar.tscn
godot --path my-hero-son --fixed-fps 60 --write-movie aurora.avi --script res://tests/aurora/percurso.gd
```

O percurso reproduz os comandos durante 400 passos. As poses de parede e de dano ainda são estudos. O teste cobre o início da primeira rua, sem certificar as demais salas ou o desempenho em hardware de entrada.

## Rua em chamas

Na primeira visita, salte sobre o tambor e depois sobre a barricada. As três barricadas têm colisão. A primeira e a última ficam sobre concreto, com 64 px de altura total. A luz azul contínua marca a superfície de pouso. A faixa diagonal nos tambores indica fogo que causa 1 ponto de dano por contato, respeitando a invencibilidade. Os carros ao fundo continuam cenográficos. A Forma Base tem todos os movimentos necessários.

Antes da rampa, salte sobre o primeiro vigia quando ele se abaixar. Depois salte da borda quebrada e use o dash no ar ou pule durante um dash terrestre. Na volta, faça o mesmo. Na cratera, o fogo entre os carros tira 2 PV por entrada. A fumaça e as faíscas são visuais. Teste um salto curto, solte a direção e use a lateral seca para voltar à rua. Confira se só o motor atingido explode e se o HUD desconta o dano uma vez. O roteiro `cratera.gd` remove o primeiro soldado para isolar o impacto, volta à margem e repete a queda com 2 PV. Espera uma única morte e retorno ao início com a vida cheia.

Depois do segundo tambor, suba a Via Norte e toque o farol. Salte duas vezes sobre as três primeiras lajes. Só manter a direção faz Miguel cair. Observe as rachaduras na viga. Ao pisar, a fissura se abre e caem pedrinhas antes de a pista ceder. Espere em piso firme se precisar recuar até elas se recomporem. Nos vãos abertos, salte perto da borda e use o dash no ar. Para subir o primeiro pilar, aperte o pulo novamente ao encostar nele, mantendo a direção contra a parede. Depois da patrulha, combine um salto com dash e um salto normal para passar as cinco lajes e ativar o segundo farol. Cruze o segundo vão, passe pelos soldados e encadeie dois saltos com dash aéreo, pousando uma vez nas seis lajes finais para recarregar o dash. A linha laranja da torre trava antes de disparar. A primeira dá um tiro e as duas seguintes disparam em pares. Salte para sair da linha. Mude o ritmo quando o falcão marcar o ponto de mergulho. O vigia se abaixa antes de avançar. Tente interromper com o sabre ou passe por cima dele.

Confira [todos os postos novos da rua](../../../design/aurora-rua-inimigos.jpg). O teste `test_via_norte` confere os três faróis, o retorno da Cidade 02, o vigia derrubado de uma viga, o cancelamento da mira, a direção dos dois pulsos, a invencibilidade, a reação do vigia pelas costas, o cancelamento por recuo e a freada diante do falcão. Veja a [comparação no Godot](../../../design/aurora-via-norte.jpg) e o [trecho animado em câmera lenta](../../../design/aurora-via-norte.webp).

Depois da descida do viaduto há duas opções. Pela rua, passe pelo farol, salte sobre a carga e atravesse dois focos de incêndio em alturas diferentes. Por cima, salte da barricada para a viga acima do farol e use a sequência de vigas para passar sobre as chamas. Na rota alta, o vigia usa um soco curto. Salte da viga anterior antes da linha de mira. Na viga estreita seguinte, pule e use o dash aéreo sobre a bateria. Ao voltar pelo asfalto, pule o vigia antes do contêiner e o da entrada logo após a cratera. Quem quiser registrar o farol deve tocar a base dele. As rotas se reencontram depois da torre sobre a plataforma alta.

Para testar só os veículos no editor, abra uma das cenas abaixo e pressione F6. As três herdam a sala da campanha e mudam apenas a posição inicial. Repita com os efeitos sonoros desligados para avaliar o aviso visual.

- `res://tests/aurora/transito_rampa.tscn` começa antes da subida. Corra para a direita e salte sobre o cupê vermelho. Repita recuando até a barricada.
- `res://tests/aurora/transito.tscn` começa antes do carro familiar e do furgão. Salte para o topo do painel com a faixa azul ou passe por baixo e salte sobre o veículo. Confira se o veículo continua até romper o piso e cair. Na volta da Cidade 02 os carros vêm da esquerda.
- `res://tests/aurora/capotamento.tscn` começa depois do furgão. Corra para a direita, salte com Z antes da laje que cede sob o cupê e use X perto do alto do salto. Salte novamente na última laje. Cruze a divisa no ar e teste a volta. Repita deixando a laje cair para verificar o retorno ao farol.

Na câmera do jogo, confira se a roda traseira continua apoiada enquanto a frente desce, se a carroceria passa pela borda e se mantém o avanço no ar. No cupê, confira se a traseira sai de lado antes de o pneu prender na borda. As lanternas viram para a câmera durante a rolagem lateral. O teto bate, o carro quica e explode. A área de dano acompanha a silhueta e se estreita quando o carro está de costas. Compare a ida e a volta. Os testes de trânsito e capotamento medem esses apoios e o deslocamento a 60 Hz.

O teste de capotamento compara cinco ações em cada sentido. Esperar fora do alcance e atravessar com dash aéreo no tempo certo preservam a vida. Nas trajetórias de salto simples, salto com dash terrestre e dash aéreo tardio, o dano esperado é de 2 PV.

Compare a aproximação nas duas revisões com os mesmos comandos, antes de qualquer contato. Confira a continuidade da pista, dos refletores e do guarda-corpo entre os pilares. Nos dois vãos permanentes, verifique se ainda há balizas para o salto. Inspecione a abertura da trinca, o desprendimento da proteção lateral e o pouso seguinte em velocidade normal e quadro a quadro.

O teste de fogo isola os obstáculos dos inimigos e mede as 14 peças individualmente. Exige 24, 21 e 18 quadros de apoio nos grupos de 3, 5 e 6 lajes e queda ao manter somente a direção em cada grupo nos dois sentidos. O de percurso mantém os inimigos e usa comandos reais. Sem argumentos, exige o salto na parede e a chegada ao farol. Com `--repetir`, pausa por 10 quadros na primeira laje e salta antes da queda. Com `--completa` ou `--vigas`, exige chegar à Cidade 02 pela altura selecionada. Com `--volta`, começa na posição da entrada da Cidade 02 e percorre a rua para a esquerda. Os cinco percursos exigem dano zero. O teste separado `desabamento.gd` mantém a direção desde o primeiro farol até a queda, testa uma segunda queda com Miguel parado após o segundo farol e verifica uma única morte por queda e retorno com vida cheia. Os testes usam arquivo de teste temporário e retornam código diferente de zero em caso de falha.

```sh
godot --headless --path my-hero-son res://tests/test_aurora_fire.tscn
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/desabamento.gd
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_via_norte.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_transito.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_capotamento.tscn
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/cratera.gd
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/incendio.gd
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/incendio.gd -- --repetir
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/incendio.gd -- --completa
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/incendio.gd -- --vigas
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/incendio.gd -- --volta
godot --path my-hero-son --fixed-fps 60 --write-movie rua.avi --script res://tests/aurora/incendio.gd -- --completa
```

## Sala 02 · Avenida das Torres

Abra `res://levels/rooms/room_city_02.tscn` com F6 no Godot 4.8. O tabuleiro da ponte termina na primeira mureta. A fachada com o brasão identifica a Central da Polícia. Suba à sacada iluminada para entrar ou continue pela passarela inferior rumo ao Setor 03.

- As três baterias travam a mira antes de disparar. A primeira dá um tiro. As seguintes disparam dois. Na saída da passarela da Polícia, experimente saltar e usar o dash aéreo para cruzar a linha de tiro da bateria central. Confira também se o pedestal bloqueia a mira ao ficar no degrau à esquerda.
- Na rua, aproxime-se dos três vigias. Confira o preparo do punho, a arrancada e a oportunidade de contra-atacar. A sacada da Central e as duas entradas laterais devem continuar seguras.
- Os testes de percurso usam os comandos da Forma Base com os inimigos ativos e verificam o destino e a vida na chegada. Execute da raiz do repositório.

```sh
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_avenida.tscn
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/avenida.gd
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/avenida.gd -- --volta
godot --headless --path my-hero-son --fixed-fps 60 --script res://tests/aurora/avenida.gd -- --policia
```

A malha de colisão e os setores ficam em `room_02()` de `tools/build_area_rooms.py`. A arte fica em `levels/aurora/avenida/`. Ao mudar obstáculos, confira o alinhamento de `SUPPORTS` e `WALKS` com o piso e as vigas.

## Áudio do sabre

A marca `energy_saber` nos três golpes da Base e no giro aéreo liga o som contínuo no primeiro corte. Enquanto Miguel encadeia ataques sem recolher a lâmina, o mesmo loop continua. O fim ou cancelamento do ataque desliga o loop. O som de impacto depende de contato com um alvo.

Para reconstruir os sete arquivos de áudio a partir da raiz do repositório, use `python tools/gen_sfx.py aurora_on aurora_hum aurora_cut aurora_rise aurora_finish aurora_hit aurora_off`. Reimporte o projeto e execute `res://tests/aurora/verificar.tscn` para testar o combo, o golpe isolado, o giro e a troca de Forma.

## Comparação de combate e propulsão

Na raiz do repositório, grave a primeira rua a 60 Hz usando o mesmo percurso em cada revisão. Escolha nomes de saída diferentes.

```sh
godot --path my-hero-son --fixed-fps 60 --write-movie impulso.avi --script res://tests/aurora/impulso.gd
```

A sequência tem dash terrestre à direita, dash aéreo à esquerda, dois combos com intervalos diferentes e um giro em cada sentido. Compare os registros de posição e estado, confira a ponta do sabre perto das pernas e a saída de cada jato pela sola. O percurso não tem contato de espada com inimigos. O teste separado `verificar.tscn` cobre o dano frontal e a troca de Forma.

O dash da Base tem 27 poses em 450 ms e o giro tem 22 em 367 ms. O gerador calcula a dobra dos joelhos no esqueleto e grava luz, rastro e exaustão nas folhas de sprites. O chão recebe uma sombra de contato enquanto Miguel está apoiado. Para refazer o som das botas e o terceiro corte, use `python tools/gen_sfx.py aurora_jet aurora_finish` e reimporte no Godot 4.8.

## Xogot no iPad

Use o tablet na horizontal. Em **Projeto > Ferramentas > Atualizar do GitHub (Dev)**, atualize e reabra o projeto. Execute com **Play** ou **Game > Start Game in New Window**. Se o iPadOS abrir uma janela pequena, maximize-a. O jogo só controla o conteúdo da janela.

No iOS a área da campanha mantém 640 unidades de largura. Em 4:3 a tela mostra 480 de altura. Na rua inicial, a câmera deixa 64 unidades abaixo dos pés para mostrar os apoios da cratera. Nas salas baixas, o espaço extra completa até 68 unidades sob o piso de entrada e o restante vai para cima. Os botões de ação ficam em arco à direita, com a troca de Forma junto ao direcional à esquerda. A abertura ocupa a janela com recorte lateral centralizado. Em proporções fora do intervalo de 5:4 a 16:9, podem aparecer margens para manter o enquadramento. No PC a configuração padrão continua em 640 × 360 com escala inteira.

Para reproduzir o modo tablet no Godot de desktop, com saída gráfica, use os comandos abaixo na raiz do repositório.

```sh
godot --path my-hero-son --resolution 1024x768 -- --ipad
godot --path my-hero-son --fixed-fps 60 --script res://tests/aurora/ipad.gd -- --ipad
```

O segundo comando confere abertura, título, redimensionamento, HUD, três toques simultâneos, pausa e a arena da dupla. Para guardar capturas, passe o caminho absoluto de uma pasta existente após `--ipad`. A simulação não reproduz a barra de gestos do iPadOS nem o gerenciamento de janelas do Xogot.

## Sala 03 · Torre do Relógio

Abra `res://levels/rooms/room_city_03.tscn` e use F6 no Godot 4.8.
A subida da Forma Base vai do piso em y = 2160 à saída em y = 160.
O farol `climb` em (152, 1040) preserva o identificador dos saves antigos.

| Trecho | Ação e sinal | O que conferir |
| --- | --- | --- |
| Entrada | Siga as vigas com pontas âmbar e passe sob o pilar com setas azuis. | Suba entre as paredes da direita. O corredor térreo continua levando ao segredo da Forma Tigre. |
| Galeria | Inverta a direção nas vigas. Salte e use o dash perto do ápice para cruzar os 128 px diante do relógio. | Sem dash, mantendo a direita, Miguel cai na base do primeiro poço. Dá para subir novamente. |
| Farol | Cruze o patamar até o poço da esquerda e alterne os saltos de parede. | Ao morrer depois da ativação, reapareça com vida cheia e espaço para andar nos dois sentidos. |
| Máquinas e telhados | As lajes com guarda-corpo racham, levantam poeira e cedem. A última travessia acaba sob a mira da bateria. | Se perder o tempo de salto, desça até um apoio firme e tente de novo após a recomposição. Para voltar da 04, desça pela esquerda, depois pelo centro e novamente pela esquerda. |

Execute `godot --headless --fixed-fps 60 --path my-hero-son res://tests/test_tiger_area.tscn`.
O teste de geometria desliga os inimigos e as saídas, confere os pousos nas duas metades, um erro sem dash, a recuperação, as quatro quebras e o acesso à chaminé. Com os inimigos ativos, o mesmo teste confere os sete avisos, o dano de cada mergulho e a segurança das três entradas e do farol. As engrenagens e os ponteiros ficam no fundo, sem dano ou colisão.

Edite a geometria em `room_03()` de `tools/build_area_rooms.py`. Os quatro apoios temporários ficam em `levels/aurora/relogio/relogio.gd` e usam a mesma laje da Via Norte. Os tempos de aviso na ordem da subida são 0,84 s, 0,70 s, 0,72 s e 0,76 s.

### Patrulhas aéreas da Torre

Os sete Falcões da Via Norte guardam apoios firmes. O primeiro mantém a mira âmbar por 0,60 s. A janela diminui até 0,42 s no alto. O alvo fica fixo após a marcação. Só o mergulho tira vida (2 PV).

Em F6, corra pela viga antes do farol e observe a mira à esquerda. Manter o ritmo pode derrubar Miguel no andar anterior. Tente frear ao pousar, espere o mergulho passar e retome o salto. No patamar das máquinas, experimente interromper o quinto mergulho com a katana. Confira também o regresso da Sala 04 à 02. Os limites de patrulha e de mira ficam em `room_03()` no gerador de salas.

## Chefe Tigre

O Santuário tem 752 px livres entre as paredes. As duas laterais têm 128 px de largura e ficam 162 px acima do piso. A plataforma central tem 136 px de largura e fica a 80 px do chão. São 82 px de desnível, 120 px de vão entre os apoios e 60 px livres junto a cada parede.

Na Forma Base, pule contra a parede e salte dela para a lateral alta. Corra até a ponta interna e pule para o centro. Para alcançar o outro lado, use o dash aéreo perto do ápice do salto. Se cair, volte ao centro com um pulo completo a partir do piso. Repita nos dois sentidos e desça pelo vão junto à parede. O teste `test_boss_tiger` cobre a travessia nos dois sentidos. Durante a luta, evite ficar na lateral quando o Tigre preparar a diagonal na parede oposta. O bote pode acertar Miguel mesmo no alto. As plataformas usam a camada 9 para manter a pista do chefe livre. A porta da Torre fica na própria parede direita. Verifique a investida até a parede com a saída fechada e, depois da vitória, atravesse nos dois sentidos.

No Godot 4.8, abra `res://levels/rooms/room_boss_tiger.tscn` e use F6. O editor e a campanha mostram o mesmo Tigre V3 em `Visual/Armor/Tiger`. O atlas `entities/bosses/tiger/tigre.webp` contém o galope, a abertura dos braços e o combo. Nas ações `Crossing` e `Pounce`, `Visual/Armor/Motion` substitui o sprite inteiro por poses próprias, animadas com a mesma arte. O canhão retrátil usa a arte de `ferro.svg`. A Forma Tigre de Miguel é independente.

| Sinal | Ataque | Resposta na Forma Base |
| --- | --- | --- |
| O Tigre se prende à parede e troca de altura | Duas diagonais de 696 px entre apoios. A linha âmbar marca o bote final por 0,48 s. | Fique abaixo dos saltos. Saia do ponto marcado com o dash. Atire durante os 0,52 s de recuperação. |
| O canhão se abre e projeta uma linha horizontal | Três pulsos de 2 PV a 390 px/s na mesma altura. | Pule a primeira bala e mantenha o salto para passar sobre a terceira. |
| Galopa, freia e abre os braços | Varredura lateral, corte ascendente com a outra garra e X. O primeiro contato com os cortes tira 2 PV e o fechamento tira 3 PV. A invencibilidade impede somar os três acertos. | No aviso, salte em direção ao Tigre e use o dash aéreo para cruzar. Ele mantém a direção e abre a guarda por 0,65 s. |
| Salto para ganhar distância, sem aviso de ataque | Troca de lado quando encurralado. | Aproveite a aterrissagem para se posicionar. O pisão e a investida contra a parede continuam possíveis. |

O roteiro automatizado verifica os três novos ataques nos dois sentidos, o dano parado, as esquivas, o contra-ataque ao bote, o apoio das patas e a volta à guarda. O teste anterior cobre o pisão, a investida, o atordoamento, a derrota e a recompensa.

Na parede, compare a chegada da palma, o fechamento do cotovelo, a flexão das pernas e a extensão do braço de apoio antes da saída. Em `ab5fdc8`, a célula 7 do galope ficava parada enquanto o Tigre se segurava. O teste agora mede o apoio da palma e do pé na parede com tolerância de 1 px nas três chegadas de cada sequência. Durante o deslizamento, o movimento vertical é intencional. Confira se a barra laranja permanece no alto à direita e deixa as duas paredes livres. Repita em 4∶3 com `-- --ipad` e veja se a pausa fica separada da barra verde.

O pisão normal e o duplo usam os quadros de corpo inteiro de `ab5fdc8`. Confira a abertura dos braços, a pausa com brilho nas garras e o impacto no chão. A pose de impacto é a célula 11 do atlas. No salto livre, acompanhe o recolhimento dos joelhos, a extensão em voo e a aterrissagem pelas patas dianteiras.

Para avaliar o galope, inicie `Barrage` com o Tigre em (105, 240) e Miguel parado em (535, 240). O ciclo de 11 quadros acompanha 151 px de deslocamento. O teste mede o deslizamento entre trocas de quadro durante cada apoio e verifica a inversão na parede e o pouso. Confira também a saída da parede em câmera lenta e a antecipação mais clara antes de um salto com dano.

Para avaliar as garras, confira as células 26, 35 e 52 do atlas nos dois sentidos. O teste compara um ponto de cada lâmina com a área de dano ativa. A segunda garra inverte o desenho durante o corte. O X fecha na direção assumida no aviso, mesmo se Miguel saltar para trás do Tigre. A luz residual atrás do corpo não causa dano.

```powershell
godot --headless --fixed-fps 60 --path my-hero-son res://tests/test_tiger_hunt.tscn
godot --headless --fixed-fps 60 --path my-hero-son res://tests/test_boss_tiger.tscn
```
