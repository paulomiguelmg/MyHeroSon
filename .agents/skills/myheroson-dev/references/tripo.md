# Tripo Studio no MyHeroSon

## Confirmar a sessão sem gastar créditos

1. Identifique onde o trabalho roda. No Windows, abra a pasta local do MyHeroSon com a branch `Dev` e inicie uma conversa em **New chat** no computador que tem o MCP. Escolha o PC ou **Local** se houver seletor. Uma conversa na nuvem não herda automaticamente a configuração do Windows.
2. Confira as ferramentas disponíveis na própria conversa. O nome local pode ser `tripo_ai` ou `tripo`. A skill orienta o trabalho. O MCP fornece as operações. O número de ferramentas no painel indica descoberta do catálogo. O número de tokens descreve o catálogo e não mede créditos da Tripo.
3. Confira a descrição da operação antes de chamar. Teste com uma consulta autenticada somente de leitura, sem cobrança, por exemplo a listagem mínima de tarefas da conta, se disponível. Uma lista vazia bem-sucedida também serve. Se só houver um catálogo público, informe que a conta segue sem confirmação. Não exponha dados de tarefas privadas. Consulte saldo somente se houver ferramenta para isso.
4. Se a autenticação falhar, use o login OAuth do servidor no computador que executa a tarefa. O endereço oficial é `https://msapi.tripo3d.ai/mcp`. Deixe **Bearer token env var** vazio no fluxo OAuth. Não coloque “OAuth” nesse campo. Com a CLI instalada, `codex mcp list` mostra o nome exato e `codex mcp login tripo_ai` inicia o login se esse for o nome cadastrado. Reutilize a conexão válida. Nunca peça senha, token, QR de pareamento ou URL de retorno pelo chat.
5. Em caso de bloqueio ou falta de ferramenta, informe exatamente o que foi verificado. Deixe uma instrução copiável para retomar no dispositivo correto. Não repita login bloqueado, não migre credenciais e não gere um substituto no Higgsfield, PixelLab ou gerador de imagens.

### Tablet como controle do PC

Se a versão e a conta oferecerem acesso remoto, no aplicativo de desktop abra **Settings → Connections → Control this PC → Set up**. Pareie o tablet de confiança pelo QR na mesma conta e no mesmo espaço de trabalho. Em **Codex** ou **Remote** no aplicativo ChatGPT, escolha o PC e o projeto local. Mantenha o PC acordado, conectado e com o aplicativo aberto. O MCP e as skills vêm do PC. Abrir um chat comum no tablet não seleciona esse computador. Consulte o [guia oficial de conexões remotas](https://developers.openai.com/codex/remote-connections/).

## Uma amostra de cada vez

- Confirme o alvo, o arquivo de referência e a saída solicitada. Para Miguel na Forma Tigre use [a pose da Forma](../../../../reference/hero_tiger/hero_tiger_base.png) ou a imagem indicada por Paulo. O [recurso da Forma](../../../../my-hero-son/data/forms/tiger_form.tres) descreve escalada e garras. O chefe Tigre é outro personagem. Preserve capacete fechado, visor âmbar, listras e proporções de Miguel. Uma direção nova precisa continuar legível de perfil.
- Reuse o arquivo aprovado quando solicitado. Para imagem → 3D, confira a silhueta, a separação de mãos, garras e pernas e o [alfa real](movimento.md#sprites-e-transparência). Não regenere o conceito por conveniência. Envie apenas a referência autorizada ao serviço escolhido.
- Verifique a conta, o custo da operação e os adicionais antes do envio. Respeite a autorização e o teto definidos. Se faltar preço ou autorização, indique a decisão pendente. Para um teste, faça uma única tarefa. Não acrescente texturas pagas, outras vistas, rig, animação ou novas tentativas sem cobertura. Em caso de demora, consulte o ID existente antes de reenviar.
- Distinga conceito 2D, malha 3D, rig, animação e integração. Para malha, inspecione frente, perfil e costas, buscando garras fundidas, membros colados, assimetrias e peças soltas. Para movimento, verifique as articulações e a silhueta na escala do jogo. Só declare validação no Godot após executar e observar a cena. Mantenha o teste separado da campanha até autorização de integração.
- Informe serviço, operação, tarefa, resultado observado e limites. Separe preço estimado, cobrança comprovada e saldo desconhecido. Guarde a mídia de revisão fora do Git. Uma aprovação estética não substitui o teste técnico solicitado.

## Exemplo de primeira mensagem local

> Use apenas o MCP da Tripo Studio neste PC. Confira o acesso com uma consulta autenticada de leitura gratuita. Informe se há imagem para 3D e consulta de saldo. Sem upload, geração ou gasto. Se faltar acesso, pare e explique.
