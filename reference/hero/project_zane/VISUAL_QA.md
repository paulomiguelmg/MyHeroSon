# QA visual da Forma Base

A linha de base foi gravada na revisão da Dev `0541a07`. O laboratório usa o `Player` real e lê os recursos de animação da Forma Base. A versão Project Zane foi produzida com PixelLab v2 a partir do recorte aprovado e da arte original autorizada pelo proprietário. A paleta foi refinada com prata, grafite e um núcleo vermelho de centro quente. A boca foi desenhada e revisada no rosto em tamanho nativo.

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

`test_base_sprite_frames.tscn` integra a suíte automatizada e verifica a presença das animações, a duração, o conteúdo dos quadros e os limites dos recortes nos atlas. A corrida e o tiro em corrida compartilham contagem e velocidade para manter o passo na transição.

Na revisão inicial, a gravação mostrou a silhueta grafite e os efeitos de energia originais. O núcleo e as placas prateadas do conceito ainda precisam aparecer de modo consistente em todas as poses do redesign. A importação com cache inicializado e a suíte de 36 cenas em tempo simulado de 60 FPS passaram no Godot 4.6.1. A sala de teste e o laboratório foram gravados com OpenGL Compatibility no Xorg virtual. O laboratório registrou zero falhas de cobertura. O Godot reportou recursos ainda em uso no encerramento do laboratório e da tela inicial.


## Redesign em revisão

A Forma Base aponta para `data/forms/project_zane_frames.tres`, com 16 faixas em `assets/sprites/hero/project_zane/`. Os quadros de espada mantêm o tempo total original, incluindo o mortal completo que foi interpolado entre duas poses-chave. O canhão foi ajustado à origem do disparo em cada modo. A animação de dash mantém a cabeça estável durante a pose baixa. A física de movimento, alcances, hitboxes, offsets de disparo e recursos de outras Formas usam os valores existentes.

A suíte passou com as 36 cenas em tempo simulado de 60 FPS. O laboratório foi gravado com e sem a sobreposição de colisões no renderizador Compatibility. O roteiro observou todas as 16 animações em ambos os sentidos e registrou zero falhas de cobertura. O aviso de recursos em uso ao encerrar o laboratório também ocorreu na linha de base. A execução em tempo real da linha de base registrou uma falha na transição para o corte relâmpago do Porco na suíte da dupla de chefes.

A versão permanece em rascunho para revisão da continuidade da expressão entre movimento e combate e do contato da bota com a parede durante a pose de tiro.

## Rollback da arte

Em `my-hero-son/data/forms/base_form.tres`, troque o caminho do recurso `2_frames` de `res://data/forms/project_zane_frames.tres` para `res://data/forms/base_frames.tres`. A Forma Base volta a carregar as animações originais. Os arquivos originais e o backup continuam disponíveis.
