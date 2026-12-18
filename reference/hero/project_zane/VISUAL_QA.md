# QA visual da Forma Base

A linha de base foi gravada na revisão da Dev `0541a07`. O laboratório usa o `Player` real e lê os recursos de animação da Forma Base. A versão Project Zane foi produzida com PixelLab v2 a partir do recorte aprovado e da arte original autorizada pelo proprietário. A paleta foi refinada com prata, grafite e um núcleo vermelho de centro quente. A revisão usa a cabeça, o cabelo e as expressões da Forma Base original com a armadura Project Zane. Os recortes da gola foram ajustados em cada sequência, inclusive nas poses inclinadas e invertidas.

## Reprodução

Com Godot 4.6.1 no `PATH`, execute a partir da raiz do repositório.

```sh
godot --headless --path my-hero-son --import
bash tools/run_tests.sh
godot --path my-hero-son --audio-driver Dummy \
  --write-movie /tmp/miguel-visual-qa.avi \
  res://tests/project_zane_visual_qa.tscn
```

O último comando usa um display real ou virtual. Se o ambiente fornecer Xvfb, execute o comando com `xvfb-run -a`. Para revisar o contorno das colisões, acrescente `--debug-collisions`. Para uma execução sem vídeo, use `--headless --fixed-fps 60` no lugar de `--write-movie` e do caminho do AVI.

A cena registra os 16 nomes do `SpriteFrames` da Base ao executar as ações nos dois sentidos. Também passa por dash terrestre e aéreo, transições de ataque, dano, troca pelas cinco Formas, retorno à Base e morte. O deslizamento e o tiro na parede usam a orientação do jogo. A morte oculta o sprite e a troca aplica diretamente o `SpriteFrames` da nova Forma. A cobertura confirma que o jogo selecionou as animações nas duas direções. A revisão da arte, do contato com o chão e da boca do canhão deve ser feita na gravação.

`test_base_sprite_frames.tscn` integra a suíte automatizada e verifica a presença das animações, a duração, o conteúdo dos quadros e os limites dos recortes nos atlas. A corrida e o tiro em corrida compartilham contagem e velocidade para manter o passo na transição. O teste verifica que a silhueta dos quadros correspondentes difere em até 1 px de altura. O teste usa o idle da Dev como referência de altura, verifica a altura revisada de 64 px e confere o apoio das solas no pivô.

Na revisão inicial, a gravação mostrou a silhueta grafite e os efeitos de energia originais. O núcleo e as placas prateadas do conceito ainda precisam aparecer de modo consistente em todas as poses do redesign. A importação com cache inicializado e a suíte de 36 cenas em tempo simulado de 60 FPS passaram no Godot 4.6.1. A sala de teste e o laboratório foram gravados com OpenGL Compatibility no Xorg virtual. O laboratório registrou zero falhas de cobertura. O Godot reportou recursos ainda em uso no encerramento do laboratório e da tela inicial.


## Redesign em revisão

A Forma Base aponta para `data/forms/project_zane_frames.tres`, com 16 faixas em `assets/sprites/hero/project_zane/`. Os três golpes no chão distribuem seus quadros ao longo de toda a duração mecânica de cada ataque. A fase de recuperação recolhe a lâmina e volta à largura do idle. O mortal mantém o giro e devolve o herói à pose de queda. Nas quatro poses de tiro, o punho e a extremidade do antebraço já estão transformados no canhão de carcaça prateada e aro vermelho. A ombreira e o braço até o cotovelo permanecem visíveis, com a união mecânica no mesmo eixo horizontal do canhão e o peitoral livre. A mesma carcaça é usada em todos os modos de tiro. As poses usam os pontos de disparo originais. A transformação do punho é referência para uma futura animação de transição. A animação de dash mantém a cabeça estável durante a pose baixa. A física de movimento, alcances, hitboxes, offsets de disparo e recursos de outras Formas usam os valores existentes.

A suíte passou com as 36 cenas em tempo simulado de 60 FPS. O laboratório foi gravado com e sem a sobreposição de colisões no renderizador Compatibility. O roteiro observou todas as 16 animações em ambos os sentidos e registrou zero falhas de cobertura. O aviso de recursos em uso ao encerrar o laboratório também ocorreu na linha de base. A execução em tempo real da linha de base registrou uma falha na transição para o corte relâmpago do Porco na suíte da dupla de chefes.

A gola recebeu uma articulação visível sob a cabeça. O teste de integridade verifica a continuidade vertical da silhueta em repouso e compara a largura do fim dos golpes com a postura de repouso. A versão permanece em rascunho para revisão do contato da bota com a parede durante a pose de tiro.


## Continuidade das proporções

O proprietário observou que Miguel parece mudar de tamanho ao sair do idle para a corrida e para o pulo. Revisar essas transições nas duas direções, quadro a quadro e na velocidade do jogo. Usar o idle como referência para a largura da cabeça, o tamanho do olho, a largura dos ombros e a distância entre quadril e pescoço. Comparar esses pontos em relação ao pivô do jogador. A altura da silhueta pode mudar com o joelho dobrado ou o tronco inclinado. As proporções do corpo precisam continuar reconhecíveis nessas poses. Conferir também a passagem de corrida para tiro em corrida e o retorno ao idle após a aterrissagem.

O proprietário aprovou a combinação da cabeça original com a armadura Project Zane. A referência anterior tinha 63 px em idle. A revisão mede 64 px em repouso, com a cabeça na escala original. A corrida mede 59 a 62 px e o pulo mede 63 a 65 px conforme a flexão das pernas. A pose de tiro parado mede 63 a 64 px. O teste de proporção da Forma Rinoceronte continua usando a Forma Base como referência. Os quadros de 80 px colocam o nível do chão na linha 72, com o mesmo pivô do Player. A colisão e os pontos de disparo continuam na posição de referência.

## Largura durante o combo

A revisão compara todos os quadros dos golpes e mede a faixa das solas separadamente da lâmina. Na estocada, a distância visível entre as extremidades das botas chegava a 76 px no quadro mais aberto. A estocada redesenhada limita essa medida a 31 px. Nos quadros 3 a 5, o braço muda de posição a partir da ombreira, com a cabeça e o tronco na mesma escala. A lâmina sai da manopla. A estocada usa o brilho do próprio sprite, com o arco solto acima da cabeça removido. Os dois quadros do mortal com traços em cruz também foram redesenhados. O teste usa os 25 px do idle como referência e permite até 8 px de abertura adicional nos quadros terrestres. A cabeça continua na escala original durante o combo. O trecho invertido do mortal mantém os quadros existentes e a entrada e a saída usam uma postura de pernas compatível com a queda.

## Rollback da arte

Em `my-hero-son/data/forms/base_form.tres`, troque o caminho do recurso `2_frames` de `res://data/forms/project_zane_frames.tres` para `res://data/forms/base_frames.tres`. A Forma Base volta a carregar as animações originais. Para restaurar também o arco visual da estocada, recoloque em `data/attacks/slash_3.tres` o `effect_scene` que aponta para `res://entities/effects/slash_arc.tscn` e o `effect_offset = Vector2(0, -32)`. Os arquivos originais e o backup continuam disponíveis.
