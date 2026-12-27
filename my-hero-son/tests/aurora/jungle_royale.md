# Jungle Royale · Da Recepção ao Santuário

Abra `res://levels/rooms/room_jungle_01.tscn` com F6 no Godot 4.8 Compatibility. A Recepção liga a saída de `room_city_06` ao Salão de Apostas. A Sala VIP leva ao Jardim Imperial. Depois da Rainha de Copas, atravesse o Cofre até o Santuário do Tigre.

## Revisão contínua de 27/12/2026

A suíte `bash tools/run_tests.sh` passou nas 51 cenas, com 3.107 verificações no Godot 4.8 estável a 60 quadros fixos por segundo. A travessia contínua foi executada separadamente.

Para jogar, abra a Recepção. Para assistir ao teste automático, abra [percurso_jungle.tscn](percurso_jungle.tscn). Ele controla o jogador por comandos, sem teleportar o Miguel, reiniciar a vida ou tirar os inimigos. Usa um arquivo de teste e encerra ao terminar a entrada na arena. Para comparar tempos, rode a 60 passos fixos na raiz do repositório.

```powershell
godot --headless --path my-hero-son --fixed-fps 60 res://tests/aurora/percurso_jungle.tscn
godot --headless --path my-hero-son --fixed-fps 60 --resolution 1024x768 res://tests/aurora/percurso_jungle.tscn -- --ipad
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_casino_doors.tscn
```

| Entrada | Segundos desde o início | PV de 16 |
|---|---:|---:|
| Recepção | 0,0 | 16 |
| Salão de Apostas | 11,8 | 15 |
| Sala VIP | 83,6 | 15 |
| Jardim Imperial | 127,6 | 14 |
| Cofre | 148,9 | 11 |
| Santuário | 195,3 | 10 |

O ensaio de 11.715 passos com a semente 3519 deu os mesmos valores na execução padrão e na simulação 4∶3. São medidas de uma rota, sem estimar o tempo de um jogador. O robô espera o letreiro e o 777, busca as curas das rotas altas, usa o dash sobre a roleta e salta para acertar o coração. Uma tentativa anterior, sempre avançando e carregando o tiro, chegou à VIP com 4 PV e caiu perto do Drone da roleta. Ao testar manualmente, compare os desvios pelas curas com o piso inferior.

`test_casino_doors` passa da Cidade à Recepção e volta. Ele força uma morte durante o 777 e espera o retorno real ao farol `hollow`. Para verificar a recompensa e as portas, aplica dano letal no Tigre após a introdução e percorre Santuário → Torre → Santuário → Cofre. A luta em si é coberta por `test_boss_tiger` e `test_tiger_hunt`. A dificuldade depois da travessia ainda precisa da avaliação de Paulo.

### Conferência de som e leitura

1. Escute o assobio quando a bandeja iniciar a volta e o estalo na saída de cada salva do Crupiê. A Dama produz uma única emissão para as 16 cartas.
2. Confira uma trava por rolo e três pulsos graves em 1,2 s na área do 777. Pause e retome. Na explosão, o aro desaparece e a sucata deixa o caminho livre.
3. Repita com o volume de efeitos em zero. A trajetória da bandeja, o leque, o coração da Dama e o aro do 777 devem permitir decidir quando saltar ou recuar. O letreiro continua sinalizado pela própria fixação.
4. Os quatro sons são locais. Para regenerar só esses efeitos, use `python tools/gen_sfx.py reel_stop jackpot_pulse card_snap tray_return` e importe o projeto antes de executar os testes.

## Referência aprovada por Paulo

- Use a fachada e o balcão em `assets/sprites/jungle_royale` como referência para as peças novas. A caixa e os degraus usam os próprios recortes do mármore, do latão e do tampo vinho. A quina clara coincide com o piso de colisão.
- O letreiro ROYALE usa o emblema da fachada. A argola da direita cede, um parafuso cai e um pouco de pó se desprende. O balanço vem da fixação esquerda. Preserve a leitura pelo movimento, sem setas no piso ou brilho de alerta.
- Mantenha a cena padrão do Miguel da campanha. Confira a leitura do herói e dos apoios em 1280×720 e também com `-- --ipad` em 1024×768.
- Edite a 01 à mão. Para conferir a geometria fixa em texto, mantenha `jungle_01()` de `tools/build_jungle_rooms.py` em sincronia e use `--ascii`. O letreiro pousado é um apoio dinâmico.

## Percurso de teste com a Forma base

1. Espere perto da entrada e depois avance até o garçom levantar a bandeja. Pule na ida e novamente na volta. Faça outra tentativa pulando só na ida para conferir o dano na volta. Derrotar o garçom desarma a bandeja.
2. Pare antes das máquinas. O garçom interrompe a preparação ao perder o alvo nesse trecho. A placa oscila por 0,73 s e cai em 0,32 s. A queda tira 2 de vida. Depois do impacto dá para subir na peça, alcançar o pedestal e saltar para o balcão.
3. Passe por baixo ou ataque de cima. A Flor da Fortuna mira no peito, dispara três fichas a 390 px/s e recalcula a direção a cada 0,24 s. Cada ficha segue reta após a saída. O pedestal corta a visão. As pétalas abertas permitem contra-atacar. A cuspidora da selva conserva o arco original.
4. Para chegar à saída sem dano, carregue o tiro enquanto atravessa por baixo, salte o degrau, solte o disparo contra o segundo garçom e pule a última ficha. Antecipar esse pulo pode custar 2 de vida. Na volta, use dash e salto do degrau para alcançar o apoio estreito da flor.

## Testes na raiz do repositório

```powershell
godot --headless --path my-hero-son --import
godot --headless --path my-hero-son res://tests/test_jungle_royale.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_jungle_area.tscn
```

O primeiro teste cobre a bandeja, a queda, a pausa e a torreta. O segundo confere as portas, os checkpoints e as rotas com os inimigos removidos. Confira o ritmo com os inimigos ativos em F6.

## Sala 02 · Salão de Apostas

Abra `res://levels/rooms/room_jungle_02.tscn` com F6. A área tem 8.640 px de largura, seis vezes a largura da Recepção. O desnível de 528 px liga a entrada em y = 688 à saída em y = 160. O farol `hollow` fica em (4328, 432). A câmera desta sala enquadra mais do teto para mostrar o próximo patamar.

O arquivo `tools/build_jungle_rooms.py` contém a geometria, os inimigos e as ligações da sala. Use `python tools/build_jungle_rooms.py --salao` para regenerar somente a 02. Confira as alterações locais antes de rodar o gerador. O cenário em `salao.gd` recebe as mesmas coordenadas das colisões. O acabamento dos mezaninos e degraus vem da Recepção.

| Trecho | Decisão do jogador | O que conferir |
| --- | --- | --- |
| Primeiro Jackpot | Destruir ou aprender a sequência | O gabinete ativo tem coroa, marquise, lâmpadas e manivela. O primeiro giro lança três moedas. O segundo trava em 777. |
| Mesas Reais | Subir ou enfrentar o garçom | O caminho alto permite recuperar vida. O letreiro cai sobre o patamar seguinte e permanece como apoio. |
| Galeria dos Setes | Interromper o soco giratório com a explosão ou atacar pelas costas | A combinação 774 ainda dispara moedas. O 777 conta 1,2 s e atinge num raio de 88 px, medido até o peito de Miguel. Paredes protegem o jogador. |
| Roleta Imperial | Enfrentar a flor por cima ou o garçom por baixo | Um salto perdido devolve Miguel ao piso inferior. O farol seguinte oferece descanso e retorno seguro. |
| Ouro Verde | Passar por cima do fosso ou atravessar pela máquina | Suba pela escada de plataformas para abrir o camarote de cortinas vermelhas e achar a cura. |
| Mesa de Dados | Sair da sombra e pular os pulsos | O Dado fixa a aterrissagem antes de saltar. A face frontal conta os pulsos restantes. |
| Acesso VIP | Atrair o Segurança para o último 777 | Na quina do último patamar, avance com dash e pulo. Ao ver a preparação do Segurança, recue para a esquerda. A explosão interrompe o giro. |

### Segurança

Depois do farol, pare em x = 4560 para observar duas passadas completas. O Segurança tem 12 pontos de vida. O Jackpot tem 6 e o Garçom e o Dado têm 4 cada. O escudo protege a frente enquanto ele anda e prepara o soco. As costas ficam vulneráveis.

Ao entrar no alcance de 180 px, ele fixa a direção, planta os pés e puxa a manopla por 0,72 s. O soco tira 3 pontos de vida uma vez por giro. Salte quando ele terminar de torcer o tronco. Aproveite os 1,2 s de recuperação para contra-atacar.

O atlas `brutamontes.png` tem 64 poses do modelo 3D do Segurança, com a mesma luz e acabamento do elenco. Os quadros 0–23 são da caminhada, 24–37 da carga, 38–54 do giro e 55–63 da recuperação. Confira a troca de apoio ao entrar no alcance a meio passo e o contato da manopla nos dois sentidos. Na primeira versão, a pose de carga cortava a passada. O teste `test_salao` também verifica se Miguel consegue saltar por cima do golpe e fugir por trás.

#### Encaixe do capacete

Na revisão `acf0e32`, a viseira girava em torno do eixo do tronco enquanto o queixo ficava preso à gola. A máscara de `seguranca.gdshader` segue a inclinação da mandíbula. O capacete gira na base do pescoço antes da inclinação e do giro do tronco.

Confira os quadros 0, 12, 28–39 e 51–57 nos dois sentidos. A viseira e o queixo devem girar juntos. A gola, as fivelas e os dois suportes nas costas devem acompanhar o peito. Observe especialmente o quadro 54. Na malha local, a distância entre os vértices próximos de (0.091924, 0.251854, -0.000099) e (0.097463, 0.345507, -0.001152) deve continuar em 0,09382 unidade após as rotações, com tolerância de 0,001. Na versão anterior ela passava de 0,19 nessa pose. Meça em 3D, antes da projeção.

O modelo, as poses e o acabamento estão em `reference/jungle_royale/seguranca/`. Para gerar uma cópia de revisão, execute na raiz em PowerShell com Godot 4.8 Compatibility e uma janela gráfica. A saída deve ser um arquivo novo.

```powershell
$render = (Resolve-Path 'reference/jungle_royale/seguranca/render.gd').Path
$saida = Join-Path $env:TEMP ("seguranca-" + [guid]::NewGuid() + ".png")
godot --path my-hero-son --script $render -- $saida
```

### Regressões do salão

- `godot --headless --path my-hero-son res://tests/test_salao.tscn` cobre as sequências, pausa, guarda, pulsos, cura e retorno pelo farol. O teste de atração usa os comandos reais da Forma base.
- `test_jungle_area.tscn` mede os patamares nos dois sentidos sem os inimigos. Confira também o percurso inteiro em F6, com os inimigos ativos.
- Na revisão em 1280×720, os letreiros se sobrepunham ao HUD. A posição inicial da câmera ficou mais alta somente na 02. Confira também em 1024×768 com `-- --ipad`.
- Na primeira prévia, Paulo pediu mais destaque para os caça-níqueis ativos. As máquinas do fundo têm visor apagado. A coroa e a marquise identificam o perigo mesmo sem cor ou som.

## 03 · Sala VIP

Abra `res://levels/rooms/room_jungle_03.tscn` com F6 e use a Forma base. A sala tem 5.760 px de largura. Para regenerar só esta cena, execute `python tools/build_jungle_rooms.py --vip` na raiz e confira a diferença no Git.

1. Pare no primeiro balcão, cerca de 170 px antes do Crupiê. Veja as cartas trocarem de mão e o leque abrir. Salte quando ele soltar as três cartas. Repita o salto na segunda mão.
2. Ao ver o coração e a coroa, recue cerca de 75 px. Espere a salva circular percorrer metade da distância e pule. Saltar cedo demais deixa a carta diagonal alcançar Miguel na descida. Depois da rajada o Crupiê volta ao leque. Repita pela direita e confira se a letra Q continua legível.
3. Suba ao camarote para pegar a cura e passe pelo Garçom e pelo Jackpot. Na Grande Roleta, espere na ilha fixa e salte sobre um dos seis apoios. Na volta, tente atravessar em outra fase. Deixe Miguel cair, desvie da Flor e suba pelos apoios de uma das paredes. Confira os dois lados.
4. No Salão de Copas, aproxime-se do segundo Crupiê pela esquerda, pela direita e pelo alto. O primeiro ataque é a Dama. Antes da correção, pela direita só 9 cartas sobreviviam ao primeiro quadro e a plataforma superior não ativava o ataque. Confira as 16 direções após 40 px de voo e o dano na rota alta.
5. Na Galeria de Cristal, espere atrás da primeira coluna. Exponha Miguel e saia do lugar quando a mira fechar. O Drone deve disparar na posição marcada. Passe pelo Segurança e volte pela porta do Jardim.

`test_vip.tscn` cobre o embaralhamento, a pausa, as salvas, a esquiva, o dano, a morte do Crupiê, três posições da roleta e o disparo do Drone. `test_jungle_area.tscn` verifica as duas rotas de recuperação do fosso, os desníveis e as portas.

O atlas tem 12 poses. A casaca e os braços vêm da malha 3D. As cartas são desenhadas em relação às mãos em `dealer.gd`. Ao mudar o enquadramento, confira os centros das mãos nas poses 0, 5 e 11, depois as intermediárias. Para gerar uma cópia com Godot 4.8 Compatibility, use a GPU e um nome de arquivo novo.

```powershell
$render = (Resolve-Path 'reference/jungle_royale/crupie/render.gd').Path
$saida = Join-Path $env:TEMP ("crupie-" + [guid]::NewGuid() + ".png")
godot --path my-hero-son --script $render -- $saida
```

## 04 · Jardim Imperial

Abra `res://levels/rooms/room_jungle_04.tscn` com F6. A arena tem 640 × 368 px, com piso em Y 272. Antes de cruzar o portão, acenda o farol `clearing`. A saliência em Y 112 continua reservada à Forma Tigre. Na Base, o salto partindo do apoio em (156, 208) não deve alcançar essa altura.

1. Entre na estufa e confira se as duas paredes de raízes se fecham. Atire no escudo. O núcleo só recebe dano com o coração exposto por 1,6 s.
2. Salte quando as peças do piso subirem. Ao ver as folhas se soltarem do teto, saia da coluna de queda. Quando a coroa abrir um leque, procure uma brecha na chuva de três a cinco cartas.
3. Na segunda metade da luta, veja se as duas metades do vaso se separam antes de cada broto. Teste derrotar uma flor por tiro e outra por golpe. Vença a Rainha com uma ficha no ar e volte ao Jardim depois de carregar o save. A água deve parar e os portões devem ficar abertos.
4. Em `test_jungle_mother.tscn`, confira o log inteiro. Na revisão anterior, o resumo passava mesmo com erros de leitura de `boss_owner` na derrota da Rainha. As fichas das invocadas entram no grupo de projéteis sem esse atributo. A limpeza deve removê-las e preservar os disparos de outro chefe nas lutas em dupla.

## 05 · Cofre

Abra `res://levels/rooms/room_jungle_05.tscn` com F6. Os 5.760 px incluem uma antecâmara de 896 px a partir de X 4864. A entrada `from_tiger`, o farol `gate` e a porta estão em X 5640, 5544 e 5720.

1. Atraia o primeiro Segurança para o 777 e recue antes da explosão. Repita destruindo a máquina antes do giro e contra-ataque durante a recuperação. `test_salao.tscn` exercita os dois caminhos.
2. Use as colunas nas Barras de Ouro. Passe pelo Crupiê, procure a cura no alto do Subsolo e desvie dos pulsos do Dado. Depois do Garçom, a segunda máquina começa com 773.
3. Deixe o Drone travar a mira na Última Guarda. Passe pela coluna e siga ao farol. Confira se a vida permanece cheia depois do retorno, se a placa não cobre o aviso e se a porta leva ao Tigre.
4. Aproxime-se do farol devagar. A água começa depois de X 4980. Perto do farol, fique parado por dez segundos para ouvir uma volta completa da gravação. Confira se o som do farol continua claro. Ao voltar até a patrulha, a água deve sumir.
5. Com os efeitos desligados, identifique a arena pela estátua e pelas quedas de água. Ande de X 5580 até X 5688 e recue. As duas folhas da porta acompanham Miguel. A abertura não altera a saída em X 5720. Repita com efeitos ligados. Durante a luta a água fica mais baixa e volta ao nível do jardim após a vitória. `test_salao.tscn` e `test_boss_tiger.tscn` conferem essas mudanças de volume.

Para regenerar as cenas separadamente, use `python tools/build_jungle_rooms.py --jardim` ou `python tools/build_jungle_rooms.py --cofre` na raiz. Revise o diff antes de salvar alterações feitas no editor.

## Contato e travessia

Use `test_salao.tscn` para conferir os seis corpos com dano, o contato aéreo com o Drone, o retorno do controle e a prioridade da bandeja. O teste também verifica as duas barreiras e a coleta de cura com a Forma Base.

1. No Salão, corra contra o primeiro gabinete. Ele deve deter Miguel sem tirar vida por contato. Salte, espere o ponto alto do salto e use o dash. Repita destruindo a máquina antes de armar. Em ambos os casos confira a passagem no sentido contrário.
2. Na Galeria, encoste no Segurança durante a defesa. O contato tira 2 PV. Mesmo piscando, Miguel não atravessa a guarda. Salte sobre o soco de 3 PV ou atraia o Segurança para o raio de um 777. Passe pelas costas durante a recuperação. A barreira só pode voltar depois de Miguel sair de dentro do corpo.
3. No Cofre, passe por baixo das curas em X 1624 e X 5032. A primeira fica 64 px acima do chão e exige um salto. Para alcançar a segunda, saia do apoio em X 4836 com salto à direita e use o dash aéreo. Cada uma recupera 2 PV.

## Patrulhas do cassino

Confira os dez drones pela ordem do percurso. A Recepção tem um sobre a plataforma. O Salão de Apostas tem três, na Galeria, no Jardim de Inverno e na subida da Coroa. A Sala VIP tem três, nos Camarotes, na aproximação da roleta e na Galeria de Cristal. O Jardim Imperial tem um e o Cofre tem dois. Saia da área vigiada durante a mira no Jardim Imperial e confirme que o Drone não dispara dentro da luta da Rainha. Repita no Cofre em direção ao farol.
