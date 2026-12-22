# Aurora · Plano de desafio da primeira rua

**Etapas 1 e 2 implementadas na campanha 2D.** A primeira rua ganhou três barricadas sólidas, apoios em alturas diferentes e uma rota pelas vigas. O viaduto ensina o salto na parede antes do farol. Veja os [percursos de teste](../my-hero-son/tests/aurora/README.md#rua-em-chamas). As etapas 3 a 7 continuam propostas. A primeira visita deve ser possível com Miguel na Forma Base. A meta é ensinar a escolher o momento de pular, usar o dash e subir pela parede antes de cobrar essas habilidades numa queda fatal.

## Resultado da etapa 2

Entre x 1120 e 1312, o viaduto interrompe o asfalto. A Base precisa ganhar 128 px de altura para chegar ao topo em y 224. As setas nas duas faces indicam o salto e o filete azul marca a chegada. Saíram a caixa, o degrau e a viga que serviriam de atalho, além da torre, do soldado e da explosão cenográfica nesse trecho. O poste passou para o tabuleiro. O asfalto, o reflexo, a cratera e o farol `middle` permanecem na mesma altura.

No Godot 4.8 a 60 Hz, os comandos de `8dc5e62` pararam em x 1112 na ida e 1320 na volta com a vida cheia. O teste da sala confirma que o dash aéreo gasta a carga, a parede a repõe e a queda permite repetir de ambos os lados. No percurso com inimigos, o impulso após seis quadros de contato alcançou o topo. O teste `--repetir` deixa Miguel escorregar até o asfalto antes de tentar de novo. As duas rotas continuam até a Cidade 02. No retorno, há espaço para o recuo do salto entre o viaduto e a barricada. A leitura das setas por quem joga pela primeira vez ainda precisa de avaliação.

A sonda na sala real variou o segundo comando do 1º ao 24º quadro de deslizamento, saindo a 12, 32 e 46 px das duas faces. Em 144 tentativas com pulo cheio e direção mantida contra a parede, Miguel pousou no topo nos quadros 1 a 22 e precisou de outra tentativa nos dois últimos. A janela medida é específica desses comandos. A simulação de tablet a 960 × 720 mostrou as setas e o piso acima dos controles.

## Resultado da etapa 1

A sequência de controles anterior parou no contêiner em x 1592 com 14 de 16 pontos de vida. Com os saltos ajustados, a Base completou a rota de baixo, a de cima e o retorno sem dano no Godot 4.8. O teste inclui uma falha proposital no fogo. A cratera mantém a saída original. Os carros ainda não causam dano. A dificuldade percebida depende de uma sessão com jogadores.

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
| 2. Parede | Interromper a pista com um trecho de viaduto 128 px mais alto. Dar espaço para o recuo do salto na parede, marcar a face aderente e liberar o topo. | A Base sobe sem habilidade do Tigre. Errar permite repetir no chão. Conferir se prédios, caixas e vigas permitem ignorar involuntariamente a parede. |
| 3. Cratera recuperável | Abrir 160 px. Colocar um carro inclinado no fundo com fogo, faíscas e uma faixa seca na lateral. Ao cair no motor, disparar uma explosão e testar 2 pontos de dano. Afastar Miguel para a faixa segura e permitir que saia pela parede. | Dash aéreo e salto durante o dash funcionam. Cair com vida suficiente custa um único impacto. Com pouca vida, testar derrota e retorno. Reativar o motor só após sair da zona e repetir o aviso. |
| 4. Inimigo voador | Trocar uma torre pelo drone de patrulha da base aérea. Testar em piso inteiro. Ele fixa a posição, acende o olho por 0,45 s e mergulha. | Miguel consegue atrair o mergulho e esquivar ou atacar. O drone não mira durante o renascimento nem cobre a borda fatal. |
| 5. Queda fatal | Abrir um segundo vão de 192 px após um ponto de retorno. Mostrar asfalto rompido, destroços caindo e profundidade sem apoio. Deixar a borda agarrável para a última chance. Abaixo do limite de resgate, disparar a morte normal uma vez. | A tentativa correta pousa sem dano nos dois sentidos. A queda confirmada mata mesmo com vida cheia, não prende a câmera nem deixa o herói caindo indefinidamente. Reiniciar em piso livre. |
| 6. Carro em movimento | Fazer um carro desgovernado atravessar uma pista curta e parar contra uma barricada. Faróis no asfalto, buzina e detritos anunciam a trajetória. Começar com 1 s de aviso visível antes do impacto possível. Oferecer pulo por cima ou refúgio em uma plataforma. | Testar aproximação correndo e com dash, espera, recuo, reentrada e retorno. Colisão única por passagem, sem empurrar para um abismo. Conferir colisão em alta velocidade. |
| 7. Percurso completo | Reunir os trechos. Reposicionar os soldados existentes e testar com câmera, chuva, som e controles de toque. Só finalizar arte e som após o protótipo funcionar. | A rota antiga deixa de resolver tudo. Demonstrar ida e volta, travessia limpa e recuperação. Só combinar carro e drone se houver uma resposta segura e visível. |

## Ordem na rua

Coordenadas propostas para o primeiro protótipo, em pixels. Reservar espaço para a habilidade antes de adicionar inimigos.

| Faixa horizontal | Experiência do jogador |
| --- | --- |
| 0–480 | Entrada em x 72, corrida e primeiro pulo sobre o fogo. |
| 480–960 | Primeira cratera entre 640 e 800. Um carro em chamas no fundo. O dash evita o dano. Uma lateral permite voltar a subir. |
| 960–1440 | Viaduto rompido. Subir pela parede perto de x 1120, cruzar o topo e descer antes do farol. A torre foi retirada da área de ensino. |
| 1440–1600 | Farol existente em x 1488. Preservar o identificador `middle` e afastar fogo e patrulhas. |
| 1600–2016 | Carro em movimento em pista isolada. Trocar os obstáculos que invadirem a pista por um abrigo alto. |
| 2016–2352 | Drone sobre chão firme no lugar da torre de x 2208. Limitar patrulha e alcance para proteger o próximo farol. |
| 2352–2528 | Prototipar farol de retorno em x 2368, com identificador próprio e espaço de impulso. |
| 2528–2880 | Vão fatal entre 2528 e 2720, depois 160 px livres. Remover caixa, soldado, sucata, fogo e viga que anularem o salto. |
| 2880–3200 | Saída e retorno seguros. Recuar a torre e o soldado se alcançarem o pouso ou a entrada de volta em x 3136. Manter a porta em x 3176 para a Cidade 02. |

Se a pista ficar apertada, reduzir o encontro ou alongar o trecho antes de sacrificar o aviso, o pouso ou o retorno. A primeira entrega jogável deve conter somente a cratera recuperável, o viaduto e o farol atual. A queda fatal entra depois que a recuperação estiver comprovada.

## Dependências e validação

- Alterar juntos o chão de `room_city_01.tscn`, os apoios de `levels/aurora/rua.gd`, a máscara de reflexo em `asfalto.gdshader` e o limite vertical no tablet. Hoje o reflexo recorta só o vão original. Conferir se fogo e suportes continuam visíveis no fundo, inclusive no Xogot.
- Manter separadas a explosão decorativa e a zona de impacto do carro interativo. Usar os componentes de dano da campanha. Para a queda fatal, impedir dupla notificação de morte e reutilizar o retorno de `Room`. Verificar o último farol ativo ao voltar da Cidade 02.
- Preservar a escalada exclusiva do Tigre, o dash aéreo único da Base, controles, física e progresso salvo. Testar a recarga de dash ao tocar a parede e atalhos das Formas adquiridas depois.
- Registrar primeiro onde o percurso antigo falha. Depois atualizar `tests/test_aurora_fire.gd`, `tests/test_room_city.gd`, `tests/aurora/incendio.gd` e o roteiro Aurora com cenários positivos e negativos. O teste de sala exige hoje duas torres no mínimo. Se duas forem substituídas, verificar a composição e o posicionamento dos novos encontros em vez de apenas remover a asserção. Testar o drone, o carro e a queda isolados, contra a rota combinada e com retorno pelo outro lado. Rodar a suíte completa antes de integrar a nova sala.
- Na primeira sessão com jogadores, observar sem dar instruções. Anotar onde param, qual sinal entenderam, mortes por obstáculo, tempo até a nova tentativa e se usam uma solução diferente. Se repetirem a mesma morte sem entender a causa, rever primeiro o aviso e o enquadramento. Se passarem sem usar a habilidade, identificar o atalho antes de aumentar distâncias.
