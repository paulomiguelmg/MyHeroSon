# Revisão de movimento

## Forma Base de Miguel

- **Fonte aprovada.** Na campanha `my-hero-son`, abra [a origem da arte](../../../../my-hero-son/tests/aurora/README.md#origem-da-arte). O commit `4bae962` integrou o cel shading. Use a revisão aprovada atual, incluindo os ajustes posteriores da katana. Preserve os atlas em `assets/sprites/aurora/` e o histórico. A pasta antiga `assets/sprites/hero/` e o backup original não representam a Forma Base atual.
- **Prévia fiel.** Reutilize o `Sprite` de `entities/player/player.tscn` após aplicar `data/forms/base_form.tres`. Se a prévia for independente, copie o nó configurado com `data/forms/base_frames.tres`, atlas e parâmetros de importação. Preserve margens, tempo, pivô, filtro linear, densidade 4, escala 0,25 e deslocamento local (0, −128). Evite recortar o PNG à mão, aplicar outro filtro de acabamento ao herói ou gerar uma nova versão para testar uma sala.
- **Resolução.** Confira `window/stretch/mode="canvas_items"`, escala inteira e área lógica de 640 × 360. A 1280 × 720 o Godot deve desenhar diretamente nessa resolução. No Jungle Royale, `viewport` seguido de ampliação de 640 × 360 apagou detalhes do rosto e da armadura mesmo com os atlas certos. Inspecione também um quadro decodificado do vídeo.
- **Teste de regressão.** Compare no mesmo tamanho de janela, fundo, pose, orientação e linha dos pés. Use o jogador da campanha ou `res://tests/aurora/galeria.tscn` como referência. Se houver dúvida sobre a identidade, isole os sprites em fundo uniforme e compare os pixels dos quadros usados nos dois sentidos. Ao testar repouso, salto e queda, são 18 + 7 + 7 quadros. Depois confira na própria sala, em movimento. Registre a revisão e o que foi conferido. Se houver diferença inesperada, preserve a referência e corrija primeiro a prévia.

## Sprites e transparência

1. Identifique o destino da arte. Um vídeo só de direção artística pode ter cenário. Para material reutilizável no Godot, gere o personagem isolado e faça a prévia sobre o cenário em uma camada separada. Preserve a fonte limpa, sem títulos, câmera móvel ou chão desenhado. Separe sombra, brilho, rastro e partículas para não recortar a anatomia junto com a luz.
2. Consulte os formatos de saída do modelo e o custo antes de gerar. Priorize PNG ou WebP com alfa real para as poses e sequências com transparência para movimento. Um PNG de referência transparente não garante vídeo transparente. Use `identify -format "%[channels] %[opaque]" arquivo.png` e `ffprobe -v error -show_entries stream=codec_name,pix_fmt arquivo.mp4`. Confira a máscara decodificada, os cantos transparentes e o corpo opaco. Quadriculado pintado e H.264 yuv420p sem máscara separada não fornecem alfa.
3. Sem alfa nativo, escolha um fundo liso de cor ausente da paleta, luz uniforme, câmera fixa e margem para as extremidades. Faça o menor teste permitido. Se o vídeo já existe, compare uma máscara automática ou chroma key em uma amostra antes de traçar qualquer contorno manual. Registre custo cotado, custo cobrado e falhas do serviço separadamente.
4. Inspecione pelo menos uma extensão, um apoio, uma compressão, uma abertura, um impacto e uma recuperação sobre fundo claro, escuro e na arena. Conte quantas poses perderam partes ou trouxeram cenário. Amplie garras, dedos, cauda e vãos entre membros. Se uma parte se perder, corrija a fonte ou a máscara e repita a amostra antes de multiplicar o trabalho. Preserve o mesmo pivô de chão e a mesma escala durante a exportação.
5. Para liberar o sprite, teste em movimento nos dois sentidos, na escala de jogo, conferindo alcance e janela de dano. Se ainda houver defeitos, identifique a entrega como ensaio e mantenha a campanha intacta. No Tigre V3, a silhueta escura da cauda se confundiu com o horizonte azul e o brilho das garras carregou o fundo da prévia.

## Antes de produzir quadros

- Extraia da referência ritmo, direção, apoio e trajetória. Preserve a identidade de Miguel. Fixe câmera, escala, entrada, FPS e chão para o antes e depois. Registre alcance, dano e janelas de comando quando pertinentes.
- Veja o movimento inteiro a 1× na câmera do jogo em ambos os sentidos. Localize a quebra a 0,25×. Examine a última pose antes da troca e a primeira depois dela. Compare a silhueta sem efeitos antes de refinar o rastro.
- Confira poses de preparação, contato, extensão e recuperação. Sobreponha as poses espelhadas pelo pé de apoio ou quadril. Preserve assimetrias intencionais, mão dominante, altura anatômica, comprimentos dos membros, rosto, queixo e contato com a gola. Diferencie flexão de mudança de escala.

## Articulações e empunhadura

1. Inspecione sem rastro o preparo, o contato, a extensão, a troca de mão e a recuperação. Acompanhe separadamente a rotação do ombro, a flexão do cotovelo, a rotação do antebraço e o alinhamento do punho. O cotovelo deve dobrar e estender sem esticar o osso. Confira o caminho de volta à guarda.
2. Inspecione o ciclo de pega. A mão abre antes de tocar a arma, os dedos rodeiam o cabo, o polegar faz oposição e a mão reabre para soltar. A guarda e o pomo devem ficar em lados opostos da luva. Reprove a leitura de lâmina saindo do punho fechado. Meça o encaixe **depois** de resolver os dois braços e aplicar a pose final. Enquanto a mão estiver fechada, a posição e a orientação do cabo no espaço da palma devem permanecer constantes. Verifique a distância da mão de apoio ao pomo durante a pega. Observe quando ela realmente solta. Dedos desenhados sobre o cabo podem esconder uma falha de alcance.
3. Gere ampliações com escala fixa do ombro à guarda nos quadros críticos e adjacentes. Para o Aurora, examine o corte lateral inteiro e os quadros 0 a 9 de `slash_3`, sobretudo 1, 2, 3, 4, 6, 7 e 8. Observe se a luva sai da manopla, se uma placa se deforma ou se há sobreposição com o rosto. Repita sem o brilho e no tamanho do jogo com efeitos.
4. Isole a mão dominante, a mão de apoio e as peças da arma na mesma pose. Desligue uma camada por vez. Em `slash_3`, procure dedos sobre a placa do antebraço nos quadros 3 e 4, contato com a boca no 6 e pontos cinzentos sobre o cabo em 7 e 8. Confira se a luva real envolve o cabo mesmo sem adornos. Não use dedos postiços presos à arma para simular a pega. Identifique a origem de cada ponto solto antes de publicar. Se houver cintilação, compare a renderização isolada com a integral. Pixels que alternam entre as cores de duas superfícies coincidentes indicam possível disputa de profundidade.
5. Compare antes e depois em ambos os sentidos a 1× e 0,25×. Veja o último quadro realmente exibido antes da troca. Procure pausas, reversões e mudanças súbitas de velocidade em quadros consecutivos. Registre uma medida de contato, uma de movimento e uma evidência visual. Se a medição e a imagem discordarem, investigue a malha, a oclusão e a câmera antes de integrar.

## Identidade dos golpes

Avalie primeiro a sequência completa. Na revisão `162e620`, a ponta do segundo ataque se afastava 24 px da reta entre entrada e saída. Ainda assim, os três golpes pareciam cortes curtos para a frente. O teste de trajetória não detectou a repetição do tronco, do apoio e da direção do ataque.

1. Antes de animar, anote para cada golpe a função, a guarda inicial, o apoio dos pés, o movimento do quadril e dos ombros, o plano de corte e a saída. Identifique o que muda em relação ao golpe anterior. Golpes podem compartilhar uma direção se a preparação, o peso e a finalização os distinguirem.
2. Faça primeiro as poses de preparação, contato e saída. Compare-as em três linhas, com o chão alinhado e escala fixa. O comando abaixo gera uma prancha inicial do Aurora. Confira os índices com o teste `combo.gd` e com a gravação. Em `162e620`, a troca rápida observada sai de `slash_2[10]` para `slash_3[0]` a 60 FPS fixos. Sem limitar a taxa, a primeira amostra do terceiro golpe pode ser `slash_3[1]`. Uma pose posterior ao corte da animação só serve para estudar o golpe isolado. Se a cadência mudar, ajuste a seleção da prancha.
3. Reproduza os ataques a 1×, isolados e encadeados, sem rastro. Oculte também a arma e observe o corpo. Se a diferença desaparecer, revise a base, o eixo da rotação e a transferência de peso. Alterar só o ângulo da lâmina, a cor, o rastro, a velocidade ou o dano não resolve três gestos iguais.
4. Reveja o combo com efeitos nos dois sentidos. Verifique se o segundo ataque atravessa o alvo com o fio e prepara o terceiro. Reprove estocada, repetição do primeiro gesto e ataque com o dorso. Estude a câmera lenta depois da leitura em velocidade normal.
5. Mostre a prévia curta antes de gastar tempo em acabamento ou gerações. Registre separadamente a leitura artística, as medições de articulação e os testes de dano. Se o jogador continuar vendo repetição, reveja a proposta de movimento inteira.

```sh
python .agents/skills/myheroson-dev/scripts/empunhadura.py combo.png --combo --label "Teste 1 - em andamento"
```

## Combo Aurora

Na finalização, a mão esquerda precisa continuar fechada no cabo durante o impacto e a saída. Em `82ac336`, ela já soltava na descida. Confira as duas luvas nos quadros 6–19 de `slash_3`, principalmente 11–15. Compare o avanço de corpo inteiro com espaço livre e perto do alvo fixo. O último corte deve acertar nos dois casos, sem ultrapassar o alvo próximo.

Referência de Paulo em `Vídeos/Captures`, gravação de `MegaMan X5 - Grizzly Slash (Zero)` de 20/12/2026 às 10-53-28. Use o trecho de **6,23 a 6,73 s**. Confirme o personagem vermelho com cabelo loiro e sabre verde. O X atirando não serve para avaliar esse movimento. A tabela abaixo descreve outra passagem da sequência, parcialmente encoberta pelo inimigo.

No trecho mais limpo, compare a diagonal para baixo (6,23–6,37 s), a varredura que atravessa a cintura e sai do outro lado (6,40–6,52 s) e a retomada pelo ombro seguida do corte grande (6,53–6,73 s). No Miguel, o antebraço gira o fio para dentro. A subida até a guarda é preparação, sem dano nem rastro. A segunda mão firma o cabo antes da descida.

Execute na raiz após importar a campanha.

```sh
python .agents/skills/myheroson-dev/scripts/check.py transicoes
python .agents/skills/myheroson-dev/scripts/empunhadura.py punho.png
```

O segundo comando requer Pillow. Salve a prancha fora dos arquivos versionados e inspecione os 20 recortes na escala original do atlas. Os nomes usam o golpe e o índice do quadro a partir de zero.

Para uma comparação reproduzível, rode também com `--fixed-fps 60` e confira os quadros da gravação. Se surgirem avisos de recursos ao sair, repita nas duas revisões com e sem taxa fixa e compare os registros.

O teste pressiona ataque nos ticks 10, 23 e 34 na primeira rua sem pausa de impacto. Exibe o último índice observado, o último disponível e a próxima pose. Índices começam em zero. A amostragem por física pode pular quadros. O sucesso confirma a sequência dos três golpes e sua saída. Recuperações encurtadas podem ser intencionais.

1. Compare cortes isolados, combo rápido e comandos tardios em execução. Se a quebra só aparece na troca, investigue a ligação das poses e o momento da entrada antes de redesenhar. Preserve resposta ao comando e dano frontal.
2. Siga pés, quadril, tronco, ombro, cotovelo, luva e ponta. Procure inversão do cotovelo, salto de posição ou velocidade e punho quebrado. Verifique saque das costas, cabo proporcional à palma, dedos visíveis, guarda e troca de pega. A lâmina nasce no emissor.
3. Compare os três gestos com o vídeo do combo de referência. Observe a sequência abaixo primeiro sem rastro, depois com ele. O momento em que o fio atinge o alvo precisa coincidir com a janela de dano.

   | Trecho aproximado | Ação do Miguel | Sinal de erro |
   |---|---|---|
   | 3,72–3,82 s | Corte de cima para baixo, peso sobre a perna da frente | Só o antebraço avança |
   | 3,85–3,97 s | Corte lateral em arco. Ombro e quadril giram, o fio cruza o corpo e desce pela frente | A ponta avança em linha reta como numa estocada, o dorso conduz o golpe ou só o rastro faz a curva |
   | 4,00–4,30 s | Retomada curta junto ao ombro, segunda mão no cabo e corte descendente com avanço | A retomada ganha rastro de ataque ou a espada termina virada para trás |

   No gerador da campanha, compare os quadros 3 a 9 do segundo golpe. Meça a maior distância da ponta à reta entre a entrada e a saída do corte. Verifique se a ponta continua o arco depois da extensão máxima. Confira o fio na direção do movimento e observe a espada com o rastro desligado. Uma faixa horizontal de altura quase constante aprovou uma estocada na revisão `02c5993`. Não use esse critério para avaliar um corte. Confira a troca rápida de 2 para 3 e pare depois do segundo comando para isolar o corte. Analise as duas direções. Os limites de `_check_cut` se aplicam a este combo na escala atual. Um teste técnico aprovado ainda exige inspeção do vídeo.

4. Compare a direção do antebraço com a do cabo na imagem sem o rastro. A perspectiva pode encurtar a lâmina ou inverter sua direção mesmo com os ossos intactos. Confira especialmente a passagem entre os golpes e repita com os efeitos e o som. Verifique contato com o alvo, pausa de impacto, alcance e ausência de dano atrás.

5. Procure o efeito de mola nas voltas. Compare os comprimentos aparentes de ombro a cotovelo e de cotovelo a punho com o comprimento de cada osso. Meça também o maior salto da flexão em quadros consecutivos. Um osso de comprimento constante em 3D pode sumir na câmera lateral. Na versão rejeitada, a projeção do braço caiu a 14% no segundo golpe e a flexão variou até 78° num quadro. Confira os quadros 0–3, 7–11, a troca para o terceiro golpe e o retorno à presilha quando não há próximo comando. Inspecione se a mão livre atravessa a lâmina.

## Corrida e dash

Na corrida, acompanhe a sola no mundo durante o apoio, a recuperação do pé e o movimento da perna distante. Confira contrarrotação entre tronco e quadril e transições de entrada, virada e parada. No dash, verifique impulso, inclinação, estabilidade da cabeça, jatos nas solas quando presentes e retorno em solo e ar.

Para detectar patinação, fixe a câmera e meça a posição da sola no mundo durante cada apoio. Compare as duas botas, nos dois sentidos, com e sem tiro e contra uma parede. Mantenha os mesmos comandos e confira a trajetória do corpo. Rode `test_hero_attacks.tscn` e registre separadamente o desvio nas poses e a amplitude no jogo. No Aurora, a cadência correta ainda permitia 18 px de deslizamento em `ae870ba` porque o gerador mantinha a bota presa ao corpo. Com o apoio recalculado e a fase por distância, a referência passou a 2 px em 17 apoios a 60 Hz.

Entregue um trecho curto comparável a 1× e os quadros que explicam a mudança. Testes sem imagem não aprovam fluidez.
