# Aurora · estudo 2D

Abra o projeto da campanha no Godot 4.8, selecione `res://tests/aurora/rua.tscn` e use F6. F5 continua na abertura normal. Experimente correr, saltar a primeira barreira com dash no ar e virar para atacar o soldado. A sala seguinte mantém a arte da campanha.

A cena herda a primeira rua. Só a instância local da Forma Base usa as novas folhas. O ciclo de 16 poses dura 0,48 s e compartilha a fase entre corrida e tiro. As caixas e o tempo de combate continuam nos recursos originais. Os disparos usam deslocamentos próprios da nova luva.

O céu e as 16 animações vieram do Mirante no commit 4cc5333. Renderização ortográfica em transparência a 2×, redução, quantização de cores e contorno. Cada célula tem 192 × 192 e os pés ficam em (96,128). Para produzir uma nova amostra, rode o script externo `tools/aurora_render.gd` com o projeto do Mirante já importado, passando depois de `--` o caminho absoluto de uma pasta vazia. O laboratório 2D já inclui as imagens e dispensa o Mirante para jogar.

## Verificações a partir da raiz do repositório

```sh
godot --headless --path my-hero-son --import
godot --headless --path my-hero-son --fixed-fps 60 res://tests/aurora/verificar.tscn
godot --path my-hero-son --fixed-fps 60 --write-movie aurora.avi --script res://tests/aurora/percurso.gd
```

Acrescente `-- base` ao último comando e mude o nome do vídeo para comparar com a campanha. O percurso reproduz os comandos durante 400 passos. As poses de parede e de dano ainda são estudos. O teste cobre o início da primeira rua, sem certificar as demais salas ou o desempenho em hardware de entrada.
