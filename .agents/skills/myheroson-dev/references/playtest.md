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

### Escala e desafio na câmera do jogo

Registre a escala do marco em larguras da tela e mostre a aproximação, a travessia e a saída sem legenda explicativa no cenário. Confira se a forma e a relação com o entorno comunicam o lugar. Na Rua 01, o primeiro viaduto tinha só 192 px de largura e parecia um portão. Faltavam acesso, pista e altura sobre a rua. Demonstre qual decisão muda de um obstáculo para outro. Um roteiro automático bem-sucedido comprova uma solução, mas só quem joga pode avaliar o desafio.

Ao revisar uma travessia suspensa, observe também o terço inferior da tela. Confira na subida, em altura máxima e durante a queda se as vigas continuam além da câmera e se tiles, reflexos, chuva ou linhas de fundo sugerem um piso inexistente. Lance raios de colisão nos vãos. Para pisos que cedem, compare o tempo de aviso com o tempo de travessia por peça. Teste correr, hesitar, cair, empurrar um inimigo para fora, voltar após a recomposição e reaparecer no último ponto de controle. Mostre a gravação até que o jogador recupere o controle.

### Medir vãos e paredes

Na raiz do repositório, após importar a campanha, rode no PowerShell com o Godot 4.8 no PATH.

```powershell
$sonda = (Resolve-Path ".agents/skills/myheroson-dev/scripts/travessia.gd").Path
godot --headless --path my-hero-son --fixed-fps 60 --script $sonda -- 160 0
godot --headless --path my-hero-son --fixed-fps 60 --script $sonda -- 0 128
```

Os dois argumentos são a largura do vão e a subida do piso de destino em pixels. A sonda usa o jogador da campanha sobre dois blocos temporários. Inicia o movimento a 32, 16 e 12 px da borda. Compara pulo, dash iniciado no ar, pulo durante o dash e, se houver desnível, um salto na parede. O resultado é a chegada ao piso superior ou oposto em até 135 passos. O código de saída indica a execução da ferramenta. Um salto que falha pode ser a evidência procurada.

As superfícies de chegada são largas, sem inimigos, teto ou fogo. Uma tentativa sem pouso não prova impossibilidade. Verifique as margens de salto, tolerância da borda, rotas alternativas, pouso em plataforma curta e visibilidade na sala real.
