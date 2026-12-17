# Linha de base visual do Miguel

O laboratório registra o personagem jogável da Forma Base na revisão de referência `0541a07`. A cena usa o `Player` real com os recursos do jogo. O recorte `approved_concept_poses.png` é a referência para avaliar a futura arte. A produção do redesign permanece pendente. Neste ambiente, a consulta à API v2 do PixelLab retornou HTTP 401 e `PIXELLAB_TOKEN` estava ausente.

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
