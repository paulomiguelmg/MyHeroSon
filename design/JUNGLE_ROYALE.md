# Jungle Royale Casino
## Plano de produção da área do Tigre · MyHeroSon

**Campanha Aurora em 2D · Godot 4.8 estável · Compatibility · branch `Dev`**

**Ponto de partida conferido** — [`fde52ce`](https://github.com/paulomiguelmg/MyHeroSon/commit/fde52ce13248b6a804800ed8227ca22503e47961).

**Estado em 27/12/2026** — As cinco salas e o Santuário estão jogáveis na Dev. O ensaio contínuo da Forma Base terminou com 10 de 16 PV na entrada da arena. Falta a leitura de Paulo sobre o ritmo e a dificuldade da luta após o percurso.

> **Para jogar** — Abra [a Recepção](../my-hero-son/levels/rooms/room_jungle_01.tscn) com F6. Para acompanhar o percurso automático com os inimigos ativos, use [percurso_jungle.tscn](../my-hero-son/tests/aurora/percurso_jungle.tscn) e o [roteiro de teste](../my-hero-son/tests/aurora/jungle_royale.md).

**Para continuar em outro computador**, consulte primeiro o [registro de continuidade](#continuidade). O [roteiro da Tripo](#codex-no-pc) e o inventário de partida registram a proposta original. As diferenças de combate já aprovadas estão no roteiro de teste.

### Índice

1. [Ideia e decisões](#direcao)
2. [Mapa da campanha](#mapa)
3. [Arte, movimento e som](#arte)
4. [Percurso sala por sala](#salas)
5. [Inimigos e regras do 777](#elenco)
6. [A Flor da Fortuna e a Rainha de Copas](#jardim)
7. [Implementação no Godot](#godot)
8. [Codex no PC e Tripo Studio](#codex-no-pc)
9. [Ordem de produção](#producao)
10. [Validação e entrega](#qa)
11. [Registro de continuidade](#continuidade)

<a id="direcao"></a>
## 1. O cassino continua aberto

O cassino do Tigre era um jardim tropical de luxo no alto da cidade. Depois do atentado, o teto de vidro se rompeu, a irrigação ficou ligada e as plantas tomaram as mesas. Os funcionários robóticos continuam recebendo clientes. Para eles, Miguel é um intruso.

O jogador percebe isso antes de ler qualquer diálogo. Um garçom desvia de uma cadeira caída, faz uma reverência e serve uma bandeja vazia. O visor muda de expressão quando detecta Miguel. A bandeja volta como um bumerangue. Ao fundo, os rolos de uma máquina continuam girando, embora o salão esteja vazio.

**Nome de fachada** — JUNGLE ROYALE, com CASINO em corpo menor. Uma cabeça de tigre dourada, três riscos de garra e uma coroa de folhas formam o emblema. O nome curto cabe em placas e evita repetir o nome do chefe. Guardar a estátua monumental para o fim. A entrada anuncia quem manda ali, o Santuário revela a escala do domínio dele.

| Decisão | O que a equipe deve fazer |
|---|---|
| Direção escolhida | Adaptar as cinco salas da Selva ao cassino tomado pela vegetação. Preservar o percurso até o Tigre e a ligação com a Torre. |
| Ideias centrais de Paulo | Caça-níqueis vivos que explodem ao tirar 777 e garçons robóticos com bandejas que voltam. Plantas fazem parte da decoração desde a entrada. |
| Identidade do elenco | Adicionar Crupiê, Dado Mecânico, Segurança e Drone. Reinterpretar as duas plantas existentes. |
| Hipóteses de protótipo | Quantidade de inimigos, larguras de obstáculos novos, tempos, dano e frequência do 777. Os números propostos abaixo são pontos de partida para teste. |
| Preservar nesta etapa | Miguel, controles, física, habilidades, salvamentos, recompensa do Tigre, velocidade e animações do chefe, câmera e plataformas do Santuário. |
| Fora do primeiro ciclo | Converter a campanha para 3D, refazer a cidade inteira, acelerar o Tigre, criar moeda, apostas ou uma loja. As fichas são objetos do combate. |

**Pergunta para cada trecho** — O que Miguel pode observar, qual ação resolve o perigo e onde ele recupera o controle se errar? Se a resposta for sempre segurar a direita e atirar, falta uma decisão. Se a resposta exigir conhecer uma armadilha invisível, falta um aviso.

<a id="mapa"></a>
## 2. Mapa da campanha

```text
Cidade 06 ⇄ 01 Fachada e recepção ⇄ 02 Salão de apostas ↑ ⇄ 03 Salão VIP
                                                             ⇅
Torre 01 ⇄ Santuário do Tigre ⇄ 05 Cofre ⇄ 04 Jardim imperial
                                                └─ saliência da Forma Tigre na revisita
```

O trajeto é bidirecional. Na primeira passagem, Miguel chega ao Tigre com a Forma Base. A escalada especial só entra no percurso opcional de retorno. Manter os nomes de arquivo e as chaves usadas pelo save. Os nomes de cassino aparecem na arte, no mapa e na interface quando aplicável.

### Inventário conferido na revisão de partida

As medidas vêm dos limites de câmera das cenas. As posições são coordenadas locais em pixels, com Y crescendo para baixo. Os números da última coluna descrevem o jogo atual e ajudam a estimar substituições.

| Cena atual | Área | Entrada pela esquerda → chegada da direita | Conteúdo atual |
|---|---:|---|---|
| [01](../my-hero-son/levels/rooms/room_jungle_01.tscn) | 1440 × 368 | (72, 272) → (1384, 272) | 4 soldados, 2 torres, 1 cuspidora |
| [02](../my-hero-son/levels/rooms/room_jungle_02.tscn) | 640 × 768 | (72, 688) → (568, 160) | 2 soldados, 1 torre, 1 cuspidora. Farol `hollow` em (360, 320) |
| [03](../my-hero-son/levels/rooms/room_jungle_03.tscn) | 1600 × 480 | (72, 160) → (1528, 320) | 4 soldados, 1 torre, 1 cuspidora |
| [04](../my-hero-son/levels/rooms/room_jungle_04.tscn) | 1152 × 368 | (72, 272) → (1080, 272) | Planta-mãe, dois portões de cipós e farol `clearing` em (200, 272) |
| [05](../my-hero-son/levels/rooms/room_jungle_05.tscn) | 896 × 368 | (72, 272) → (776, 272) | 2 soldados, 1 torre, 1 cuspidora. Farol `gate` em (680, 272) |
| [Santuário](../my-hero-son/levels/rooms/room_boss_tiger.tscn) | 800 × 450 | (88, 240) → (712, 240) | Tigre V3, três apoios, saídas para a Selva e a Torre após a vitória |

Há **12 soldados, 5 torres e 4 cuspidoras fixas** nas cinco salas. Começar trocando encontros, sem somar automaticamente o elenco novo aos 21 inimigos existentes. As plantas invocadas no Jardim ficam fora dessa conta.

**Portas e retornos que precisam sobreviver**

- Cidade 06 ↔ 01 usa `from_city_06` na recepção e `from_jungle_01` na cidade.
- Entre salas consecutivas, preservar `from_jungle_XX` com o número da sala de origem, inclusive na volta e nas bordas de passagem aérea.
- A porta em (856, 272) da 05 leva a `start` na arena. Voltar à 05 usa `from_tiger`. A Torre recebe `from_tiger` e devolve o herói em `from_giraffe` na arena.
- Reabrir um save antigo no meio da rota deve manter Forma, vida, farol, subchefe vencida e portas já liberadas. Verificar o retorno sem colocar o herói dentro de uma área de transição.

<a id="arte"></a>
## 3. Arte, movimento e som

### Referência que já está no Git

![Pintura do Santuário com tigre de pedra, cachoeiras e cidade ao luar](../my-hero-son/assets/backgrounds/tiger_sanctuary.png)

*Pintura de fundo da arena existente. Serve como guia de luz, contraste e vegetação. A fachada e os salões terão composições próprias.*

| Elemento | Aplicação na fase | Verificação no jogo |
|---|---|---|
| Mármore preto e azul-petróleo | Bases dos balcões, pilares e degraus. Veios com pouco contraste. | Uma emenda decorativa não pode parecer um buraco. |
| Dourado envelhecido | Emblemas, bordas de máquinas e ornamentos do Tigre. Reservar o dourado mais forte para ações importantes. | Comparar o brilho do aviso com o da decoração no mesmo quadro. |
| Esmeralda e turquesa | Copas, névoa e reflexos das cascatas. Filete claro nas superfícies onde Miguel pode pousar. | A borda iluminada coincide com a colisão dos pés até as pontas. |
| Vinho e veludo | Tapete de recepção, cortinas e forro das mesas. | Manter os disparos vermelhos e o reator do Miguel visíveis. |
| Neon e âmbar | Neon de fundo suave. Três pulsos, mudança de forma e movimento para avisos de combate. | Conferir em tons de cinza e sem áudio. Um aviso continua legível sem distinguir cores. |
| Vegetação | Palmeiras em vasos na 01, raízes por baixo das máquinas na 02, copa rompendo o vidro na 03, domínio total na 04, raízes entrando no cofre na 05. | Folhas de primeiro plano não escondem pés, projéteis, saídas ou o núcleo da Rainha. |

**Composição da primeira tela** — Na parte superior, letreiro cortado por um cipó e o tigre dourado. No meio, vidro quebrado, balcão e uma cascata interna. Na faixa de combate, piso nítido e espaço escuro atrás dos personagens. A lua da cidade aparece através do átrio. Na volta do cassino, reconhecer a rua pelo vidro antes de alcançar a porta.

**Camadas propostas** — Cidade distante quase imóvel, arquitetura do salão em paralaxe lenta, máquinas decorativas menos saturadas, pista de combate no espaço do mundo e poucos reflexos na frente. Em câmera vertical, desenhar o poço inteiro da 02. Evitar esticar uma pintura horizontal. Os objetos perigosos ficam alinhados às colisões, fora do efeito de paralaxe.

**Animação** — Na escala final de 640 × 360, reconhecer um garçom pela bandeja, o Crupiê pelo leque e o Segurança pelo escudo. Fixar pivôs nos pés e comparar os dois sentidos. Conferir preparação, contato, retorno e pose de repouso. No garçom, seguir ombro, cotovelo, punho e aro da bandeja quadro a quadro. O objeto deixa a mão uma vez e volta à palma aberta. Nunca desenhar duas bandejas na mesma ação.

**Som em jogo** — Cada rolo estala ao travar. O 777 dá três pulsos graves em 1,2 s, sincronizados com o aro. A água recua quando há contagem ativa. O Garçom sinaliza a volta da bandeja com um assobio. O Crupiê produz um estalo por salva, inclusive na Dama. As pistas de movimento continuam legíveis com os efeitos desligados.

<a id="salas"></a>
## 4. Percurso sala por sala

Os intervalos abaixo são propostas de distribuição dentro das dimensões atuais. Conferir piso, altura livre, câmera e pontos de chegada no editor antes de posicionar objetos. O primeiro protótipo pode usar uma cena isolada que instancie uma cópia da 01 sem alterar a campanha.

### 01 · Fachada e recepção

**Objetivo** — Ensinar que os objetos de um cassino abandonado ainda funcionam. Fazer o jogador olhar para trás depois de evitar o primeiro arremesso.

| Faixa X proposta | Cena e ação | Falha e recuperação |
|---|---|---|
| 0–220 | Calçada molhada, porta da cidade e entrada iluminada. Mostrar o emblema e um garçom ao fundo. | A chegada nos dois sentidos permite parar, virar e ler a sala. |
| 220–510 | Um garçom substitui o primeiro soldado, hoje em X 328. Ele apresenta a bandeja e trava a mira. | Quem pular cedo pode ser pego pela volta. Deixar piso livre para a segunda esquiva. |
| 510–810 | A fixação de uma letra se rompe. Poeira, balanço e sombra anunciam onde ela vai cair. | Sair da sombra ou esperar. A peça pousada libera um caminho de retorno por cima ou ao lado. |
| 810–1120 | Recepção com dois níveis. A Flor da Fortuna abre a boca num vaso acima do balcão. | A torreta mira de novo a cada uma das três fichas. Saltar para atingir a boca ou cruzar no intervalo. |
| 1120–1320 | Segundo garçom com distância diferente. Uma vitrine mostra uma máquina girando em segurança. | Testar primeiro sem a Flor ativa. Não permitir uma bandeja invisível na chegada da 02. |
| 1320–1440 | Corredor para o salão. A iluminação muda para verde. | Área de orientação sem dano e sem queda sobre a saída. |

**Primeiro corte jogável** — Entregar o trecho de 0 a 810 com o restante atravessável. Preservar o regresso pela fachada. A máquina da vitrine só demonstra os rolos. O primeiro 777 perigoso acontece na sala seguinte.

**Critério de aprovação** — Assistindo à cena sem instrução, Paulo consegue apontar a parte do letreiro que cai e prever a volta da bandeja. Gravar uma esquiva completa e um erro seguido de recuperação. Conferir se o efeito de impacto não encobre o próximo apoio.

### 02 · Salão de apostas

**Objetivo** — Subir entre mezaninos usando as máquinas como ameaça e oportunidade. A diferença de altura entre as entradas é 528 px.

1. **Piso inferior** — Uma máquina isolada em frente a uma coluna larga. Primeiro giro ensina as moedas. Segundo giro demonstra a contagem do 777 com espaço para recuar. Não trancar a rota esperando um sorteio.
2. **Mezanino** — Duas fileiras de rolos ao fundo. Uma máquina ativa e um Segurança em uma pista visível. Atrair o escudo para a área da explosão ou ultrapassar o Segurança quando ele recuperar o equilíbrio.
3. **Farol** — Manter `hollow` em uma área tranquila. Ao renascer, nenhuma máquina pode estar no último instante da contagem.
4. **Saída alta** — Apresentar o Dado Mecânico sozinho. A sombra no patamar anuncia o quique. Reservar um apoio para esperar a sequência e uma rota de descida para quem voltar da 03.

**Falha e retorno** — Errar um salto leva a um patamar inferior conhecido. Repetir a subida sem depender da presença de uma máquina já destruída. Um 777 fora da tela não deve acertar Miguel de surpresa.

### 03 · Sala VIP

**Objetivo** — Alternar corrida, salto curto e dash aéreo. A chegada é alta, a saída fica embaixo e há espaço para recuperar uma queda.

- **Entrada** — O Crupiê embaralha e abre três cartas em leque. A Dama de Copas anuncia uma salva circular. Há espaço para aprender as duas esquivas antes do primeiro patamar móvel.
- **Centro** — Uma roleta gigante move setores de apoio. Marcas gravadas no aro mostram o sentido de rotação. O jogador pode esperar em uma ilha fixa, pegar carona ou cortar caminho pelo ar. Usar colisão apenas nos setores desenhados como sólidos.
- **Piso inferior** — Quem perde o apoio cai perto de uma mesa quebrada. Uma rota curta de parede oferece retorno. Testar primeiro o poço sem inimigo e só depois colocar a Flor no fundo.
- **Saída** — Um Drone varre a sala entre lustres. Esconder-se atrás de uma coluna ou passar antes da mira fechar. Suspender a salva do Crupiê se as duas ameaças eliminarem a última saída.

**Critério** — Completar a ida e a volta em pelo menos três posições iniciais da roleta. Sem prender o herói no teto, empurrá-lo para dentro das mesas ou exigir um salto cego.

### 04 · Jardim imperial

**Objetivo** — Revelar que a vegetação cresce a partir do sistema de irrigação do próprio cassino. A coroa do logotipo reaparece como parte da Rainha de Copas.

- A chegada em X 72 oferece uma pausa. Preservar o farol `clearing`, a parede lisa e o acesso opcional acima do galho.
- A luta conserva o piso em Y 272, a janela de 640 × 368 iniciando em X 400, os portões em X 424 e 1016 e a Planta-mãe em X 944.
- As raízes fecham a área depois que Miguel entra. Não bloquear a rota durante a chegada, a derrota da Rainha ou o retorno com a sala vencida.
- O colapso da coroa apaga a irrigação. Um veio de luz desce até a porta do cofre. Conservar a vitória no save. Ver [combate da Rainha](#jardim).

**Revisita** — A Forma Base continua sem alcançar a saliência exclusiva. Com a Forma Tigre, escalar a partir do apoio próximo de (156, 208) e chegar a Y 112. Não criar um atalho involuntário com um vaso alto ou uma plataforma nova.

### 05 · Cofre

**Objetivo** — Combinar os desafios do cassino ao longo de 5.760 px e reservar a antecâmara final para uma pausa antes do chefe.

- **Entrada** — Porta circular aberta à força, barras douradas e raízes entre os dentes da trava. Corredor livre para retornar ao Jardim.
- **Defesa** — Um Segurança protege uma máquina. O jogador pode passar pelas costas durante a arrancada, atacar após a freada ou usar o 777. O Segurança continua vencível se a máquina for destruída cedo.
- **Vigilância** — Um Drone patrulha o trecho seguinte. Só iniciar a marcação quando existir uma cobertura útil dentro da tela. Se o espaço for insuficiente, alternar o Drone e o Segurança, sem empilhá-los.
- **Curas** — Os desvios em Barras de Ouro e antes da comporta rendem 2 PV cada. Os apoios altos do Subsolo e do Tesouro conservam 4 PV cada. Correr pelo piso até o farol não recolhe as duas curas menores.
- **Chegada** — A última patrulha termina antes do farol `gate`. A antecâmara começa em X 4864 e mantém a porta a 856 px do início desse trecho, em X 5720. Pela comporta, a lua ilumina a estátua e as cascatas da arena. A água começa depois da patrulha, ganha volume perto do farol e fica baixa durante o duelo. As folhas da porta se afastam quando Miguel chega perto.

### Final · Santuário do Tigre

A sala já construída é a saída do cofre para um jardim suspenso. Repetir a forma dos olhos da estátua no emblema das salas anteriores. Evitar letreiros publicitários sobre o rosto de pedra.

Manter a área útil de 752 px entre paredes. Os apoios laterais têm 128 px de largura a 162 px do chão. O central tem 136 px a 80 px do chão. A Forma Base chega às laterais por salto de parede ou salto com dash aéreo a partir do centro. Conservar os vãos laterais de 60 px e o chão fechado até a parede direita. O Tigre continua usando as paredes e a pista inferior. Aceleração do chefe será avaliada separadamente.

<a id="elenco"></a>
## 5. Elenco e combate

### Valores iniciais para o protótipo

Todos os valores desta tabela são propostas. Medir no Godot com a Forma Base antes de fixar números. O aviso vai do primeiro sinal inequívoco até a liberação do ataque. O tempo de voo vem depois.

| Inimigo | PV propostos | Ataque e dano em PV | Aviso inicial | Resposta que deve funcionar |
|---|---:|---|---:|---|
| Garçom robótico | 4 | Bandeja, 1 por lançamento | 0,55 s | Saltar na ida e observar a volta ou se aproximar para contra-atacar |
| Jackpot | 6 | Moeda, 1. Explosão, 3 | 0,6 s para moedas. 1,2 s após o terceiro 7 | Recuar, trocar de nível ou levar outro inimigo ao raio |
| Crupiê | 5 | Cartas, 1 por contato | 0,96 s de embaralhamento + 0,34 s de leque ou 0,80 s de Dama | Saltar o leque. Recuar e saltar entre os raios da Dama. |
| Dado Mecânico | 4 | Queda, 2. Pulso, 1 | 0,6 s | Sair da sombra e contar os pontos da face |
| Segurança | 12 | Soco giratório, 3. Contato, 2 | 0,72 s | Cruzar por cima, punir a freada ou atrair ao 777 |
| Drone | 3 | Disparo travado, 1 | 0,75 s | Quebrar a linha de visão ou mudar de direção depois da marcação |

**Contato no cassino** — Garçom, Crupiê, Drone e Flor da Fortuna tiram 1 PV. Dado e Segurança tiram 2 PV. O esbarrão dá um recuo curto de 0,12 s e preserva a trajetória vertical. Se a arma e o corpo acertarem no mesmo instante, conte apenas a arma. Aplique a invencibilidade normal de Miguel.

O caça-níquel inteiro é sólido e não machuca ao toque. É possível saltar sobre ele, destruí-lo antes de armar ou recuar para esperar a explosão. A sucata libera a passagem. O Segurança bloqueia a passagem de guarda erguida. No giro, só o punho dá dano. Na recuperação, inclusive após um 777, dá para passar por ele ou contra-atacar. Os demais inimigos da campanha mantêm as regras anteriores.

### Garçom robótico · primeiro inimigo a produzir

**Aparência** — Robô alto de cintura estreita, fraque verde-escuro com vivo dourado, gravata vinho, visor âmbar e luvas claras. Bandeja oval de metal polido com filete turquesa. A mão livre leva um pano dobrado. A pose de serviço deve ser reconhecível de perfil mesmo sem textura.

**Ciclo para animar**

1. Patrulha curta entre mesas. Desacelera antes de virar e mantém a bandeja nivelada.
2. Para com os dois pés apoiados. Faz meia reverência e puxa a bandeja atrás do ombro. A borda acende e o visor fixa a altura do alvo.
3. O tronco gira, o cotovelo estende, a palma abre e o objeto se desprende do ponto real de lançamento.
4. A bandeja sai quase horizontal, desacelera no limite e retorna em arco. Marcar a curva com rastro curto. Na primeira sala, testar alcance de 190 px, ida de 0,65 s e volta de 0,85 s. Não corrigir a trajetória continuamente para perseguir Miguel.
5. O garçom acompanha o retorno com a mão aberta. Os dedos fecham no contato. Há 0,7 s de recuperação antes de decidir o próximo ataque.

**Casos que quebram a ilusão** — Se o garçom cair antes da volta, a bandeja perde o ataque e cai como sucata. Se tocar uma coluna sólida, antecipar a curva sem atravessar a parede. Se o jogador trocar de lado, completar o gesto sem espelhar o corpo no meio do arremesso. Definir um identificador por lançamento e limitar a uma bandeja ativa por garçom.

**Teste visual obrigatório** — Comparar os dois sentidos na preparação, no último quadro preso à mão, no primeiro quadro em voo e na captura. Distância entre palma e ponto de pega no contato de até 1 px lógico como meta. Conferir também a imagem em movimento, pois o número sozinho não revela pulso invertido ou dedos atravessando o aro.

### Jackpot · caça-níquel monstro

**Aparência** — Gabinete baixo e pesado, pés mecânicos, boca no coletor de moedas, três rolos grandes, alavanca lateral e uma raiz prendendo a base. Uma máquina decorativa tem visor apagado e base fechada. A ativa se inclina e acompanha Miguel com os rolos.

**Regra principal** — Ao fechar **7 · 7 · 7**, a máquina trava, anuncia o raio e explode. O objetivo é ensinar o jogador a usar o perigo a seu favor.

| Estado | O que se vê | Regra proposta |
|---|---|---|
| Espera | Alavanca solta, luz baixa | Começar com Miguel na região do encontro e a máquina visível. |
| Giro | A alavanca desce. Os rolos param da esquerda para a direita. | Definir o resultado uma única vez. Os rolos exibem o mesmo resultado usado pela lógica. |
| Combinação comum | Coletor se abre. | Soltar três moedas espaçadas, com intervalo inicial de 0,18 s. Recuperar por 1 s. |
| Dois setes | A máquina balança e pausa antes de revelar o último símbolo. | Se o terceiro não for 7, resolver como tiro comum. O aviso de explosão só aparece com três setes. |
| 777 armado | Travamento dos três rolos, aro no chão, três pulsos em 1,2 s | Interromper moedas, fixar o centro e mostrar toda a área perigosa. Golpear o gabinete não antecipa o dano. |
| Explosão | O aro se fecha. A carcaça abre de dentro para fora. | Aplicar dano uma única vez aos alvos elegíveis, depois apagar a área de dano. |
| Sucata | Peças escuras, fumaça curta | Sem dano residual ou bloqueio da passagem. Não reaparecer enquanto a mesma visita estiver ativa. |

**Previsibilidade e justiça**

- Sala 02, primeiro encontro de ensino — programar um giro comum seguido de 777 se a máquina sobreviver. Se Miguel a destruir cedo, o caminho continua aberto.
- Encontros seguintes — testar uma sequência limitada com um 777 até o quarto giro, se o combate durar. Variar a ordem com uma semente reproduzível. Evitar dois avisos finais simultâneos no mesmo patamar. Não associar a mecânica a dinheiro, prêmio ou aposta do jogador.
- Começar com raio de 88 px e contagem de 1,2 s. A Forma Base corre a 135 px/s. Em 1,2 s percorre até 162 px em pista livre. Reservando 0,35 s para reação restam cerca de 115 px. Isso dá margem nominal para sair, mas paredes, corpo e aceleração exigem teste real. Se um canto impedir a fuga, deslocar a máquina ou aumentar o aviso.
- Definir se o tamanho da vítima entra na conta e desenhar o limite com a mesma regra da colisão. Um piso ou coluna sólida entre centro e alvo protege quem está atrás. Partículas podem atravessar o limite sem causar dano.
- Proposta de dano amigável — 5 PV em inimigos comuns. No Segurança, quebrar a guarda e expor o corpo por 1 s. Evitar dano em chefes, portas, faróis e colecionáveis.
- Se houver outra máquina no raio, ela gira e exibe 777 antes de iniciar **sua própria contagem completa**. No primeiro teste permitir apenas uma propagação. Não encurtar uma contagem em curso, rearmar sucata ou permitir ciclos entre A e B.
- Não iniciar giros com a máquina fora da câmera. Se Miguel sair durante a contagem, nenhum dano sem aviso legível pode alcançá-lo. Na transição de sala, cancelar ações pendentes do encontro. Pausar congela rolos, pulsos e dano juntos.

**Experimento** — Gravar o mesmo encontro de duas maneiras. Na primeira, Miguel elimina a máquina cedo e enfrenta o Segurança. Na segunda, atrai o Segurança ao aro e sai antes da explosão. Comparar tempo, dano sofrido e clareza da causa. Manter as duas rotas viáveis.

### Crupiê · leque e Dama de Copas

O Crupiê passa as cartas de uma mão para a outra em cascata. Ao abrir o leque, dispara três cartas ao mesmo tempo, uma para baixo, uma reta e uma para cima. Se puxar a Dama de Copas, levanta a carta com a coroa e o coração, sustenta a pose e lança 16 cartas em todas as direções. O chão e as paredes interceptam as cartas. Ao recolher o baralho, dá 0,8 s para o contra-ataque.

O Crupiê da entrada começa com dois leques e uma Dama. O da varanda começa com a Dama e depois lança dois leques. Ambos repetem o ciclo e só contam os disparos realizados. As cartas de copas atravessam os apoios finos para alcançar a rota alta. As paredes e o piso sólido continuam protegendo o jogador. A Dama é uma carta do baralho e a Rainha de Copas é a planta do Jardim Imperial.

### Dado Mecânico · controle de pouso

Cubo de marfim com quinas de bronze e pontos luminosos. Antes de saltar, comprime a suspensão. Durante o voo, trava a posição de chegada e exibe a sombra no piso. Ao pousar, a face voltada à câmera determina o número de pulsos. Introduzir faces de 1 a 3. Habilitar 4 a 6 apenas se o intervalo entre pulsos ainda permitir atravessar. O cubo repousa entre sequências e deixa uma lateral exposta. A rotação visual não deve mudar a área de colisão a cada quadro.

### Segurança · quebra de guarda

O Segurança avança a 66 px/s e bloqueia pela frente na defesa. Finca o pé traseiro, trava o destino do soco e gira por 0,45 s. A recuperação de 1,2 s abre espaço para passar pelas costas. O teste do Salão cobre a passagem sem Jackpot e a quebra da guarda pelo 777.

### Drone de vigilância · domínio do espaço aéreo

Pequeno robô com lente de segurança e hélices protegidas por dois aros. O cone de busca é informativo e não machuca. A mira fecha sobre a última posição vista, acende uma linha fina e dispara uma vez. Colunas interrompem a detecção antes de travar. Depois do travamento o tiro não persegue o herói. O Drone precisa baixar periodicamente até uma faixa alcançável pela Forma Base. Testar se a mira se distingue de cachoeiras, cabos e reflexos.

<a id="jardim"></a>
## 6. Transformação das plantas

### Flor da Fortuna

A [torreta](../my-hero-son/entities/enemies/fortune_flower/torreta.gd) atualiza a mira entre as fichas. Depois do lançamento cada ficha mantém a direção. O vaso permanece fixo e as pétalas escondem a boca vulnerável.

| Elemento existente | Nova leitura | Limite de integração |
|---|---|---|
| Boca fechada | Botão de flor com brasão | Escudo ativo. Um acerto bloqueado produz faísca. |
| Abertura | Pétalas afastam, núcleo acende | Aviso de 0,36 s. |
| Ficha da torreta | Rajada dirigida ao peito do Miguel | Três tiros retos a 390 px/s com intervalo de 0,24 s. |
| Após abrir | Núcleo exposto e caule recuando | Janela de 0,92 s, incluindo os três tiros. |

Conferir as quatro instâncias fixas e a versão menor invocada pela Rainha. A arte reduzida ainda precisa mostrar quando é possível acertar a boca.

### Rainha de Copas

Adaptar a [Planta-mãe](../my-hero-son/entities/bosses/jungle_mother/boss_jungle_mother.gd) sem romper a persistência. Conservar `boss_id = jungle_mother`, a marca `subboss_jungle_mother` e a lógica do [encontro](../my-hero-son/levels/subboss_encounter.gd). O nome visível pode mudar independentemente desses identificadores.

**Entrada** — Sob um lustre caído, raízes levantam uma mesa de cartas. O tampo se abre como uma flor e revela um núcleo em forma de coração. A coroa acompanha a cabeça até a derrota. Mostrar claramente a diferença entre pétalas blindadas e núcleo vulnerável.

| Ação | Sinal | Resposta | Base atual a preservar no primeiro passe |
|---|---|---|---|
| Varredura rasteira | Uma raiz levanta as peças do piso em sequência | Saltar o cipó e se aproximar durante o recuo | 0,7 s de aviso e 2 PV de dano |
| Cipós verticais | Folhas e pequenos naipes caem dos pontos marcados | Sair das marcas sem correr para o golpe seguinte | 0,9 s de aviso, 2 quedas e 2 PV de dano por ataque |
| Chuva de cartas | A coroa se abre em leque | Ler os arcos e ocupar a faixa vazia | Preservar o padrão de 3 a 5 sementes e o aviso de 0,5 s |
| Fúria | Vasos laterais racham antes das flores surgirem | Eliminar uma boca aberta ou priorizar o núcleo | Limite atual de 2 cuspidoras invocadas |
| Recuperação | A coroa se separa do coração | Avançar, atirar ou golpear | 24 PV de vida da subchefe e janela de abertura de 1,6 s |

**Risco já registrado no projeto** — O [roadmap](../ROADMAP.md) registra um erro relatado ao matar uma cuspidora invocada. Antes de trocar a arte, tentar reproduzir a falha na versão de partida. Testar morte por tiro, golpe, morte da última flor no mesmo quadro da Rainha e saída da sala com projétil no ar. Registrar o erro se ocorrer. Manter a investigação separada da mudança visual e só marcar a correção com evidência.

<a id="godot"></a>
## 7. Implementação em Godot 4.8

### Fontes que governam a área

- [Regras do repositório](../AGENTS.md), [arquitetura](../CLAUDE.md), [visão do jogo](GAME_BRIEF.md) e [skill do projeto](../.agents/skills/myheroson-dev/SKILL.md).
- [Forma Base](../my-hero-son/data/forms/base_form.tres) — corrida 135 px/s, impulso 480 px/s, gravidade 1350 px/s², dash 315 px/s por 0,45 s e um dash aéreo. O salto simples idealizado sobe cerca de 85 px. Medir no jogo os limites reais e deixar folga para antecipação.
- [Gerador das salas](../tools/build_jungle_rooms.py) — produz as cinco cenas da Selva. Antes de regenerar, conferir diferenças entre o script e as cenas atuais. Rodar primeiro numa cópia de trabalho descartável. Evitar perder arte manual, entradas ou ajustes feitos depois da geração.
- [Dano](../my-hero-son/components/hitbox_component.gd), [recebimento de dano](../my-hero-son/components/hurtbox_component.gd) e [vida](../my-hero-son/components/health_component.gd) — reutilizar a infraestrutura de combate. Não introduzir outra barra de vida ou um segundo sistema global.
- [Sala](../my-hero-son/levels/room.gd), [portas](../my-hero-son/levels/props/scene_door.gd) e [arena](../my-hero-son/levels/full_width_arena.gd) — preservar entrada, câmera, retorno, pausa e adaptação ao tablet.

### Organização proposta para recursos novos

```text
my-hero-son/
  assets/backgrounds/jungle_royale/     pinturas e camadas de cenário
  assets/sprites/jungle_royale/         atlas finais com transparência
  levels/props/jungle_royale/           letreiro, roleta, iluminação, vasos
  entities/enemies/casino_waiter/       garçom, bandeja e testes de ancoragem
  entities/enemies/casino_jackpot/      rolos, moedas, aviso de explosão
  entities/enemies/casino_dealer/       crupiê e cartas
  tests/                               cenas de regressão e leitura dos encontros
```

Esses caminhos são uma proposta. Criar pastas conforme a necessidade. Manter as cenas oficiais em `levels/rooms/room_jungle_01.tscn` a `room_jungle_05.tscn`. Antes de trocar um recurso compartilhado, localizar todas as instâncias. Um soldado usado na cidade não deve virar garçom no resto da campanha.

### Contratos de comportamento

1. **Separar arte e colisão.** Raiz nos pés, corpo estável, desenho em um filho visual, pontos de saída definidos na pose. A animação de respirar não desloca o piso nem estica a área de dano.
2. **Temporalidade.** Avançar estados de ataque com física e tempos em segundos. Separar a liberação do projétil do efeito de brilho. Pausa e retomada preservam o instante do lançamento.
3. **Propriedade.** Uma bandeja sai do garçom para o mundo e continua em coordenadas globais quando ele vira. Guardar o vínculo necessário para o retorno. Invalidar referências ao morrer ou mudar de sala.
4. **777.** Usar a mesma origem e o mesmo raio para aviso, consulta e teste. Remover duplicatas por entidade atingida. Separar dano em Miguel, dano amigável e ativação de gabinete vizinho. Fixar a ordem de resolução durante os testes.
5. **Leitura.** Impedir que efeitos atrasem o comando, que a câmera esconda o ataque ou que elementos decorativos recebam colisão sem motivo.
6. **Escopo.** Se a adaptação de uma sala exigir mexer em física, controles ou save, registrar o impedimento e testar uma alternativa local antes de alterar regras compartilhadas.

<a id="codex-no-pc"></a>
## 8. Continuar no Codex do PC com a Tripo Studio

### 8.1 Abrir o repositório certo

No computador que tem o MCP, abrir o clone da campanha em uma conversa **Local** do Codex. No PowerShell, dentro da pasta do repositório, conferir o estado antes de atualizar.

```powershell
Set-Location (git rev-parse --show-toplevel)
git status -sb
git remote -v
git branch --show-current
```

O remoto esperado é `paulomiguelmg/MyHeroSon`. Se houver edição local, examinar o diff antes de mudar de branch ou integrar arquivos. Com a árvore limpa, atualizar a `Dev`.

```powershell
git switch Dev
git pull --ff-only origin Dev
git log -1 --oneline
Get-Content .\design\JUNGLE_ROYALE.md -Encoding UTF8 -TotalCount 12
```

Se o clone trouxer somente outra branch, buscar a referência com `git fetch origin Dev:refs/remotes/origin/Dev` e usar `git switch --track origin/Dev` apenas se não existir uma `Dev` local. Não descartar arquivos de importação ou do projeto para forçar um pull. Abrir `my-hero-son/project.godot` no Godot 4.8. O laboratório do Mirante é um projeto separado.

### 8.2 Primeira mensagem para colar na conversa local

> Estou retomando o MyHeroSon na Dev. Leia AGENTS.md, a skill myheroson-dev, o roteiro de Tripo da skill e design/JUNGLE_ROYALE.md, especialmente o registro de continuidade. Confira o Git e abra a Sala 01 e o Santuário para entender o padrão visual e a escala. Vamos começar pela fachada e pelo garçom. Verifique se o MCP local da Tripo Studio está disponível e autenticado com uma operação de leitura sem cobrança. Informe o saldo somente se o serviço expuser essa consulta. Prepare a primeira amostra e informe o custo e o que falta autorizar antes de gerar. Não envie arquivos privados, não consuma créditos e não troque de provedor sem minha autorização. Enquanto isso, avance no protótipo local da recepção e no teste de ida e volta da bandeja sem alterar a campanha publicada. Preserve a velocidade do Tigre, a arena, a main e os backups.

### 8.3 Verificar o MCP sem gastar

1. Consultar as ferramentas da conversa local. Procurar o servidor pelo nome cadastrado, por exemplo `tripo_ai`. O catálogo visível indica descoberta das ferramentas. Confirmar a conta com uma leitura autenticada gratuita documentada, se disponível.
2. Se a CLI estiver instalada, `codex mcp list` mostra os servidores. Se for preciso renovar OAuth, usar `codex mcp login tripo_ai` substituindo pelo nome exato. Concluir no navegador do próprio PC. O servidor oficial é `https://msapi.tripo3d.ai/mcp`. Deixar vazio o campo de variável de ambiente de Bearer no fluxo OAuth.
3. Se a consulta de saldo não existir, registrar **saldo desconhecido**. A quantidade de ferramentas conectadas e os tokens do catálogo não dizem quantos créditos restam.
4. Se o login falhar, registrar a etapa e continuar o trabalho local que independe dele. Não pedir senha, chave, link de callback ou QR no chat. Não guardar credenciais, dados de conta ou links temporários no Git.
5. Seguir o [roteiro local de Tripo](../.agents/skills/myheroson-dev/references/tripo.md). A configuração da nuvem e a do Windows podem ser diferentes. O repositório transfere o contexto de produção entre conversas. A sessão OAuth permanece no cliente autenticado.

### 8.4 Qual ativo vale uma geração

**Recomendação inicial** — Usar a Tripo para testar um **garçom robótico de perfil**, caso Paulo autorize. A silhueta é nova e a bandeja exige uma articulação convincente. O resultado permite avaliar se um modelo 3D melhora a consistência dos movimentos na experiência 2D. Se o objetivo do primeiro teste for apenas cenário, escolher em vez dele uma máquina Jackpot estática. Realizar uma única amostra inicial.

| Ativo | Caminho recomendado | Decisão após o teste |
|---|---|---|
| Garçom | Corpo em 3D, mãos separadas e bandeja independente. Renderizar poses para 2D. | Só avançar se a captura e a soltura forem legíveis nos dois sentidos. |
| Jackpot | Gabinete com janelas vazias e alavanca legível. Desenhar os rolos e o 777 no Godot. | Reaproveitar o gabinete e variar estado, iluminação e dano. |
| Letreiro e logotipo | Arte local em camadas com texto controlado. | Evitar letras inventadas, invertidas ou deformadas pela geração. |
| Rainha e Flor | Partir da função e da escala da planta que já existe. | Só gastar numa nova malha se as vistas necessárias justificarem. |
| Fundo e vegetação | Pintura 2D, elementos repetíveis e iluminação no Godot. | Manter o foco em profundidade e contraste. Uma malha por folha aumentaria trabalho sem ganho demonstrado. |

### 8.5 Briefing da primeira malha

**Objetivo da amostra** — Julgar proporções e clareza da pose de serviço. O primeiro trabalho não inclui automaticamente textura paga, rig, animação, vistas adicionais ou novas gerações.

**Descrição pronta para adaptar à operação disponível**

> Robô garçom original de um cassino tropical art déco abandonado. Silhueta esguia, pés estáveis e mãos grandes o suficiente para leitura lateral. Cabeça metálica compacta com visor âmbar, fraque verde-esmeralda escuro, gravata vinho e filetes de latão. Ombros, cotovelos e punhos claramente separados. Braços levemente afastados do corpo, mão de serviço aberta, palma voltada para cima, dedos separados, sem bandeja fundida à malha. A outra mão fica livre. Proporções consistentes da frente até as costas. Personagem inteiro, sem cenário, sem pedestal, sem texto e sem adereços soltos. Preparado para silhueta de jogo de plataforma visto de lado.

Se a operação usar uma imagem, enviar somente a referência específica autorizada por Paulo. A pintura do Santuário dá o tom do projeto e não representa o corpo do garçom. Para imagem destinada a sprite, solicitar transparência quando suportada ou fundo sólido contrastante, verificar o canal alfa real e inspecionar as bordas. Para uma malha, verificar a ausência de cenário incorporado à geometria.

### 8.6 Da malha ao jogo

1. Conferir o que a ferramenta realmente entrega. Caso haja exportação GLB, abrir o arquivo em uma cena de inspeção local. Se faltar rig, avaliar a pose sem apresentar o modelo como animado.
2. Inspecionar frente, costas e perfis. Reprovar dedos fundidos, palma atravessada, desnível entre botas, ombros invertidos, peças flutuando ou bandeja colada ao braço.
3. Produzir a bandeja separadamente com origem no ponto de pega. Usar duas marcações na mão e no objeto para comparar alinhamento no lançamento e na captura.
4. Testar três poses locais antes de um ciclo completo. Servir, lançar e receber. Fixar distância da câmera ortográfica, iluminação, referência de altura e linha dos pés. Comparar com Miguel em escala de jogo.
5. Se a malha ajudar, exportar os quadros com fundo transparente, mesma caixa por ação e pivô consistente. Conferir sobre fundo claro e escuro. Montar o atlas e testar o movimento no Godot com a bandeja como projétil independente.
6. Se o teste falhar, classificar a causa entre conceito, malha, articulação, câmera ou importação. Corrigir localmente o que for possível antes de gastar em outra tentativa.
7. Manter no Git somente arquivos úteis à produção e à reprodução do resultado. Não incluir vídeos, tentativas descartadas, caches, downloads temporários ou modelos redundantes. Documentar a origem e os direitos de uso dos recursos adotados.

### 8.7 Controle de custo

| Campo | Registro inicial |
|---|---|
| Serviço escolhido para o teste 3D | Tripo Studio via MCP do computador de Paulo |
| Conta e saldo | A confirmar na sessão local. Sem consulta de conta nesta entrega. |
| Teto autorizado por este documento | 0 créditos. Registrar uma autorização posterior antes de qualquer operação paga. |
| Arquivos liberados para envio por este documento | Nenhum |
| Gerações do cassino nesta entrega | 0 |
| Estimativa e cobrança real | Registrar separadamente por operação. Se o serviço não fornecer preço, dizer que é desconhecido. |

Em caso de demora, consultar a tarefa existente antes de tentar outra. Guardar o identificador privado no histórico local da tarefa. No resumo de produção, registrar serviço, ativo, número de tentativas, gasto confirmado ou desconhecido, decisão e arquivo aproveitado. Não publicar dados privados da conta.

<a id="producao"></a>
## 9. Ordem de produção e critérios de passagem

Cada etapa termina com algo observável. Não é necessário esperar opinião para executar testes independentes. Quando uma escolha visual ainda estiver em discussão, evitar replicá-la em cinco salas antes de resolver o ponto.

| Ordem | Entrega | Prova para avançar |
|---:|---|---|
| 0 | Captura de referência da 01 atual e do Santuário, inventário de entradas e regressões | Registrar commit, resolução, rota e estado do save. Abrir a cena correta no PC. |
| 1 | Composição da fachada e recepção, até X 810 | Reconhecer cassino, rota e perigo sem texto explicativo. Comparar com a escala da arena. |
| 2 | Um garçom com bandeja funcional | Ver o objeto sair, retornar e ser recebido nos dois sentidos. Mostrar dano e esquiva sem dano. |
| 3 | Letreiro, Flor e travessia completa da 01 | Ida, queda evitada, erro recuperável, retorno e porta da 02 funcionando. |
| 4 | Jackpot isolado e Segurança | Forçar giro comum, quase 777 e 777. Vencer o Segurança com e sem explosão. |
| 5 | Mezaninos da 02 e Dado | Subida e descida completas na Forma Base, farol seguro, rolos fora da tela sem dano surpresa. |
| 6 | Crupiê, roleta e Drone na 03 | Distinguir altura das cartas, recuperar uma queda e cruzar em fases diferentes da roleta. |
| 7 | Rainha de Copas e invocações na 04 | Verificar o erro conhecido, vencer, reentrar, carregar o save e testar a saliência nas duas Formas. |
| 8 | Cofre e transição para o Santuário | Combate justo, farol antes do chefe, ida e retorno pela Torre depois da vitória. |
| 9 | Passagem completa e ajuste de dificuldade | Vídeo curto por encontro crítico, testes de regressão e revisão de Paulo. Só então avaliar a velocidade do Tigre como ajuste independente. |

**Primeira sessão recomendada** — Confirmar acesso local e obter as capturas do passo 0. Produzir o enquadramento do primeiro trecho. Provar o lançamento da bandeja, mesmo com um recurso de teste isolado. O objetivo é responder se o jogador entende a ida e a volta antes de investir em todos os movimentos.

<a id="qa"></a>
## 10. Validação e entrega

### Matriz mínima de jogo

| Caso | Ação | Resultado esperado |
|---|---|---|
| JR-01 | Entrar pela Cidade 06 e voltar pela porta | Posição correta, vida e Forma mantidas. Sem retorno automático nem dano na entrada. |
| JR-02 | Desviar na ida da bandeja e permanecer parado na volta | A bandeja ainda representa perigo. Repetir desviando nos dois trechos sem dano. |
| JR-03 | Derrotar o garçom com a bandeja no ar ou no quadro da captura | Sem projétil órfão, dano tardio, duplicação ou erro de referência. |
| JR-04 | Atravessar, recuar e passar pelo letreiro já caído | Não fechar a rota nem reativar dano sem novo aviso. |
| JR-05 | Forçar combinações comum, 77X e 777 | Só três setes disparam a contagem. Testar dentro, fora e atrás de obstáculo. |
| JR-06 | Armar dois gabinetes próximos de Miguel e do Segurança | Uma aplicação por vítima por explosão, segunda contagem completa, sem ciclo infinito. |
| JR-07 | Destruir o primeiro gabinete sem deixá-lo girar | Acessar o piso superior e vencer o encontro sem depender do resultado. |
| JR-08 | Morrer, pausar ou sair da sala durante uma contagem | Pausa congela o ataque. Retorno pelo farol não herda temporizador perigoso. |
| JR-09 | Saltar o leque e desviar da Dama de Copas | Observar três direções simultâneas, 16 trajetórias distintas em círculo e o retorno ao leque. Testar a inversão do ataque. |
| JR-10 | Errar um apoio da roleta e retornar pelo caminho inferior | Nenhum esmagamento involuntário, travamento ou queda obrigatória fora da câmera. |
| JR-11 | Interromper a visão do Drone e sair depois da mira fechada | A cobertura funciona. O tiro já confirmado mantém sua direção. |
| JR-12 | Atirar na Flor fechada, aberta e durante o fechamento | Escudo, faísca e dano combinam com a pose. Conferir a versão invocada. |
| JR-13 | Vencer a Rainha, sair e carregar o save | Sem raízes bloqueando, invocações antigas ou segunda recompensa. |
| JR-14 | Voltar à 04 antes e depois de conquistar a Forma Tigre | Saliência exclusiva preservada. Campanha principal possível na Base. |
| JR-15 | Entrar na arena, saltar nas duas direções, provocar investida à direita e vencer | Duas paredes visíveis, contato na parede, portas e recompensa corretos. |
| JR-16 | Repetir os encontros em 16∶9 e na simulação 4∶3, também sem áudio | HUD, botões, avisos e posições de pouso permanecem visíveis. Identificar a simulação como tal. |

### Como executar no Windows

Com o Godot 4.8 no PATH como `godot`, executar a partir da raiz. Se o executável tiver outro nome, usar o caminho do binário de console com o operador `&` do PowerShell.

```powershell
godot --version
godot --headless --path my-hero-son --import
godot --path my-hero-son res://levels/rooms/room_jungle_01.tscn
godot --path my-hero-son --windowed --resolution 1024x768 res://levels/rooms/room_jungle_01.tscn -- --ipad
```

Também é possível abrir a cena da sala no editor e pressionar **F6**. Para testes com morte, faróis e vitória, isolar o save de QA do progresso pessoal. Conferir a configuração antes de gravar.

**Testes que já existem na revisão inicial**

```powershell
$testes = @(
    'test_jungle_area', 'test_jungle_spitter', 'test_jungle_mother',
    'test_rooms', 'test_boss_tiger', 'test_tiger_hunt', 'test_tower_area'
)
foreach ($teste in $testes) {
    godot --headless --path my-hero-son "res://tests/$teste.tscn"
    if ($LASTEXITCODE -ne 0) { throw "Falha em $teste" }
}
```

Para a suíte completa, usar **Git Bash** na raiz com Godot 4.8 no PATH e executar `bash tools/run_tests.sh`. Se o comando `bash` do PowerShell chamar um WSL incompleto, abrir o Git Bash instalado com o Git para Windows. O teste sem janela cobre lógica. Conferir visualmente a cena renderizada antes de declarar aprovação gráfica.

**Testes a criar com as respectivas entregas** — Incluir cenas de teste para a bandeja, o ciclo do Jackpot, a explosão em cadeia, os padrões do Crupiê e a roleta. Seguir a convenção `tests/test_*.tscn` usada pela suíte. A tabela JR descreve casos planejados, não resultados já obtidos.

### Evidência útil para decidir

- Registrar versão, cena, resolução, Forma, entrada, sequência de comandos e semente quando aplicável. Comparar o mesmo enquadramento antes e depois.
- Gravar uma tentativa com erro e outra bem-sucedida. Para o garçom, incluir o voo inteiro, o retorno e o próximo comando de Miguel. Para o 777, manter a máquina, a vítima e a saída no mesmo quadro.
- Em teste técnico, repetir cada rota nos dois sentidos. Em teste com pessoas, anotar tentativas, mortes por ameaça, dano por trecho, tempo de travessia e qual aviso foi entendido sem ajuda. Relatar o tamanho da amostra. Evitar inferir diversão a partir de testes automáticos.
- Se o jogador só entender a volta da bandeja depois de receber dano, revisar a antecipação e o rastro antes de reduzir a dificuldade. Se todos ficarem em um ponto onde nenhum ataque chega, corrigir a geometria ou a sequência de ataques antes de elevar PV.
- Rotular **Teste N · em andamento**, **Prévia N · para avaliação** ou **Versão validada no Godot**. Entregar um link direto para o arquivo de prévia e uma imagem alternativa. Manter vídeos e capturas de revisão fora do Git.

### Publicação e recuperação

Trabalhar na `Dev` conforme a preferência de Paulo. Conferir `git status -sb`, `git diff --check` e os arquivos selecionados. Separar documentação, recursos e mudanças de combate em commits identificáveis. Conferir o hash remoto depois do envio. Preservar `main`, `backup/miguel-original` e `reference/hero/backups/miguel-original-2026-12-16/`.

Se uma entrega precisar ser desfeita, identificar o commit correto em `git log --oneline` e usar `git revert HASH_DO_COMMIT` na Dev limpa. Para várias mudanças dependentes, reverter da mais recente para a mais antiga. Reimportar, repetir os testes das portas e abrir as cenas afetadas antes de publicar a reversão. Não reescrever o histórico compartilhado.

<a id="continuidade"></a>
## 11. Registro de continuidade

**Onde paramos** — O Santuário está no Git com as plataformas mais altas e estreitas. A lateral escondida foi fechada. Miguel consegue usar parede e dash aéreo para mudar de nível. A velocidade do Tigre continua como na revisão de partida. O vídeo dessa validação ficou fora do Git. Para reproduzir a luta, abrir a arena com F6 e consultar o [roteiro Aurora](../my-hero-son/tests/aurora/README.md#chefe-tigre).

**Campanha na Dev** — As cinco salas estão jogáveis. O [roteiro Aurora](../my-hero-son/tests/aurora/jungle_royale.md) detalha o percurso e os testes. Próxima avaliação com Paulo, da entrada até o Santuário, para ajustar a dificuldade e o ritmo.

**27/12/2026 · Dev · d6b666f, 661f93a e 3d8d5e6** — O canhão aprovado entrou na Forma Base. O cassino recebeu os quatro sinais sonoros e a propagação do 777 agora respeita a câmera. A passagem contínua com inimigos e vida acumulada levou 195,3 s até a entrada da arena, com 10 PV. Repetição na simulação 4∶3 com o mesmo resultado. A morte durante a contagem e a volta ao Cofre pela Torre passaram em teste separado. Sem créditos externos. Preservar a velocidade do Tigre até Paulo jogar. O relato antigo sobre uma invocada isolada continua sem reprodução.

**24/12/2026 · Dev a partir de 599b798 · Contato** — Correndo e saltando apenas os obstáculos do cenário, Miguel atravessava o Salão com 3 PV e saía do Cofre com 16. Com contato, barreiras e curas opcionais, a mesma estratégia falhou no Salão e terminou o Cofre com 1 PV. Com tiro carregado e salto também sobre as barreiras, terminou com 8 e 14 PV, respectivamente. Cada teste começa na sala indicada com a Forma Base e 16 PV. Sem novas gerações. Confirmar a dificuldade da sequência completa com Paulo.

**24/12/2026 · Dev a partir de 9602406 · Passagem do Cofre** — O lago plano e as setas deram lugar à vista da arena, ao reflexo animado e à porta de latão que se abre por aproximação. A janela foi conferida em 1280 × 720 e 1024 × 768. A gravação de água veio do Sound, com edição local para repetição. Sem uso de Tripo ou Higgsfield. As travessias automáticas por sala com inimigos ativos confirmaram acesso ao Jardim e ao Tigre. Avaliar a dificuldade ao jogar a sequência completa antes de alterar a velocidade do chefe.

| Marco | Estado ao escrever o plano | Evidência ou próxima decisão |
|---|---|---|
| Arena de referência | Integrada | [`ecd22fc`](https://github.com/paulomiguelmg/MyHeroSon/commit/ecd22fca0d9f9a0b1c374f790c294308936a809d) e [`fde52ce`](https://github.com/paulomiguelmg/MyHeroSon/commit/fde52ce13248b6a804800ed8227ca22503e47961) |
| Conceito Jungle Royale | Escolhido | Produzir uma prévia da entrada antes de estender a arte às demais salas. |
| Tripo no PC | A verificar na conversa local | Disponibilidade, autenticação, preço, referência e autorização da amostra. |
| Salas 01–05 do cassino | Jogáveis | Os caminhos e identificadores da Selva foram mantidos para os saves. |
| Aceleração do chefe | Pendente e separada | Medir primeiro o desafio com a nova rota e o chefe atual. |

Ao encerrar cada sessão, acrescentar uma linha com data, revisão, sala, decisão, evidência observada, custo confirmado, pendência e próximo passo. Quem assumir a próxima sessão deve conseguir continuar lendo este arquivo e o histórico da Dev, mesmo sem acesso à conversa original.

- **24/12/2026 · Dev · 6634858 e 59306a3 · 03 Sala VIP** — Crupiê com leque triplo e Dama de Copas em 360°, roleta e Drone. Seis travessias com inimigos, ida e volta em três ângulos iniciais da roleta. As 49 cenas passaram no Godot 4.8 em execução acelerada. Reaproveitamento das malhas locais, zero crédito novo. Avaliar em jogo a frequência de uma Dama a cada três salvas e seguir para o Jardim Imperial.
- **24/12/2026 · Dev · aa35053 · 03 Sala VIP** — O segundo Crupiê abre com a Dama. A rajada atravessa apoios finos. A patrulha chegou às cinco salas.
- **24/12/2026 · Dev · 0388cdf e 0e210c6 · 04 Jardim Imperial** — Rainha de Copas, pétalas blindadas, cartas em arco, avisos naturais e fichas das invocadas. Preservados o farol e o segredo do Tigre. A derrota removia corretamente as fichas, mas consultava o dono ausente e emitia erro. O log ficou sem esse erro depois da correção. O relato de erro ao matar só uma invocada continua sem reprodução. Arte local, zero crédito novo.
- **24/12/2026 · Dev · ec3bd3a · 05 Cofre** — Duas patrulhas, dois pares de Segurança e Jackpot, atalho por cima do Subsolo e farol protegido. Travessias da Base com inimigos até a arena do Tigre e de volta ao Jardim. Enquadramento revisto em 1280 × 720 e 1024 × 768. Zero crédito novo. Avaliar a dificuldade e a ambientação sonora da chegada.
