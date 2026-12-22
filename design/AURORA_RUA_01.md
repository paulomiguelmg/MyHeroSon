# Aurora · Plano de desafio da primeira rua

**Campanha 2D · Rua 01.** A primeira visita é possível com a Forma Base. A Via Norte já inclui as patrulhas aéreas e as quedas fatais das etapas 4 e 5. A cratera da etapa 3 fica antes da rampa. A etapa 6 introduz o trânsito na subida do viaduto e traz duas travessias depois da última bateria. Veja os [percursos de teste](../my-hero-son/tests/aurora/README.md#rua-em-chamas).

## Etapa 7 · Ponte até a Cidade 02

Depois da descida, a Via Norte continua suspensa até a sala seguinte. A parede sobre a pista foi removida. Miguel pode cruzar a divisa no ar nos dois sentidos.

- O cupê da subida bate na barricada de concreto. Na reta final, o carro familiar e o furgão seguem após a esquiva e derrubam as lajes sob as rodas. Na volta, fique atento aos vãos de 128 px que os carros abriram.
- O último cupê derrapa, perde o apoio do eixo dianteiro, capota e explode. A carcaça em chamas continua perigosa. O contato tira 2 PV, sem repetir o dano enquanto Miguel permanece na mesma faixa.
- Salte e use o dash perto do alto do salto. Depois do pouso ainda há uma laje de 112 px que cede em 0,38 s. Salte outra vez antes da entrada da Cidade 02.

## Etapa 6 · Veículos civis na revisão anterior

As capturas e as medições desta seção registram a pista de `6fee5cb`, antes das quedas provocadas pelos veículos.

![Antes e depois com o mesmo enquadramento e os mesmos comandos](aurora-carros.jpg)

Na revisão `bd52a35`, a viatura e o furgão ocupavam 80 px cada, 12,5% da tela de 640 px. A viatura tinha 32 px de altura e suas rodas mediam cerca de 12 px. Com os desenhos civis, as rodas têm 24 px e o teto do carro familiar chega perto da altura de Miguel. O cupê mantém um perfil baixo. As rodas acompanham a distância percorrida e a colisão segue cada carroceria, com folga no capô e no teto.

![Godot 4.8 · cupê na subida, carro familiar e furgão na volta](aurora-transito.webp)

**Gravação sem som no Godot 4.8.** Na subida, salte sobre o cupê ou recue e espere a batida. Na saída, é possível também subir na passarela de 80 px. Cada veículo avisa por 1 s com buzina dupla, faróis e luzes na pista. Nos trechos planos, o painel indica o sentido. O contato durante o movimento tira 2 PV uma vez por veículo. Depois da batida, a pista fica livre até a próxima visita.

| Encontro | Tamanho na pista | Velocidade | Saltos sem dano na ida | Na volta |
| --- | ---: | ---: | ---: | ---: |
| Cupê na rampa | 154 × 50 px | 300 px/s | 68–96 px | 40–96 px |
| Carro familiar na saída | 150 × 58 px | 288 px/s | 52–88 px | 52–88 px |
| Furgão de entregas | 166 × 66 px | 360 px/s | 68–92 px | 68–92 px |

A sonda local variou o comando de salto cheio em passos de 4 px entre 36 e 128 px antes do centro de cada travessia, no eixo da pista. Foram 144 tentativas com a Forma Base a 60 Hz, correndo desde 260 px antes do centro. Os intervalos descrevem os pontos amostrados, sem estimar o desempenho de jogadores. O teste `test_transito.tscn` mantém um ponto de salto em comum e também testa colisão durante dash, corrida, espera, recuo, reentrada e os dois refúgios, nos dois sentidos.

O primeiro teste com os carros maiores mostrou que o cupê interrompia a medição do piso da rampa. O teste de piso agora isola o cupê. O teste de trânsito registra a velocidade antes do dano porque o impacto passou a acontecer mais longe do centro da carroceria. Os dois caminhos completos até a Cidade 02 e a volta passaram sem dano com os novos saltos.

## Defesa da Rua 01

![Encontros com o falcão e o vigia em câmera lenta](aurora-via-norte.webp)

[Comparar a patrulha anterior com os novos inimigos no Godot](aurora-via-norte.jpg)

[Comparar a entrada, as vigas e a saída com a revisão `e42653d`](aurora-rua-inimigos.jpg) · [Ver o soco na entrada e o salto sobre a rajada na saída em câmera lenta](aurora-rua-inimigos.webp)

Os 17 inimigos da Rua 01 usam as variantes de `entities/enemies/via_norte/`. A primeira rua apresenta um vigia antes da cratera. A ponte reúne quatro vigias, três baterias e três falcões. Após a descida, outros quatro vigias e duas baterias cobrem o asfalto e as vigas. Os três faróis e o retorno da Cidade 02 ficam fora dos setores de tiro. As outras salas conservam os inimigos de origem.

Nas vigas de 64 px o vigia firma os pés e golpeia sem avançar. Na de 80 px ele dá um passo de até 8 px. O teste de sala reserva espaço para a largura das botas, a inclinação e o avanço nos dois sentidos. Um vigia empurrado para a rua assume um posto no piso de baixo.

| Ameaça | Aviso | Resposta |
| --- | --- | --- |
| Bateria | Linha de mira fixa por 0,48 s. A primeira atira uma vez. As demais disparam duas vezes com intervalo de 0,17 s. | Saltar ou sair do setor. O segundo tiro segue a mesma linha. |
| Vigia | Vira, flexiona os joelhos e prepara o punho por 0,34 s quando Miguel pisa no trecho firme a até 86 px. | Interromper com um golpe que empurre, saltar ou atacar durante os 0,42 s de recuperação. |
| Falcão | O círculo indica onde ele espera interceptar Miguel. O mergulho começa após 0,45 s. | Frear, inverter a direção ou acelerar depois que a mira travar. |

Com os comandos de `0d1c73d`, a Forma Base chegou ao farol da rua com 6 de 16 PV. Com os saltos e dashes ajustados, os cinco percursos passaram sem dano. Isso mede a possibilidade de desviar. A dificuldade percebida ainda depende de jogar.

## Etapa 3 · Cratera na entrada

![Antes e depois da cratera no Godot 4.8](aurora-cratera.jpg)

Na revisão `56b591c`, um contêiner preenchia o buraco de 96 px. Agora a pista se rompe entre x 608 e 800. Um sedã inclinado e uma viatura capotada deixam dois apoios secos, 37 e 31 px abaixo da rua. No centro, o piso chega a 54 px de profundidade. O asfalto molhado termina nas bordas.

O percurso anterior caiu no fogo e perdeu 2 PV no primeiro impacto. A Forma Base passa com salto e dash aéreo ou pulando durante o dash no chão. Se cair, solte a direção e salte para a margem depois do recuo. A altura permite sair mesmo sem escalar. Os dois motores compartilham uma zona de dano. Ao sair e entrar de novo, Miguel pode sofrer um novo impacto após o período de invencibilidade. Com 2 PV, a queda provoca uma morte e retorno ao ponto de salvamento.

## Etapa 2 revista · Via Norte

Na revisão `b06d217`, a rua continuava visível sob o viaduto de 2.352 px e duas passarelas com fogo amparavam as quedas. O novo trecho vai de x 992 a 5392. São 4.400 px, quase sete larguras de câmera de 640 px, incluindo 3.152 px entre as rampas. A sala mede 7.296 px. Os pilares continuam abaixo da câmera. A névoa cobre a base do cenário distante. O asfalto, a colisão da rua e os reflexos terminam na entrada e voltam depois da saída.

O guarda-corpo, as juntas e as vigas continuam pelas 14 lajes. Fissuras finas sugerem desgaste. Ao pisar, a trinca se ramifica e solta detritos antes da queda. O guarda-corpo cai junto com o piso. As balizas e setas de salto permanecem apenas nos dois vãos abertos.

Na revisão `28352aa`, a Base passava apenas mantendo a direção nas seis tentativas, uma por grupo em cada sentido. As peças de 59–64 px duravam entre 33 e 44 quadros. A nova peça de 80 px exige cerca de 36 quadros para cruzar a 135 px/s. O apoio acaba antes disso. A tabela mostra o tempo desde o primeiro contato e o deslocamento teórico com velocidade constante, sem contar a largura do corpo.

| Lajes | Faixa em px | Aviso a 60 Hz | Avanço durante o aviso | Uma travessia testada na ida |
| --- | --- | --- | --- | --- |
| 3 | 1728–1968 | 24 quadros (0,40 s) | 54 px | Dois saltos normais |
| 5 | 2768–3168 | 21 quadros (0,35 s) | 47,25 px | Salto com dash aéreo e outro salto |
| 6 | 4000–4480 | 18 quadros (0,30 s) | 40,5 px | Dois saltos com dash aéreo e um pouso intermediário |

Nos seis testes de direção contínua, Miguel caiu. Com salto e dash, a Base atravessou nos dois sentidos sem dano. Cerca de 4,75 s após a quebra, a laje volta a sustentar o jogador se estiver desocupada. O contorno azul avisa da recomposição.

Entre as sequências há espaço para retomar o controle. A primeira fratura aberta exige superar um desnível de 96 px. A segunda tem as bordas na mesma altura. Abaixo de y 436, a queda aciona a derrota da campanha e o retorno ao último farol. O limite vale só na Via Norte. Os focos de fogo continuam no resto da rua.

## Resultado da etapa 1

A sequência de controles anterior parou no contêiner em x 1592 com 14 de 16 pontos de vida. Com os saltos ajustados, a Base completou a rota de baixo, a de cima e o retorno sem dano no Godot 4.8. O teste inclui uma falha proposital no fogo. Nessa etapa a cratera ainda tinha o apoio original e os carros eram cenográficos. A dificuldade percebida depende de uma sessão com jogadores.

## Diagnóstico da Dev em 47a4cf5

A rua tem 3.200 px, seis soldados, três torres, cinco focos de fogo e três carros. O percurso automático de `tests/aurora/incendio.gd -- --completa` chegou à Cidade 02 correndo, pulando e atirando. Nenhum comando de dash foi necessário. Os tambores causam 1 ponto de dano. Os três carros explodem por proximidade sem ferir o herói. Na cratera de x 672 a 768, o contêiner cobre toda a largura e Miguel pousa em y 382, apenas 30 px abaixo da rua.

O problema é a repetição da resposta. Aumentar a vida dos soldados ou adicionar mais fogo no mesmo plano manteria a mesma solução. A proposta troca parte dos encontros atuais por situações que pedem ações diferentes.

## Medidas antes da construção

Godot 4.8, 60 Hz, jogador real da campanha em dois blocos de teste. Cada técnica foi iniciada a 32, 16 e 12 px da borda. Os números são pousos nos três ensaios. O teste de movimento mediu 90 px de altura no pulo cheio e 147 px de deslocamento no dash terrestre.

| Obstáculo | Pulo | Pulo e dash aéreo | Dash seguido de pulo | Pulo na parede |
| --- | ---: | ---: | ---: | ---: |
| Vão de 160 px | 0/3 | 3/3 | 3/3 | — |
| Subida de 128 px | 0/3 | 0/3 | 0/3 | 3/3 |
| Vão de 192 px | 0/3 | 3/3 | 3/3 | — |

No salto com dash aéreo iniciado a 32 px da borda, Miguel pousou cerca de 64 px além do primeiro vão e 32 px além do segundo. A margem menor no fim dá progressão sem alterar a física. Reservar inicialmente pelo menos 144 px livres depois de cada vão e rever a área com comandos mais tardios. As medições não incluem inimigos, tetos nem a câmera da sala. Reproduzir com a [sonda da skill](../.agents/skills/myheroson-dev/references/playtest.md#medir-vãos-e-paredes), usando também os argumentos `192 0`.

## Ordem de execução, da menor à maior complexidade

| Etapa | Construir e testar | Critério para avançar |
| --- | --- | --- |
| 1. Leitura e espaço | Manter a entrada livre. Usar o primeiro tambor para ensinar o salto. Retirar ameaças dos pontos de pouso e distinguir sucata fria, motor prestes a explodir e queda sem fundo. | Com áudio desligado, cada ameaça aparece antes da decisão. O jogador vê o primeiro destino. |
| 2. Via Norte | Combinar saltos entre lajes, dash e salto na parede. | A Base atravessa nos dois sentidos, interrompe a corrida brevemente e consegue saltar a tempo. |
| 3. Cratera recuperável | 192 px de asfalto rompido, dois carros em chamas, dois apoios laterais e 2 PV de dano por entrada. | Testar os dois tipos de salto com dash nos dois sentidos, recuo, saída, reentrada, derrota e retorno. |
| 4. Inimigo voador | Três falcões antecipam a corrida sobre pista firme e marcam o mergulho por 0,45 s. | Miguel consegue atrair o mergulho e esquivar ou atacar. O drone não mira durante o renascimento nem cobre a borda fatal. |
| 5. Queda fatal | Duas rupturas de 176 e 192 px e três séries de lajes após pontos de retorno. Mostrar destroços caindo e profundidade sem apoio. Deixar a borda agarrável para a última chance. Abaixo do limite de resgate, disparar a morte normal uma vez. | A tentativa correta pousa sem dano nos dois sentidos. A queda confirmada mata mesmo com vida cheia, não prende a câmera nem deixa o herói caindo indefinidamente. Reiniciar em piso livre. |
| 6. Carro em movimento | Fazer um carro desgovernado atravessar uma pista curta e parar contra uma barricada. Faróis no asfalto, buzina e detritos anunciam a trajetória. Começar com 1 s de aviso visível antes do impacto possível. Oferecer pulo por cima ou refúgio em uma plataforma. | Testar aproximação correndo e com dash, espera, recuo, reentrada e retorno. Colisão única por passagem, sem empurrar para um abismo. Conferir colisão em alta velocidade. |
| 7. Percurso completo | Reunir os trechos. Reposicionar os soldados existentes e testar com câmera, chuva, som e controles de toque. Só finalizar arte e som após o protótipo funcionar. | A rota antiga deixa de resolver tudo. Demonstrar ida e volta, travessia limpa e recuperação. Só combinar carro e drone se houver uma resposta segura e visível. |

## Ordem na rua

| Faixa horizontal em px | Experiência do jogador |
| --- | --- |
| 0–992 | Entrada em x 72, tambor em chamas, vigia em x 532 e cratera com carros em chamas. |
| 992–1504 | Rampa de acesso, com subida de 160 px. |
| 1504–2192 | Farol `north_1` em x 1600, três lajes, um falcão e uma bateria de tiro único. |
| 2192–2768 | Vão de 176 px, dash e impulso na parede para chegar aos dois vigias e à bateria dupla. |
| 2768–3544 | Cinco lajes, farol `north_2` em x 3220 e uma dupla de falcão e bateria. |
| 3544–4000 | Segundo vão de 192 px e dois vigias. |
| 4000–4656 | Seis lajes seguidas e falcão na saída. |
| 4656–5392 | Rampa de descida. |
| 5392–7296 | Barricada de x 5488, farol `middle` em x 5584, rua ou vigas. Baterias em x 6304 e 6976. Entrada em x 7232 e porta da Cidade 02 em x 7272. |

## Dependências e validação

- Alterar juntos o chão de `room_city_01.tscn`, os apoios de `levels/aurora/rua.gd`, a máscara de reflexo em `asfalto.gdshader` e o limite vertical no tablet. Verificar a cratera e a ausência de rua sob a Via Norte, inclusive no Xogot.
- Manter separadas a explosão decorativa e a zona de impacto do carro interativo. Usar os componentes de dano da campanha. Para a queda fatal, impedir dupla notificação de morte e reutilizar o retorno de `Room`. Verificar o último farol ativo ao voltar da Cidade 02.
- Preservar a escalada exclusiva do Tigre, o dash aéreo único da Base, controles, física e progresso salvo. Testar a recarga de dash ao tocar a parede e atalhos das Formas adquiridas depois.
- Registrar primeiro onde o percurso antigo falha. Depois atualizar `tests/test_aurora_fire.gd`, `tests/test_room_city.gd`, `tests/aurora/incendio.gd` e o roteiro Aurora com cenários positivos e negativos. O teste de sala exige hoje duas torres no mínimo. Se duas forem substituídas, verificar a composição e o posicionamento dos novos encontros em vez de apenas remover a asserção. Testar o drone, o carro e a queda isolados, contra a rota combinada e com retorno pelo outro lado. Rodar a suíte completa antes de integrar a nova sala.
- Na primeira sessão com jogadores, observar sem dar instruções. Anotar onde param, qual sinal entenderam, mortes por obstáculo, tempo até a nova tentativa e se usam uma solução diferente. Se repetirem a mesma morte sem entender a causa, rever primeiro o aviso e o enquadramento. Se passarem sem usar a habilidade, identificar o atalho antes de aumentar distâncias.
