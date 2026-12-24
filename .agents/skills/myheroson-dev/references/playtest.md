# Playtest de Miguel e das salas

Escolha a linha afetada. Compare a mesma entrada, luz, escala e câmera antes e depois. Observe primeiro em velocidade normal, depois em câmera lenta e em close nos quadros críticos. Separe impressão do jogador de medidas técnicas.

| Pedido | O que conferir |
| --- | --- |
| Movimento mais solto | Correr, frear, virar, saltar e pousar para os dois lados. Conferir oposição de braços e pernas, contato da sola em coordenadas do mundo e transição para a pose seguinte. |
| Escala e identidade | Preservar olhos, boca, cabelo, queixo junto à gola, placas e reator. Medir articulações sem incluir lâmina ou rastro. Distinguir flexão dos joelhos de deformação. |
| Dash do Mirante | Em solo e ar, conferir cada jato na respectiva sola, olhar na direção do voo, alcance, saída em corrida, recarga e colisão com a barreira. |
| Tiro e combo | Conferir antebraço visível, canhão no punho e projétil no emissor. Conferir a pega no cabo, o arco dos cortes, um impacto por golpe, alcance, cancelamento e recuperação. |
| Formas da campanha | Trocar em espaço livre e sob teto baixo. Conferir apoio, bloqueio da troca sem espaço, colisão, dano, HUD e restauração da Forma Base. |
| Sala | Aplicar o [teste de desafio](#desafio-da-sala). Testar entrada, rota principal, fronteiras, leitura da ameaça, fuga, dano, derrota e reinício. Preservar acesso a caminhos de retorno e pontos de salvamento quando existirem. |
| Dano por contato | Confira o tipo de inimigo e seu estado. Meça PV, recuo e tempo sem controle ao esbarrar no chão e no ar. Sobreponha golpe e contato no mesmo quadro e confira se só o golpe entra. Teste a recuperação de perto com a katana e a travessia sem dano. Uma rota automática comprova que a esquiva é possível. Para estimar dificuldade, meça tentativas de jogadores. |
| Perigo no cenário | Confronte o contorno visível com o piso e a área de dano. Teste as bordas, o espaço entre focos e a saída nos dois sentidos. Confira o dano por entrada, a reentrada e a queda com os últimos PV. Fumaça, reflexos e efeitos de fundo devem preservar a leitura dos apoios seguros. |
| Áudio | Ouvir isolado e com a mixagem real. Conferir sincronização, repetição, sobreposição e volume. Testar ataques seguidos e cancelamento. |

Na campanha, consulte o [roteiro Aurora](../../../../my-hero-son/tests/aurora/README.md) e confira a cena real. Na branch `codex/mirante-25d`, consulte `labs/mirante/README.md` e `labs/mirante/sources/REFERENCIA.md`. Tab alterna as cenas do laboratório.

Ao avaliar desempenho, use execução normal e identifique hardware e tempo de quadro. Uma gravação com passo fixo permite comparar animações, mas não mede fluidez no PC do jogador.

Ao relatar um defeito, informe cena, comando, resultado esperado, observação e como reproduzir. Para validação artística, mostre um recorte que ajude Paulo a decidir sem precisar conhecer Godot.

## Desafio da sala

Use uma linha por trecho jogável. Registre a visita inicial e os atalhos de retorno separadamente.

| Trecho | Habilidade disponível | Sinal antes da decisão | Ação e alternativa | Erro e recuperação | Evidência |
| --- | --- | --- | --- | --- | --- |
| Exemplo de vão | Base, um dash aéreo | Duas bordas visíveis e marca de impulso | Pular e usar dash ou saltar durante o dash | Cair, sofrer um impacto e sair pela parede | Gravação da ida, erro e volta |

1. **Medir antes de editar.** Tente atravessar com o comando mais simples, depois com a técnica pretendida. Registre onde a primeira tentativa falha e por que a segunda funciona. Se pular sempre do mesmo jeito resolve todos os encontros, varie o terreno, o tempo ou a escolha de rota. Preserve atalhos deliberados e soluções habilidosas.
2. **Apresentar, praticar e cobrar.** Mostre uma ameaça por vez com um erro recuperável. Combine só ameaças já apresentadas e reserve chão seguro para observar e reagir. Desenhe trechos tranquilos com propósito. Evite introduzir perigo novo durante uma queda fatal ou no ponto de retorno.
3. **Tornar a consequência previsível.** Diferencie cenário, dano e morte pela forma, movimento e som. Confira com o áudio desligado. Veja o aviso, a borda e a saída no enquadramento real, inclusive no tablet. Meça do primeiro aviso visível ao primeiro contato possível na aproximação mais rápida.
4. **Forçar os erros no Godot.** Antecipe e atrase o comando, falhe com pouca vida, deixe a ameaça repetir, recue e entre pelo outro lado. Verifique a possibilidade de escapar, ausência de dano duplicado, morte única, retorno seguro e progresso preservado. Teste com o mínimo de habilidades da rota, inclusive sem melhorias opcionais.
5. **Comparar o resultado.** Guarde uma travessia limpa e uma falha com recuperação. Registre tentativas, mortes por trecho, causa percebida, tempo para tentar de novo e comandos usados. Se a falha não for compreensível, melhore o aviso antes de ajustar a dificuldade. Testes automáticos medem viabilidade. Só atribua dificuldade percebida a quem jogou.

### Sinais e recuperação

- **Perigos do cenário.** Paulo prefere sinais naturais antes de uma queda. Na ponte, surgem pequenas rachaduras e se solta poeira. No letreiro do Jungle Royale, cede uma fixação e a placa balança. Preserve esses detalhes e deixe o jogador observá-los. Evite setas, marcações no chão e brilho de alerta nesses objetos.
- **Sem depender de cor ou áudio.** Confira o encontro sem som e em escala de cinza. O aviso precisa mudar silhueta, posição ou ritmo. Diferencie o perigo da decoração e evite flashes rápidos. Em texto funcional pequeno, procure contraste de pelo menos 4,5 para 1 sobre o fundo real.
- **Erro recuperável.** Provoque o primeiro impacto e registre onde o jogador volta a comandar o herói. Com a habilidade mínima, demonstre uma saída segura antes da próxima ameaça. Confira se pausar e retomar durante o aviso preserva o tempo de reação.
- **Próximo apoio.** Observe o quadro de maior sobreposição entre efeito, personagem e cenário. A borda onde se pode pousar e a direção de saída devem continuar legíveis na ida e na volta. No tablet, inclua o HUD e os controles na verificação.

### Escala e desafio na câmera do jogo

Registre a escala do marco em larguras da tela e mostre a aproximação, a travessia e a saída sem legenda explicativa no cenário. Confira se a forma e a relação com o entorno comunicam o lugar. Na Rua 01, o primeiro viaduto tinha só 192 px de largura e parecia um portão. Faltavam acesso, pista e altura sobre a rua. Demonstre qual decisão muda de um obstáculo para outro. Um roteiro automático bem-sucedido comprova uma solução, mas só quem joga pode avaliar o desafio.

Ao revisar uma travessia suspensa, observe também o terço inferior da tela. Confira na subida, em altura máxima e durante a queda se as vigas continuam além da câmera e se tiles, reflexos, chuva ou linhas de fundo sugerem um piso inexistente. Lance raios de colisão nos vãos. Para pisos que cedem, compare o tempo de aviso com o tempo de travessia por peça. Teste correr, hesitar, cair, empurrar um inimigo para fora, voltar após a recomposição e reaparecer no último ponto de controle. Mostre a gravação até que o jogador recupere o controle.

### Leitura do cenário

Defina o que o jogador precisa saber a cada momento. Um vão aberto exige que ele veja a borda e o pouso antes do salto. Um piso gasto pode surpreender ao ceder, desde que o contato revele o perigo a tempo de reagir.

1. **Aproximação.** Compare com o piso vizinho na câmera do jogo, com áudio desligado. Verifique continuidade de silhueta, material, espessura, guarda-corpo, sombras, iluminação e ritmo das juntas. Procure indícios involuntários nas extremidades e nos pilares. Se for possível contar todas as peças frágeis de longe pelas cores, setas ou cortes repetidos, reveja o desenho.
2. **Contato.** Pare sobre uma peça. Verifique se a fissura cresce a partir da marca inicial e se há uma reação visível fora da silhueta do personagem. Confira se fragmentos ou poeira aparecem antes de perder o apoio. Compare os quadros úteis com o tempo que a Forma disponível leva para atravessar a peça. Repita correndo e hesitando.
3. **Ruptura.** Acompanhe o mesmo material do piso e da proteção lateral durante a queda. Procure partes flutuando, colisão invisível, quebra de uma peça sem contato e efeitos cobrindo a plataforma seguinte. Teste inimigos empurrados para o vazio e ataques durante a travessia.
4. **Recuperação.** Atravesse nos dois sentidos, espere a recomposição e provoque uma queda fatal. Confirme o retorno seguro com controle e vida restaurados. Inclua esse momento no vídeo. Mostre a primeira leitura sem sobrepor explicações às pistas.
5. **Progressão.** Apresente a mecânica em trecho curto e aumente a pressão gradualmente. Coloque patrulhas e pontos de retorno em apoios firmes. Confirme que há uma resposta possível ao ataque antes do próximo salto.

Se o objetivo é exigir uma manobra, inclua um teste que tente dispensá-la. Para cada grupo de lajes, parta de piso firme nos dois sentidos e mantenha apenas a direção até atravessar ou cair. Compare com uma tentativa bem-sucedida usando comandos reais. Meça o tempo do contato à perda de apoio e o avanço durante esse intervalo. Confira a largura da colisão e a possibilidade de alcançar a próxima peça. Na revisão `28352aa`, a Base cruzava os três grupos nos dois sentidos sem saltar, embora os testes de queda com o personagem parado passassem.

Na Via Norte, a revisão `8c570e8` passava nos testes de percurso, mas as setas âmbar, a ausência de guarda-corpo e as balizas revelavam as lajes. O [roteiro da Rua 01](../../../../my-hero-son/tests/aurora/README.md#rua-em-chamas) combina comparação visual, tempo até a quebra, tentativa com pausa, morte e retorno.

### Medir vãos e paredes

Na raiz do repositório, após importar a campanha, rode no PowerShell com o Godot 4.8 no PATH.

```powershell
$sonda = (Resolve-Path ".agents/skills/myheroson-dev/scripts/travessia.gd").Path
godot --headless --path my-hero-son --fixed-fps 60 --script $sonda -- 160 0
godot --headless --path my-hero-son --fixed-fps 60 --script $sonda -- 0 128
```

Os dois argumentos são a largura do vão e a subida do piso de destino em pixels. A sonda usa o jogador da campanha sobre dois blocos temporários. Inicia o movimento a 32, 16 e 12 px da borda. Compara pulo, dash iniciado no ar, pulo durante o dash e, se houver desnível, um salto na parede. O resultado é a chegada ao piso superior ou oposto em até 135 passos. O código de saída indica a execução da ferramenta. Um salto que falha pode ser a evidência procurada.

As superfícies de chegada são largas, sem inimigos, teto ou fogo. Uma tentativa sem pouso não prova impossibilidade. Verifique as margens de salto, tolerância da borda, rotas alternativas, pouso em plataforma curta e visibilidade na sala real.
