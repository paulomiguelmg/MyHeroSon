---
name: myheroson-dev
description: Orienta o desenvolvimento do MyHeroSon em Godot. Use ao planejar, implementar, depurar, revisar ou testar Miguel, Formas, combate, movimento, salas, arte e áudio da campanha ou do Mirante. Também serve para controlar escopo, tokens e gerações nessas tarefas.
metadata:
  version: "2.0.0"
---

# Desenvolvimento do MyHeroSon 2.0

Leia as regras do [projeto](../../../AGENTS.md). Use o menor ciclo que consiga demonstrar o resultado.

## Escolha pelo pedido

Identifique o alvo e a revisão aprovada antes de editar. Use a linha que explica o sintoma. Combine outra somente se o trabalho cruzar áreas. As decisões de Paulo e os testes do projeto têm prioridade sobre exemplos genéricos. O [índice local](../README.md) lista as especialidades instaladas.

| Quando o problema for | Abra conforme a necessidade | Prova útil |
| --- | --- | --- |
| Arte, cenário, identidade, importação de sprites | [Acervo e inspeção](references/acervo.md) e [movimento](references/movimento.md) para poses | Identidade conferida, comparação com a área anterior e leitura em movimento |
| Distância de salto, sequência de perigos, enquadramento | [Percurso e câmera](references/percurso.md) e [playtest](references/playtest.md) | Rota com a Forma disponível, um erro recuperável e o perigo visível antes da decisão |
| Inimigo, chefe, peso do golpe, som e reação | [Combate e decisões](references/combate.md) e [movimento](references/movimento.md) para o contato | Uma execução que acerta, outra que evita e uma interrupção |
| Referências quebradas, queda de desempenho, shader, HUD ou save | [Integração e diagnóstico](references/integracao.md) | Comparação reproduzível com a versão boa no alvo correto |

Ao trabalhar com GDScript, animação, física ou áudio, use a especialidade local correspondente e os critérios acima. Cada uma tem uma única entrada. Para uma pergunta de avaliação, explique a decisão sem alterar o jogo.

## Janelas de teste no PC de Paulo

- Reserve sempre o monitor principal de Paulo. Ele autorizou o uso do outro monitor mesmo enquanto joga. Abra qualquer janela de trabalho diretamente no secundário, sem passar pelo principal. Se não puder garantir a posição desde o início, não abra. Nunca feche, minimize ou reposicione o jogo dele.
- Para prévias do Godot, use o executável sem console em modo janela. Na raiz, obtenha `$janela = & ./.agents/skills/myheroson-dev/scripts/janela.ps1` e passe `@janela` ao Godot. Descubra a posição a cada execução. Se faltar o segundo monitor, não abra. Preserve a tela padrão do jogo distribuído.
- Respeite pedidos de não abrir a fase. Não faça capturas gráficas nesses casos. No Windows, `--wid`, um contêiner invisível ou `-WindowStyle Hidden` ainda podem tomar o foco. Para testes e importações use apenas `--headless` sem criar console (por exemplo, subprocess com `CREATE_NO_WINDOW` no Windows). Redirecione a saída para arquivos. Se houver interferência, interrompa a execução.

## Antes de gerar ou implementar do zero

- Consulte o acervo do projeto e os recursos pertinentes da IA ou do servidor MCP. Use consultas gratuitas de leitura e reaproveite resultados ainda válidos. Confira o que está acessível na conexão atual e o que só está disponível na interface do serviço.
- Compare adaptar um recurso existente com criar um novo. Considere a qualidade na escala do jogo, a compatibilidade, o tempo de ajuste e os créditos. Antes de investir em trabalho manual extenso, explique brevemente o que encontrou e por que escolheu esse caminho.
- Para animações no Tripo, confira o esqueleto do modelo, a biblioteca de movimentos compatíveis e a opção de transferir a animação para o personagem. Para a katana, por exemplo, procure cortes como `slash` e `chop` e avalie a pegada, o fio da lâmina e a transição entre golpes. Teste em cópia, dentro da autorização vigente, preservando a versão aprovada.

## Quando Paulo escolher uma ferramenta

O serviço pedido faz parte da entrega. Resolva também menções como “nele” pelo contexto. Antes de gerar, confirme a ferramenta na conversa atual e a autorização aplicável. Se o serviço estiver indisponível, pare a geração, explique o bloqueio e indique como retomar. Só troque de serviço, conta, formato ou etapa com autorização explícita. Isso vale mesmo para uma prévia gratuita. Aprovar uma imagem não autoriza outra geração.

Para Tripo, MCP, troca de dispositivo ou teste de uma Forma em 3D, siga [o roteiro de acesso e produção](references/tripo.md). Diferencie catálogo, acesso autenticado, tarefa enviada e resultado inspecionado.

## Ciclo de trabalho

1. Resuma em uma frase o efeito percebido, o que preservar e a prova de melhora. Registre a revisão, a cena, os comandos e o comportamento original uma vez. Separe decisões aprovadas de problemas abertos.
2. Abra só o roteiro pertinente. Para animação, postura, simetria e equipamento, siga [movimento](references/movimento.md). Para salas, áudio, combate e Formas, escolha a linha do [playtest](references/playtest.md). Consulte o [índice](../README.md) quando precisar de uma especialidade.
3. Quando Paulo fornecer vídeo, registre os tempos e a intenção de cada ação antes de animar. Confira a leitura na escala do jogo. Escolha uma medida que revele o defeito na versão anterior e repita na candidata. Se a versão rejeitada passar, reveja o critério. Para combos, confira também o plano de corte e as trocas de guarda.
4. Reproduza o defeito. Isole uma causa por rodada em um trecho curto. Siga a seção 2 de `CLAUDE.md`. Proteja a versão jogável. Teste também os consumidores de código compartilhado.
5. Compare com o original sob as mesmas condições no Godot. Veja ou ouça o resultado. Registre em uma linha por rodada o sintoma, a hipótese, a evidência e a decisão. Se duas tentativas repetirem o defeito, mude o método de diagnóstico antes de gastar em outra variante. Mantenha a última versão boa se a candidata piorar.
6. Informe em português o que mudou, evidência, limites, como testar, gastos externos e commit publicado quando houver. Diferencie teste técnico, avaliação visual e aprovação de Paulo.

## Padrão aprovado de Miguel na campanha 2D

Paulo fechou a Forma Base com **Aurora, opção 04, cel shading pré-renderizado**. Preserve esse visual também em salas isoladas, comparações, capturas e vídeos. Use Miguel como referência de brilho, sombra e contorno para o elenco. Ajuste o entorno e os demais personagens. Mude a identidade de Miguel somente a pedido de Paulo.

Antes de mostrar Miguel, siga a [conferência visual da Forma Base](references/movimento.md#forma-base-de-miguel). Confira o sprite em execução e a resolução final. Arquivos iguais podem produzir imagens diferentes. Preserve os originais, as edições locais e a última versão aprovada. Faça experiências em cópia recuperável e investigue divergências antes de substituir recursos ou gastar créditos.

## Continuidade visual da campanha 2D

- **Padrão de acabamento e identidade própria.** Use o cassino para calibrar materiais, luz, relevo, sombras, contornos e escala. Crie silhuetas e objetos que contem a função de cada lugar. Antes de integrar uma peça reconhecível de outra área, compare as duas cenas lado a lado. Reserve a repetição para objetos que devam ser os mesmos no mundo do jogo. O balcão verde do Jungle Royale, por exemplo, identifica o cassino. O hotel Vértice precisa de uma recepção própria.
- Antes de refazer uma área, confira a transição a partir da área anterior. Use a [Recepção do Jungle Royale](../../../my-hero-son/levels/rooms/room_jungle_01.tscn) e a [direção de arte do cassino](../../../design/JUNGLE_ROYALE.md#arte) como referências de acabamento. Preserve a identidade de cada lugar. Compare na mesma resolução o relevo, o brilho dos materiais, a sombra de contato, os contornos e a profundidade atrás de Miguel.
- Escolha uma tela representativa antes de repetir a arte pelas salas. Compare no Godot a referência e a candidata com Miguel Aurora na mesma escala. Confira uma peça em movimento e a vista ao fundo durante o deslocamento da câmera. Registre separadamente o que passou nos testes de percurso e o que Paulo aprovou visualmente.
- Para objetos em destaque, consulte o acervo e avalie o Tripo, inclusive a pré-renderização de peças separadas em 2D. A colisão e o movimento podem continuar em GDScript. Para a paisagem, avalie uma pintura própria em camadas, com luz e perspectiva coerentes durante todo o percurso. Siga as autorizações de custo e envio acima.
- **Regressão da Girafa.** Na [Torre Vértice](../../../design/TORRE_VERTICE.md), a revisão `7135eb9` passou nos testes, mas a cidade antiga e as peças planas destoaram do cassino. Ao retomar, compare especificamente a entrada, as portas, os elevadores, os bagageiros, as plataformas e a vista pelas janelas. A versão jogável é a referência de mecânica. A direção de arte segue em revisão.

## Comunicação durante a revisão

Antes de mostrar uma imagem, identifique a etapa na mensagem e na própria prancha. Numere os testes e as prévias na tarefa. Para vídeos, identifique a etapa na abertura ou na legenda. Na primeira prévia, indique a origem do material e se houve consumo de créditos externos.

| Etapa | O que Paulo deve fazer | O que o agente faz |
| --- | --- | --- |
| **Teste N · em andamento** | Pode aguardar. | Diga o que está sendo isolado e qual defeito ainda está em correção. Evite exibir repetições. |
| **Prévia N · para avaliação** | Pode opinar já ou interromper a direção. | Assim que o trecho for legível, mostre o recorte ou clipe com os quadros relevantes, diga o que mudou e faça uma pergunta concreta sobre a percepção. Indique o que falta conferir. |
| **Versão validada no Godot** | Pode jogar e avaliar a direção artística. | Informe a cena, o que foi inspecionado, testes, limitações e se está local ou publicada. Só use este rótulo após conferir o resultado no jogo. |

Na prévia, faça a pergunta por um canal assíncrono quando disponível. Continue os testes independentes enquanto aguarda. Não gaste gerações em variações da mesma decisão. Incorpore a resposta antes de avançar no que depende dela. Silêncio não é aprovação artística. Respeite o escopo já autorizado e diferencie aprovação de publicação.

## Desafio em todas as telas jogáveis

Para alterar uma sala existente, use o plano e os controles já definidos. Aplique diretamente a [revisão de sinais e recuperação](references/playtest.md#sinais-e-recuperação). Essa verificação é local e independe de um serviço de criação de jogos.

Cada tela precisa de uma intenção de jogo. Ao criar ou revisar uma sala, descreva qual decisão o jogador toma, o sinal que permite antecipá-la e o que acontece se errar. Aplique o [teste de desafio da sala](references/playtest.md#desafio-da-sala) antes do acabamento. Para travessias, meça o alcance com a Forma disponível naquela visita. Para combate, demonstre uma resposta possível. Dê espaço para recuperar o controle entre ameaças. Registre a função dos trechos de descanso, salvamento e orientação.

Reveja o desenho se uma ação repetida anular todos os desafios previstos, se a rota exigir um poder ainda indisponível ou se a falha depender de uma ameaça invisível. Antes de publicar, valide a ida, o retorno previsto, um erro intencional e uma tentativa bem-sucedida no Godot. Separe as medições do teste com jogadores.

### Integrar o desafio ao cenário

- Preserve o que Paulo aprovou. Se o problema é o piso entregar a queda, mantenha a velocidade, os tempos de reação, os encontros e os pontos de retorno como referência. Mude primeiro a leitura visual e repita a mesma travessia.
- Para uma ameaça que se revela ao toque, use um indício natural antes do contato e uma reação clara enquanto ainda dá para escapar. Reserve a sinalização explícita para decisões que precisam ser tomadas de longe, como um salto sobre um vão aberto.
- Faça o [teste de leitura do cenário](references/playtest.md#leitura-do-cenário) antes de publicar. Compare a aproximação, a reação ao comando, a consequência e a recuperação. Documente na referência da sala os números e comandos específicos.
- Quando uma revisão revelar algo que o teste deixou passar, registre a causa e uma verificação capaz de distinguir a versão anterior da nova. Reaproveite a mesma captura para a avaliação de arte e de jogabilidade sempre que possível.

## Bloqueios de animação

- **Defina a saída antes da primeira geração.** Se uma prévia puder virar sprite, produza o personagem separado do cenário desde o primeiro teste. Confira o canal alfa real ou use fundo sólido contrastante e valide a extração em uma amostra. Siga o [protocolo de sprites e transparência](references/movimento.md#sprites-e-transparência) antes de aprovar o lote ou começar a recortar à mão.
- **Um combo precisa de golpes distintos.** Antes de polir a espada, descreva o que cada ataque faz com o corpo e como deixa Miguel preparado para o seguinte. Compare os golpes lado a lado em velocidade normal. Se os três parecerem o mesmo corte curto para a frente, interrompa o polimento e refaça a coreografia. Aplique o [teste de leitura do combo](references/movimento.md#identidade-dos-golpes).
- Se Paulo apontar uma desconexão, uma torção ou um movimento repetido, registre o defeito e os quadros citados como teste de regressão. Volte a eles e aos vizinhos antes de variar o estilo ou os efeitos. Não peça outra referência quando o material existente permitir testar a hipótese.
- **Bloqueie a publicação** se mão e equipamento se separarem, se a articulação inverter ou se houver salto de pose na passagem entre ações. Mesmo que a física, o dano e a trajetória estejam corretos, confira o contato na imagem renderizada. Use o protocolo de [articulações e empunhadura](references/movimento.md#articulações-e-empunhadura).
- Ao repetir uma falha, identifique a verificação que faltou e acrescente a prova ao roteiro. Registre o trabalho de correção como tal. Separe pedidos novos de defeitos já relatados.

## Orçamento

- Guarde gravações e comparações de QA fora do Git por padrão. Prefira um link para o arquivo temporário e uma cena reproduzível com F6. Substituir ou apagar uma prévia já versionada mantém a versão antiga no histórico. Antes de incluir mídia de revisão, confirme que Paulo pediu a publicação no repositório e informe o tamanho.

- Reuse leituras, capturas e testes ainda válidos na mesma revisão. Traga só os erros relevantes. Exporte o pacote completo na entrega quando solicitado.
- Trabalhe individualmente por padrão. Se houver delegação autorizada, divida tarefas independentes com arquivos e limites definidos. Centralize a integração.
- Antes de gerar fora do projeto, verifique autorização de envio, custo e teto. Teste uma amostra antes do lote. Separe estimativas de cobranças confirmadas.
- Ao recomendar esforço, use o nível atual para rotina, High para diagnóstico complexo e Extra High para uma investigação delimitada se as evidências continuarem contraditórias. Compare minutos totais até aprovação, revisões e créditos medidos quando disponíveis.

## Testes

Na raiz, use Godot 4.8 estável e Python 3. Defina `GODOT_BIN` para o verificador se necessário. Importe o alvo antes do primeiro teste e após mudar recursos.

```sh
python .agents/skills/myheroson-dev/scripts/check.py aurora
```

Na campanha, substitua `aurora` por `transicoes`, `test_movement` ou outro nome de cena de teste. No Mirante, importe `labs/mirante/ZaneLab` e use `base`, `movimento`, `dash`, `combo`, `rua` ou `mirante` para todos. Confira o log em caso de falha.

Na campanha, se houver dúvida sobre os atlas de Aurora ou troca de mobiliário entre o Jungle Royale e o Vértice, rode `python .agents/skills/myheroson-dev/scripts/acervo.py` antes de refazer a arte. Após mover cenas, scripts ou recursos, confira as [referências do projeto](references/integracao.md). Ao atualizar os utilitários, rode `python .agents/skills/myheroson-dev/scripts/test_tools.py -v` com o [ambiente de imagens](references/acervo.md#verificações-a-partir-da-raiz) e informe se algum caso foi pulado.

Na entrega de alterações jogáveis da campanha, confirme a revisão final com os comandos abaixo. Para ferramentas ou documentos isolados, valide exemplos, links e comportamento da ferramenta.

```sh
godot --headless --path my-hero-son --import
godot --headless --path my-hero-son --quit-after 120
bash tools/run_tests.sh
```
