---
name: myheroson-dev
description: Orienta o desenvolvimento do MyHeroSon em Godot. Use ao planejar, implementar, depurar, revisar ou testar Miguel, Formas, combate, movimento, salas, arte e áudio da campanha ou do Mirante. Também serve para controlar escopo, tokens e gerações nessas tarefas.
---

# Desenvolvimento do MyHeroSon

Leia as regras do [projeto](../../../AGENTS.md). Use o menor ciclo que consiga demonstrar o resultado.

## 1. Defina a entrega

Em uma frase, descreva o que o jogador deve conseguir fazer, o que deve permanecer igual e como comprovar. Se o pedido for uma opinião, revisão ou estimativa, entregue essa análise e preserve os arquivos do jogo. Quando houver um vídeo ou uma imagem, extraia características observáveis e preserve a identidade original do jogo.

Exemplo para “o dash parece duro” — revisar postura e saída em velocidade, preservar alcance e recarga, comparar o mesmo percurso nos dois sentidos. Primeiro meça a situação atual. Registre valores de referência antes de mexer em física, dano ou janela de comando.

### Simetria e proporção de Miguel

Para Paulo, simetria, proporção e continuidade da silhueta são critérios de aprovação. Dimensione equipamentos pelo corpo que os usa. Compare a mesma pose em ambos os sentidos, de perto e na câmera de jogo. Mantenha escala, comprimentos e pontos de contato entre quadros. Preserve assimetrias intencionais da armadura e a mão que empunha a arma.

Na espada, comece pela largura da palma fechada e pela espessura dos dedos. Centralize a empunhadura na luva, confira a sobra de cabo até a guarda e o pomo e alinhe braço, punho, emissor e lâmina. O cotovelo não pode dobrar ao contrário. Reveja a antecipação, o impacto e a recuperação também com o rastro desligado. Corrija proporções sem redimensionar Miguel. Verifique o alcance e as colisões após cada ajuste.

## 2. Escolha o esforço proporcional

| Trabalho | Primeira ação | Quando ampliar |
| --- | --- | --- |
| Diagnóstico | Reproduzir o sintoma na branch e cena indicadas | Se o diagnóstico falhar, conferir a versão, as entradas e os arquivos importados |
| Ajuste localizado | Corrigir uma causa e testar o caso afetado | Se afetar código compartilhado, cobrir os consumidores |
| Mecânica ou sala | Construir um trecho jogável com recursos existentes | Expandir depois de demonstrar o trecho e respeitar a aprovação combinada |
| Arte ou áudio | Comparar o material atual e o alvo com uma amostra | Escalar a produção após conferir a amostra no Godot |

- Escolha a especialidade pelo problema. Consulte o [índice](../README.md) e abra a próxima skill só se agregar uma decisão. Evite reler arquivos completos, despejar logs e repetir pesquisas da mesma versão.
- Trabalhe sozinho por padrão. Quando autorizado e útil, distribua partes independentes com arquivos, orçamento e critério de saída claros. Uma pessoa integra e valida. Não replique a investigação.
- Para geração paga, confira modelo, custo por tentativa, teto disponível e autorização de envio. Se o preço for desconhecido, diga isso antes de assumir gasto. Registre tentativas e distinga estimativa de cobrança confirmada. Interrompa a repetição quando o mesmo defeito persistir e investigue a causa.
- Prefira um recorte ou uma sequência curta para iterar. Exporte o pacote completo quando o resultado estiver estável e a entrega exigir. Se precisar repetir, reaproveite as etapas válidas do mesmo código.

## 3. Implemente e teste

Siga os padrões de GDScript da seção 2 de `CLAUDE.md`. Preserve o escopo e evite refatorações oportunistas. Use referências por caminho e deixe o Godot gerar os UIDs. Proteja o jogo atual enquanto experimenta.

Para uma iteração rápida, na raiz do repositório, execute apenas o caso pertinente. O script exige Godot 4.8 estável e projeto importado. Use `GODOT_BIN` para apontar ao binário se necessário.

```sh
python .agents/skills/myheroson-dev/scripts/check.py dash
```

- Mirante admite `base`, `movimento`, `dash`, `combo`, `rua` ou `mirante` para todos. Importe com `godot --headless --path labs/mirante/ZaneLab --import` ao preparar o projeto ou mudar recursos.
- Campanha aceita o nome de uma cena de teste, como `test_movement` ou `test_hero_attacks`. Importe o projeto antes da primeira execução.
- Para movimento, arte, áudio, combate ou fases, use o [roteiro de playtest](references/playtest.md). Compare o resultado com a versão de referência nas mesmas condições. Um teste sem renderização não confirma qualidade visual.

Antes da entrega de alterações jogáveis, rode os testes pertinentes do laboratório e os comandos do projeto. Se já executados na mesma revisão, aproveite os resultados.

```sh
godot --headless --path my-hero-son --import
godot --headless --path my-hero-son --quit-after 120
bash tools/run_tests.sh
```

O verificador devolve falha se o Godot registrar erros, mesmo quando as verificações passam. Consulte o log local indicado. A suíte antiga filtra a saída e pode omitir erros de encerramento. Corrija e repita os testes afetados. Em mudanças exclusivamente documentais ou de ferramentas, confira links, exemplos e funcionamento da ferramenta. Não atribua resultados de uma versão anterior à nova.

## 4. Entregue e preserve continuidade

Se outro assistente estiver trabalhando no repositório, confira o diff novamente antes do commit e inclua só as mudanças sob sua responsabilidade. Sincronize decisões duráveis com o documento correspondente e registre progresso do roteiro sem duplicar o histórico do Git. Entregue em linguagem comum o que mudou, como testar, evidência, limites, gastos externos e versão publicada quando houver. Em trabalho longo, deixe uma nota curta com objetivo, revisão, resultado e pendência concreta. Pare ao concluir o recorte solicitado.
