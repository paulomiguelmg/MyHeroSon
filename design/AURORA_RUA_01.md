# Aurora · Plano de desafio da primeira rua

**Etapas 1 e 2 implementadas na campanha 2D.** A primeira rua ganhou três barricadas sólidas, apoios em alturas diferentes e uma rota pelas vigas. A Via Norte combina dash e salto na parede antes do farol. Veja os [percursos de teste](../my-hero-son/tests/aurora/README.md#rua-em-chamas). As etapas 3 a 7 continuam propostas. A primeira visita deve ser possível com Miguel na Forma Base. A meta é ensinar a escolher o momento de pular, usar o dash e subir pela parede antes de cobrar essas habilidades numa queda fatal.

## Etapa 2 revista · Via Norte

O obstáculo de `c66ca36` media 192 px e parecia um portão. O salto isolado era fácil de repetir. A referência de escala para a revisão foi o [Elevado Presidente João Goulart](https://pt.wikipedia.org/wiki/Elevado_Presidente_Jo%C3%A3o_Goulart), em São Paulo. A arte do jogo foi desenhada em GDScript, com defensas, luminárias duplas, placas, vigas e pilares em T. A rua permanece visível por baixo.

O percurso entre x 992 e 3344 mede 2.352 px. A rampa inicial sobe 160 px. Há 1.104 px entre a chegada ao alto e o início da descida, incluindo as duas rupturas. A primeira pede alcance, a segunda acrescenta um desnível de 96 px. O trecho intermediário de 272 px permite recuperar o dash e mirar o segundo salto. A descida deixa o jogador retomar o controle antes da barricada e da escolha de rota no farol.

No Godot 4.8 a 60 Hz, repetir os comandos antigos levou Miguel ao primeiro vão, onde sofreu dois contatos com fogo e ficou junto ao pilar direito. O percurso de referência agora atinge as duas rotas da Cidade 02 com 16 PV. Sem o primeiro dash, o teste de recuperação perde 1 PV e sai pelo pilar. Sem o segundo impulso na parede, Miguel cai na lateral seca. Há saída pelas quatro faces com a Forma Base. Os testes verificam a viabilidade. A dificuldade percebida ainda depende de quem joga.

A rua passou de 3.200 para 5.248 px. As posições depois do antigo obstáculo avançaram 2.048 px. O farol continua com a entrada `middle` e a porta conserva o destino. A próxima cratera continua prevista antes da rampa.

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
| 2. Via Norte | Subir pela rampa, cruzar uma ruptura com dash e combinar dash com salto na parede na segunda. | A Base sobe sem Tigre, recupera uma queda pelas passarelas e consegue voltar. |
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
| 960–1504 | Entrada pela rampa a partir de x 992. |
| 1504–2608 | Trecho aéreo. Vãos de 176 px entre 1760 e 1936 e de 144 px entre 2208 e 2352. Passarelas em y 304, com fogo no centro. |
| 2608–3488 | Descida até x 3344 e barricada em x 3440. |
| 3488–3648 | Farol em x 3536. Preservar a entrada `middle`. |
| 3648–4064 | Proposta de carro em movimento em pista isolada, com abrigo alto. |
| 4064–4400 | Proposta de drone sobre chão firme no lugar da torre de x 4256. |
| 4400–4576 | Prototipar farol de retorno em x 4416. |
| 4576–4928 | Proposta de vão fatal até x 4768, depois 160 px livres. |
| 4928–5248 | Entrada em x 5184 e porta para a Cidade 02 em x 5224. |

Se a pista ficar apertada, reduzir o encontro ou alongar o trecho antes de sacrificar o aviso, o pouso ou o retorno. A primeira entrega jogável deve conter somente a cratera recuperável, o viaduto e o farol atual. A queda fatal entra depois que a recuperação estiver comprovada.

## Dependências e validação

- Alterar juntos o chão de `room_city_01.tscn`, os apoios de `levels/aurora/rua.gd`, a máscara de reflexo em `asfalto.gdshader` e o limite vertical no tablet. Hoje o reflexo recorta só o vão original. Conferir se fogo e suportes continuam visíveis no fundo, inclusive no Xogot.
- Manter separadas a explosão decorativa e a zona de impacto do carro interativo. Usar os componentes de dano da campanha. Para a queda fatal, impedir dupla notificação de morte e reutilizar o retorno de `Room`. Verificar o último farol ativo ao voltar da Cidade 02.
- Preservar a escalada exclusiva do Tigre, o dash aéreo único da Base, controles, física e progresso salvo. Testar a recarga de dash ao tocar a parede e atalhos das Formas adquiridas depois.
- Registrar primeiro onde o percurso antigo falha. Depois atualizar `tests/test_aurora_fire.gd`, `tests/test_room_city.gd`, `tests/aurora/incendio.gd` e o roteiro Aurora com cenários positivos e negativos. O teste de sala exige hoje duas torres no mínimo. Se duas forem substituídas, verificar a composição e o posicionamento dos novos encontros em vez de apenas remover a asserção. Testar o drone, o carro e a queda isolados, contra a rota combinada e com retorno pelo outro lado. Rodar a suíte completa antes de integrar a nova sala.
- Na primeira sessão com jogadores, observar sem dar instruções. Anotar onde param, qual sinal entenderam, mortes por obstáculo, tempo até a nova tentativa e se usam uma solução diferente. Se repetirem a mesma morte sem entender a causa, rever primeiro o aviso e o enquadramento. Se passarem sem usar a habilidade, identificar o atalho antes de aumentar distâncias.
