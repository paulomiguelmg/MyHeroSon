# Pilotos de jogabilidade

A pergunta desta rodada é se vale a pena observar o inimigo, escolher um caminho e usar a Forma certa. Uma vitória automática revela uma estratégia fácil de repetir. Uma derrota automática, sozinha, não prova que a luta ficou divertida.

## Ordem da revisão

Paulo definiu a revisão por região. A prioridade é a [Central da Polícia](#central-da-polícia). Para cada sala, combinar desafio, arte, animação dos inimigos, som e continuidade antes de repetir a direção nas demais. Uma mudança de alavanca ou um teste automático isolado não encerra a revisão da sala.

As oito frentes do plano 02 continuam valendo. Em cada região, revisar os duelos, a travessia, o uso das Formas, as recompensas de retorno, a dificuldade entre faróis, a direção de arte e animação, as respostas do QG e a integração de áudio, controles e salvamento. O encerramento da campanha continua fora desta rodada.

## Central da Polícia

| Ordem | Objetivo de jogo e direção visual | Estado |
| --- | --- | --- |
| 01 · Fachada | Passar pela viatura e pelos três guardas e libertar o primeiro policial sob os arremessos do sabotador. | Viatura ampliada. Conferir a escala em jogo. |
| 02 · Recepção | Distinguir a rota pública do arquivo elevado. Conferir o balcão de triagem, a divisória e o encontro dos dois sabotadores. | Interior e patrulha integrados. Conferir o ritmo. |
| 03 · Carceragem | Integrar o mecanismo A/B à arquitetura das celas. Validar o risco da passarela com os novos inimigos e a volta pelo farol. | Arte, resgate e patrulha integrados. Avaliar a leitura dos postos. |
| 04 · Arquivo | Distinguir o cofre opcional da rota da Forma Base. Testar a descoberta e a quebra do bloqueio pelo Rinoceronte. | Integrado. Avaliar a descoberta sem instrução. |
| 05 · Garagem | Trabalhar veículos, iluminação de emergência, último farol e preparação para o pátio. | Integrada. Conferir o intervalo entre a emboscada e o farol. |
| Pátio e QG | Animar a dupla, testar as janelas entre ataques, conferir apoio com 0, 1 e 5 resgates e definir o prêmio com Paulo. | Combate e retomada testados. Faltam partida humana e decisão sobre prêmios. |

### Fachada · registro da primeira revisão

Em [room_police_01.tscn](../my-hero-son/levels/rooms/room_police_01.tscn), a direção parte da cidade tecnológica vista da avenida. A sede tem pórtico de aço claro, brasão de estrela, vidro azul e uma linha de luz fria no piso. Âmbar identifica obstáculos. As lentes vermelhas distinguem os invasores do uniforme do refém. A referência de acabamento é a Recepção do Jungle Royale. O mobiliário, o brasão e o cenário são próprios da Central.

As quatro imagens originais em [central](../my-hero-son/assets/sprites/central/) foram geradas por descrição com ImageGen. Sem envio de arquivos privados. O Tripo foi consultado para modelos e movimentos. O Higgsfield cotou 0,5 crédito para uma imagem 2K em qualidade baixa. Nenhuma tarefa paga foi enviada a esses serviços.

| Recurso | Integração e critério de revisão |
| --- | --- |
| `skyline.png` | Panorâmica acompanhando a câmera. A soleira fica alinhada ao patamar, inclusive em uma janela alta. |
| `street.png` | Atlas de viatura, barreiras, poste, cela, viga e piso. A quina iluminada identifica o apoio físico. |
| `squad.png` | Guardas com pivô nas botas e sabotador com pivô na mão. Conferir marcha, preparação, ataque, abertura, queda e fuga. A porca usa o mesmo atlas e gira em voo. |
| `officer.png` | Policiais adultos em pé devem medir 20% a mais que Miguel adolescente. Usar 76,8 px da sola ao quepe para os 64 px visuais do Aurora. Manter a escala na corrida e conferir a altura livre da cela. |

Os [scripts da Central](../my-hero-son/levels/props/central/) usam filtro linear e os recortes dos atlas. O [gerador](../tools/build_police_rooms.py) mantém o chão de colisão e ajusta a largura da primeira barricada e da viatura. As Formas, os arquivos de Miguel e os identificadores de progresso permanecem iguais.

**Teste no PC** — abra a Fachada com F6. Passe pelo primeiro guarda por cima, observe o macaco na viga e tente libertar o policial durante a patrulha. Depois volte da Recepção. Confira se a arte mostra onde pisar, quando o escudo abre e de onde parte a porca. A primeira trajetória atingia a quina da viga. Com o arco corrigido, passou pela quina em direção à viatura. Na travessia automatizada com a Forma Base, Miguel chegou ao pórtico com um resgate e 15 dos 16 PV, tanto na janela padrão quanto na simulação alta. Falta a avaliação humana da leitura e do ritmo.

### Viatura e Recepção · segunda revisão

A viatura de 112 × 35 px repetia o defeito de escala corrigido na [Rua 01](AURORA_RUA_01.md). A carroceria alongada agora mede 192 × 64 px. O [teste da Central](../my-hero-son/tests/test_police_area.gd) compara a escala mínima com o carro familiar de 150 × 58 px e verifica os pés de Miguel no teto e no capô. Em novos cenários, comparar a altura do teto com Miguel antes de definir a colisão.

Na [Recepção](../my-hero-son/levels/rooms/room_police_02.tscn), a janela chuvosa, as telas da central de operações e o brasão atrás do balcão ligam o interior à avenida. O fundo `dispatch.png` e os móveis de `fixtures.png` são originais gerados por descrição com ImageGen. Os personagens vêm da Fachada. Três guardas por sala patrulham trechos separados para preservar as entradas e a visão das celas.

**Teste no PC** — use F6 em cada sala. Na Recepção, observe se o primeiro salto sobre o balcão permite ler a guarda e a porca. Liberte o policial ao lado das telas. Cruze por baixo do arquivo com a Base e volte com a Forma Tigre para subir pelas paredes lisas e resgatar o segundo policial. Confira se ainda é possível retomar o controle ao voltar da Carceragem.

### Carceragem · revisão da sala 03

Em [room_police_03.tscn](../my-hero-son/levels/rooms/room_police_03.tscn), dois pisos de celas enquadram a guarita. A passarela atravessa a grade A. Há um guarda em cada extremo da sala e outro sob a passarela. O sabotador vigia o segundo posto. O policial mede 76,8 px em pé e foge para a esquerda, pelo trecho que já está aberto quando a tranca quebra.

| Recurso | Integração |
| --- | --- |
| [cellblock.png](../my-hero-son/assets/sprites/central/cellblock.png) | Pintura de fundo de 780 × 224 px no trecho central, com recortes laterais. Os apoios continuam no mapa de colisão. |
| [mechanisms.png](../my-hero-son/assets/sprites/central/mechanisms.png) | Peças recortadas com filtro linear. Engrenagens giram pelo centro. Cada módulo de grade desce até 56 px. O batente, a colisão e as miniaturas usam o mesmo deslocamento. |

As duas imagens são originais do ImageGen, geradas por descrição. Reaproveitamos o elenco, os materiais e o farol. Nenhuma arte privada enviada ao Tripo ou ao Higgsfield e nenhum crédito desses serviços consumido.

Repetimos os comandos da rodada 4 no Godot 4.8 com a Forma Base, a 60 passos por segundo, desde a entrada da Recepção até passar pelo farol `cells`. Uma execução por rota e versão, com a mesma semente. A comparação mede o custo dessas duas travessias específicas.

| Rota | Antes | Agora | Resgates |
| --- | --- | --- | --- |
| Duas alavancas pelo corredor | 7,80 s · 15/16 PV | 8,00 s · 14/16 PV | 0 |
| Tiros na tranca pela passarela | 8,45 s · 15/16 PV | 9,22 s · 13/16 PV | 1 |

**Teste no PC** — abra a sala com F6. Na primeira tentativa, use para baixo em cada posto e confira a posição de B antes de saltar a divisória. Reinicie a sala com o progresso da tentativa limpo. Na segunda, suba na passarela depois de abrir A e atire na tranca. Confira a abertura das duas grades, a corrida do policial e o retorno ao farol. Falta avaliar com Paulo a clareza dos painéis e o risco do resgate.

### Arquivo · revisão da sala 04

O [Arquivo](../my-hero-son/levels/rooms/room_police_04.tscn) guarda caixas de evidências entre o braço de triagem e o painel de perícia. Três guardas patrulham os intervalos entre armários e um sabotador cobre a primeira passagem. A porta da Garagem continua acessível pela laje. O vão de 48 px leva ao duto onde o conduíte termina sob uma estante móvel.

| Recurso | Integração |
| --- | --- |
| [records.png](../my-hero-son/assets/sprites/central/records.png) | Pintura de fundo com 792 × 224 px no trecho inicial. O recorte de arquivos à direita sobe nos trilhos ao entrar no duto. |
| [vault.png](../my-hero-son/assets/sprites/central/vault.png) | Disco de 122 × 124 px com pivô no centro e chapa de 48 × 96 px alinhada ao bloco físico. A chapa se fragmenta e a porta sobe 109 px. |

Ambas são artes originais geradas por descrição com ImageGen e usam filtro linear. Reutilizamos os personagens, as luminárias e as engrenagens da Central. Sem envio de arquivos privados ou uso de créditos do Tripo ou Higgsfield.

A altura livre da câmara passou de 64 para 96 px. O policial mede 76,8 px e escapa para a esquerda. A broca e a investida rompem o bloqueio. A abertura (`police_vault`) e o resgate (`hostage_vault`) continuam independentes. O [teste da área](../my-hero-son/tests/test_police_area.gd) cobre o sigilo na rota superior, os ataques contra a tranca protegida, a fuga e o retorno antes e depois de salvar o policial.

Com os mesmos comandos e a mesma semente na Forma Base, a travessia automática até a transição para a Garagem passou de 539 para 563 passos de física e de 15 para 13 PV restantes. Na rota opcional, a investida rompeu o bloqueio no passo 620 e o resgate ocorreu no 753. O ensaio equipou o Rinoceronte diretamente no duto. Essas medições descrevem uma execução por caminho.

**Avaliação no PC** — abrir a sala com F6 e observar se o jogador investiga o vão espontaneamente. Com o Rinoceronte disponível, verificar se reconhece a pista, abre a câmara e entende que ainda precisa libertar o policial.

### Garagem · revisão da sala 05

A [oficina](../my-hero-son/levels/rooms/room_police_05.tscn) fecha o percurso com uma janela para a cidade, pontes rolantes e giroflex alternado. A viatura mede 192 × 64 px, igual à da Fachada. O furgão tem 208 px de largura e o teto útil fica 96 px acima do chão. Os veículos anteriores ocupavam 80 px de largura cada. Capô, teto e caixa de ferramentas são apoios físicos. As entradas ficam fora dos limites das três patrulhas. O sabotador alcança a passagem entre os veículos.

Em [test_police_area](../my-hero-son/tests/test_police_area.gd), a Base e o Rinoceronte alcançam os dois tetos e voltam pela caixa sem usar outra Forma. Com inimigos ativos, a Base chegou perto da porta do Pátio em 9 s com 13 de 16 PV em uma execução dirigida. A sala é uma preparação curta. Se a travessia ficar automática depois da primeira visita, o primeiro ajuste a experimentar é mudar o momento da emboscada.

### Pátio · a dupla da Central

**Direção.** O jogador escolhe entre subir para atacar o Ninja, ficar embaixo para punir a aterrissagem e cruzar o Samurai enquanto ele prepara o corte. A câmera mantém a sala completa de 960 × 540. A vitória dos dois abre a porta à esquerda. Os arquivos da Forma Base e as regras de desbloqueio ficaram intactos.

**Integração da sala de comando.** A revisão remota `69b1ff5` trouxe cinco guinchos, passarelas em duas alturas, as duas barras horizontais e 32 PV para cada chefe. O Macaco atira dois leques com uma troca de lado entre eles. A voadora trava o alvo antes da queda. Nas vigas altas (segunda e quarta), o disparo durante um salto a partir do chão passa por baixo. Usar o degrau lateral ou atacar quando ele aterrissa. O Samurai mantém o combo de três golpes, o tornado, o arremesso com retorno, o mergulho com ondas e o iai.

**Dificuldade a conferir.** As quatro estratégias automáticas de `dupla.gd` perderam as 39 tentativas na sala maior, inclusive com os cinco resgates. A estratégia de subida agora segue os novos guinchos. O resultado indica que vale observar pessoas jogando. Medir se elas conseguem aproveitar a aterrissagem e pegar as maletas antes de mexer em dano ou vida.

#### Histórico do pátio de 640 × 360

A tabela e os números a seguir descrevem a versão `147f0c9`, antes da ampliação da sala e do fogo cruzado.

| O que observar | Decisão | Resposta possível |
| --- | --- | --- |
| O Ninja recebia rajadas destinadas ao Samurai enquanto esperava | Os guinchos das pontas ficam 60 px acima do central. Depois do leque ele troca de posição. O corpo acompanha a mão durante a travessia. | No centro, atacar do degrau ou no pulo. Nas laterais, saltar do degrau ou esperar pela voadora. |
| Voadora lançada de muito longe | O diretor calcula o alcance horizontal usando altura, gravidade e velocidade máxima. Se faltar alcance, o Ninja usa três kunais e muda de suporte. | Deslocar-se quando ele solta a mão. A aterrissagem abre 1,2 s para o contra-ataque. Com a katana, esperar passar o primeiro corte de 0,15 s. |
| Ritmo de dois inimigos alternando no vazio | Pausa nominal de 0,90 para 0,56 s. A troca após o leque reserva o tempo do balanço. O Samurai escolhe pelo alcance e altura e evita repetir a mesma escolha consecutiva. | Aproveitar a guarda aberta, cruzar para as costas ou saltar a investida. A dupla continua com 32 + 20 PV. |
| Ataque em dupla | Após quatro ataques, as facas surgem sobre os degraus enquanto o Samurai busca espaço para arrancar. A preparação de 0,5 s usa as lâminas no teto. Após a soltura há 0,6 s antes da preparação do corte. | Sair do degrau e voltar para cima depois de as facas fincarem. Ver se o jogador percebe a sequência sem instrução. |
| Resgate e risco | Kit lançado 84 px à frente, invertendo nos cantos. Um policial entrega a cada 9 s, três a cada 3 s e cinco a cada 1,8 s. Máximo de duas maletas. A partir de três, o disparo de apoio abre a guarda por 1,5 s a cada 7 s enquanto houver guarda. | Buscar a maleta ou atacar durante a abertura. O teste do QG verifica o retorno ao farol e os resgates persistentes. |

**Resultados reproduzíveis.** Godot 4.8, 60 passos por segundo, Forma Base, sem invencibilidade ou dano artificial. Cada tentativa acaba na vitória exibida, na morte ou aos 45 s. O robô que pula e atira não aperta as setas. O recuo de um golpe pode deslocá-lo.

| Comandos | Sem resgates | 1 salvo | 3 salvos | 5 salvos |
| --- | --- | --- | --- | --- |
| Pulo e tiro no mesmo lugar | 0/3 | 0/3 | 0/3 | 0/3 |
| Tiro, pulo, corrida e dash | 0/3 | 0/3 | 2/3 | 2/3 |
| Mesmo avanço, buscando o degrau sob o Ninja alto | 1/3 | 2/3 | 3/3 | 3/3 |

As sementes foram 3519, 176 e 823. Nas duas tentativas móveis com reforços na semente 176, a vida da dupla chegou a zero no limite, mas a vitória não apareceu a tempo. No percurso com degraus, a única vitória sem resgates terminou com 6 PV. Com três salvos, uma vitória terminou com apenas 1 PV. O apoio dá margem para errar. O tamanho da amostra impede estimar a dificuldade para pessoas.

**Por que ampliar o ensaio.** No ponto inicial da Dev, pular e atirar sem ajuda venceu 1/3. A primeira revisão venceu 0/3 nessas três combinações, mas deixou passar 20 de 39 ritmos quando as três vigas ainda estavam niveladas. Levantar as laterais reduziu o resultado para 3/39. Ainda vencem os pares de intervalos tiro/pulo 10/46, 10/51 e 12/49, com 2, 3 e 2 PV respectivamente. Essa comparação isola a altura na versão revisada. Os 39 ritmos foram testados com a semente 3519, sem resgates.

#### Conferência na Dev atual

**No PC.** Abrir a [Garagem](../my-hero-son/levels/rooms/room_police_05.tscn) ou o [Pátio](../my-hero-son/levels/rooms/room_boss_police.tscn) com F6. Observar uma primeira tentativa sem explicar as plataformas. Registrar se o jogador viu o Ninja largar o suporte, se entendeu quando voltar ao degrau e quanto dano sofreu para pegar uma cura. A dupla pode ser o primeiro chefe. Caso a rota sem resgates fique punitiva demais, testar primeiro uma recuperação maior depois da voadora. A recompensa de vitória e o prêmio dos cinco resgates aguardam a direção de Paulo.

As artes da oficina, frota, pátio, Ninja e equipe foram criadas por descrição com ImageGen. O suporte foi gerado por texto no Tripo e renderizado no Blender como [sprite](../my-hero-son/assets/sprites/central/winch.png). O Ninja usa seis poses, pivôs da mão e dos pés, balanço e física de queda. Conferir a transição entre o mergulho e a aterrissagem em câmera lenta se o corte parecer abrupto.

**Porco Samurai.** Os três atlas originais de [elmo e torso](../my-hero-son/assets/sprites/central/kabuto.png), [placas e articulações](../my-hero-son/assets/sprites/central/lamellar.png) e [katanas](../my-hero-son/assets/sprites/central/daisho.png) foram criados por descrição com ImageGen. O [desenho em camadas](../my-hero-son/entities/bosses/police_duo/samurai_armor.gd) acompanha os 18 clipes do SpriteFrames preservado. Ajustar os [movimentos](../my-hero-son/entities/bosses/police_duo/samurai_motion.gd) pelo instante de contato. Os estados do chefe continuam determinando o dano, a velocidade e as janelas de defesa.

Na revisão visual, conferir as solas durante a guarda e o recuo, a mão livre enquanto a segunda katana voa e a passagem do terceiro corte para o tornado no duelo. A troca de arte foi medida em separado em cada arena. Na sala de 640 × 360, a versão da Garagem (`147f0c9`) e a arte nova tiveram 13 vitórias em 39 tentativas cada. Na sala de 960 × 540, repetindo o controle com a armadura desativada, ambas tiveram zero. Em cada par, os passos e a vida de ambos os lados coincidiram nas 39 combinações de semente, resgates e estratégia de `dupla.gd`. Este ensaio é diferente da variação de 39 ritmos de pulo e tiro.

Para medir a versão atual a partir da raiz, com perfil de teste, usar os dois ensaios abaixo. O primeiro imprime os resultados das quatro estratégias. O segundo varia os intervalos entre saltos e tiros.

```powershell
godot --headless --fixed-fps 60 --path my-hero-son --script ../tools/pilotos/dupla.gd
godot --headless --fixed-fps 60 --path my-hero-son --script ../tools/pilotos/pressao.gd -- police --saltos
```

## Histórico e próximas regiões

| Frente | Situação e próxima decisão |
| --- | --- |
| A · Santuário | Paulo aprovou a prévia do Tigre da rodada 3. Observar a reação ao rugido em partidas humanas. |
| B · Carceragem | Painéis e comandos revisados na rodada 4. Avaliar a leitura dos dois postos sem dar a solução. |
| C · Torre Vértice | Comparar tempo e dano na saída curta e na alta do Poço. Repetir com apenas o Tigre, todas as Formas e um save antigo. Revisar as mensagens de recompensa. |
| Outros duelos | Investigar o Rinoceronte primeiro. Das nove tentativas sem direção, sete venceram. Separar o dano na preparação, na corrida e no atordoamento. |
| Restante do plano 02 | Ampliar as travessias e os usos das Formas, recompensar retornos, ajustar a dificuldade entre faróis, alinhar arte e animações, atualizar o QG e revisar som, controles e progresso salvo. |

## Rodada 4 · os dois postos da Carceragem

O segundo portão fica 600 px depois da guarita. Cada posto agora mostra as duas grades em miniatura. O painel acompanha a posição física, inclusive se o mecanismo precisar recuar. O segundo fica acima da viga para deixar livre a área do macaco. A prévia visual está em avaliação.

Antes, mirar para baixo com o rifle na guarita também puxava a alavanca. Outro disparo no segundo posto invertia a saída. Agora, cada alvo remoto abre a grade correspondente. Para voltar pelo corredor, solte a mira e acione o segundo posto para baixo. A passarela continua permitindo resgatar o policial e liberar ambas as grades.

| Forma Base, inimigos ativos, semente 3519 | Passos até x ≥ 1050 | Tempo a 60 Hz | Vida | Resgates |
| --- | ---: | ---: | ---: | ---: |
| Guarita e segundo posto | 468 | 7,80 s | 15/16 | 0 |
| Guarita e tiro na tranca pela passarela | 507 | 8,45 s | 15/16 | 1 |

Nos dois percursos, Miguel entrou pela Recepção e ativou o farol `cells`. São execuções dirigidas, uma por rota. As três corridas automáticas de `sequencia.gd` sem interação continuam parando na 03. Em `test_police_area.tscn`, os testes isolados cobrem a mira, disparos repetidos, bloqueio de visão, retorno manual, recuo das grades ocupadas, morte antes da passagem e recarga no farol com zero e cinco resgates.

**Teste de direção** — na primeira guarita, observar se a pessoa consegue prever qual grade estará fechada no corredor. Depois de uma inversão errada, verificar se consegue retomar a rota por conta própria.

## Rodada 3 · rugido na parede e canhão no chão

No [Santuário](../my-hero-son/levels/rooms/room_boss_tiger.tscn), observe a cabeça antes do bote. A cada três subidas normais, em ordem sorteada, o Tigre dá um bote direto, faz uma travessia seguida de rugido curto ou cruza duas vezes e varre o piso no sentido contrário. A reação a saltos repetidos continua direta, fora desse sorteio.

A faixa do rugido fica definida quando a boca começa a abrir. A carga dura 0,62 s. O raio curto percorre 228 px em 0,48 s e o longo percorre 300 px em 0,64 s. O núcleo tira 2 PV uma única vez. Depois de 0,18 s sem raio, o Tigre mira o bote na nova posição de Miguel. No chão, o recuo de perto leva o Tigre em direção à extremidade oposta em 0,46 s de voo. Com distância suficiente no pouso, ele arma o canhão e solta três tiros a 660 px/s.

| Ensaio por entrada | Rodada 2 | Rodada 3 |
| --- | --- | --- |
| Vitórias com pulos e tiros no mesmo lugar | 0/39 | 0/39 |
| PV restantes do Tigre contra tiro parado, nas três cadências | 7, 9, 3 | 17, 15, 13 |
| PV restantes do Tigre contra pulo e tiro, nas três cadências originais | 18, 24, 13 | 20, 20, 19 |

As duas entradas deram resultados iguais. Em `test_tiger_hunt.tscn`, Miguel parado perdeu 2 PV nas quatro combinações de parede e varredura. Ao correr após 12 quadros de aviso e usar dash no quadro seguinte, saiu sem dano. A interrupção remove o raio e o dano no mesmo passo.

**Para avaliar com controle em mãos** — ver se dá para reconhecer o rugido pela boca, escapar da faixa sem decorar a ordem e ter tempo de reagir ao bote seguinte. A leitura visual e a dificuldade ainda dependem desse teste.

## Rodada 2 · o Tigre e os saltos repetidos

Após a abertura, o Tigre observa os saltos de Miguel. Dois saltos na mesma região (até 64 px da posição inicial, com no máximo 1,6 s de intervalo) permitem trocar a próxima ação por um bote da parede. O Tigre termina o ataque atual antes de decidir. Mudar de posição ou dar uma pausa interrompe a sequência. A reação depende do salto, inclusive sem disparar. O chefe não consulta os botões do jogador.

Ao agarrar a parede o Tigre fixa o ponto de queda e avisa por 0,48 s. Depois disso Miguel pode sair de baixo sem ser seguido. Se acertar, o Tigre pousa e se recupera em 0,20 s. Se errar, fica exposto por 0,52 s. Um novo bote exige um salto adicional. A vida do chefe, o dano dos dois e as oportunidades de acertar tiros altos continuam iguais.

| Vitórias de Miguel em rotinas sem direção | Piloto 1 | Piloto 2 |
| --- | ---: | ---: |
| Tigre, salto e tiro nas três cadências originais | 2/3 | 0/3 |
| Tigre, só tiro ou só espada | 0/6 | 0/6 |
| Seis confrontos com os comandos originais | 17/54 | 15/54 |
| Tigre, varredura de 39 combinações pela esquerda | 14/39 | 0/39 |

A varredura é um ensaio separado. Para a coluna anterior, foi usada a decisão do estado Idle de `d07dff8`. Foram cruzados três intervalos de tiro e 13 de salto com semente 3519. A repetição espelhada pela direita terminou em 0/39. Nas cadências originais, o Tigre ficou com 18, 24 e 13 PV em ambas as entradas. Nas 45 lutas dos demais chefes, 62 tentativas de salas e nove percursos contínuos, os resultados coincidiram com a rodada 1.

**Teste de justiça.** Com um dash iniciado após a mira, Miguel escapou sem dano pelos dois lados. Sem desviar, perdeu 3 PV. A interrupção foi conferida antes e durante o mergulho. As rotinas que saltam pelas costas ou recuam em resposta às garras venceram com 8 e 9 PV. Elas conhecem os estados do chefe. Ainda cabe a quem joga avaliar se consegue reconhecer a tempo o momento de sair do lugar.

Para repetir a varredura, use na raiz do repositório os comandos abaixo. Remova `--saltos` para executar as nove tentativas originais pela direita.

```powershell
$teste = (Resolve-Path "tools/pilotos/pressao.gd").Path
godot --headless --fixed-fps 60 --path my-hero-son --script $teste -- --saltos
godot --headless --fixed-fps 60 --path my-hero-son --script $teste -- --saltos --direita
godot --headless --fixed-fps 60 --path my-hero-son res://tests/test_tiger_hunt.tscn
```

## Rodada 1 · comparação com a revisão de direção 02

Mesma campanha 2D em Godot 4.8 estável, mesmas sementes e comandos a 60 passos por segundo. Os três programas originais estão em [tools/pilotos](../tools/pilotos). Os números das lutas são vitórias de Miguel sem apertar uma direção.

| Cenário | Antes | Piloto | Interpretação |
| --- | ---: | ---: | --- |
| Tigre, só tiro | 3/3 | 0/3 | A garra protege o avanço de frente. |
| Tigre, só espada | 1/3 | 0/3 | Esperar parado trocando golpes perdeu nas três variações. |
| Tigre, salto e tiro | 0/3 | 2/3 | A nova brecha merece teste humano. As vitórias deixaram 1 e 5 PV. |
| Tigre, total | 4/9 | 2/9 | O padrão vencedor mudou. |
| Outros cinco confrontos | 15/45 | 15/45 | Os 45 resultados individuais se repetiram. O Rinoceronte ainda permitiu 7 vitórias em 9 tentativas. |
| Polícia, corrida contínua até a arena | 3/3 | 0/3 | As três rotinas pararam na Carceragem. |
| Minas e Base Aérea, corrida contínua | 1/6 | 1/6 | Só a cadência de 60 quadros nas Minas chegou ao chefe. |
| Salas isoladas, duas rotinas por sala | 62 tentativas | 62 tentativas | Só mudou a corrida com pulos e tiros na Polícia 03. Antes ia à 04, agora para na primeira grade. |
| Vértice, rota original até a arena | 9.257 passos | 9.257 passos | Rota de manutenção, sem Forma adquirida. Chegada com 7 PV e oito impactos. |
| Vértice, campanha com Tigre | — | 9.421 passos | Mais 164 passos (2,73 s). Mesmos 7 PV e oito impactos em 16∶9 e 4∶3. |

## Teste de direção no PC

Abra cada cena com F6 no projeto `my-hero-son`. Para avaliar a leitura visual, faça uma tentativa antes de explicar as soluções. Anote o que a pessoa percebeu, qual ação tentou e se conseguiu se recuperar do erro.

### 1. [Santuário do Tigre](../my-hero-son/levels/rooms/room_boss_tiger.tscn)

Na primeira cadência, 7 dos 13 pontos de dano da sequência entravam antes do primeiro corte. Defender só a aproximação ainda deixava uma vitória automática. A guarda agora vai até o começo do X, quando as duas garras entram em ação. Na mesma gravação, o total da sequência caiu para 4. A vida de 32 PV e o dano das armas foram preservados.

O alvo do avanço fica definido quando o Tigre prepara as garras. Experimente saltar pelas costas ou recuar antes do corte e responder na recuperação. Duas rotinas que reagem ao ataque venceram com 8 e 9 PV respectivamente. Elas consultam o estado do chefe, por isso não medem a legibilidade da animação. Na entrada pela direita, o Tigre agora cai do lado oposto, com a mesma distância inicial de 577 px. Os três testes de tiro parado deixaram o chefe com 7, 9 e 3 PV de cada lado.

**Decisão pendente.** Ver se pelo menos quatro de cinco pessoas reconhecem a guarda e a abertura. Se pular e atirar sem olhar continuar suficiente, investigar onde os tiros altos acertam antes de ajustar a próxima ação do chefe.

### 2. [Carceragem](../my-hero-son/levels/rooms/room_police_03.tscn)

Na guarita, aperte para baixo. No corredor de baixo, use a segunda alavanca e pule a divisória. Na passarela, atire na tranca e o policial abre as duas grades. A cela fica longe da linha de tiro de quem corre pelo piso. O rifle aciona a alavanca à distância com linha de visão. O mecanismo recua quando o vão está ocupado. Passar pelo bloco B ou libertar o policial garante a volta. O farol fica depois da saída.

**Decisão pendente.** A pessoa consegue explicar por que a segunda grade subiu? A passarela parece uma alternativa que vale o risco? Registrar tentativas de voltar à guarita e acionamentos acidentais.

### 3. [Vértice com o Tigre liberado](../my-hero-son/tests/aurora/piloto_vertice.tscn)

O atalho usa um save de teste. Na Forma Tigre, encoste no vidro e segure Especial e Cima. Solte na metade e tente de novo. O mecanismo exige 96 px de escalada real e libera a cabine permanentemente. Um save sem a Forma tem passagem de manutenção. No [Poço](../my-hero-son/levels/rooms/room_tower_03.tscn), pule sob a chapa à direita da subida principal e crave as garras. A saída baixa tem apoio de 1,05 s próximo à serra. A alta exige mais escalada e oferece descanso. A Base mantém o percurso de saltos alternados.

**Decisão pendente.** A pessoa entende o que movimenta a roda e reconhece o apoio frágil antes de cair? A rota alta compensa o tempo de escalada? A travessia obrigatória pelo lado de fora no andar em chamas continua como [ideia futura](TORRE_VERTICE.md).

## Repetição automatizada

Na raiz do repositório, execute com um perfil de teste. O ensaio de lutas imprime `RES`, o de salas imprime `WALK` e o de travessias imprime `PATH`. Na leitura de `WALK`, confira o destino. Uma saída pode levar de volta à sala anterior. A cena automática da torre registra a entrada na arena antes dos passos finais de conferência do chefe.

```powershell
foreach ($ensaio in 'pressao', 'corrida', 'sequencia') {
    $arquivo = (Resolve-Path "tools/pilotos/$ensaio.gd").Path
    godot --headless --fixed-fps 60 --path my-hero-son --script $arquivo
}
godot --headless --fixed-fps 60 --path my-hero-son res://tests/aurora/percurso_torre.tscn
godot --headless --fixed-fps 60 --path my-hero-son res://tests/aurora/percurso_torre.tscn -- --com-tigre
godot --headless --fixed-fps 60 --path my-hero-son --resolution 1024x768 res://tests/aurora/percurso_torre.tscn -- --ipad --com-tigre
```
