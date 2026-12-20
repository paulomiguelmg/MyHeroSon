---
name: myheroson-dev
description: Orienta o desenvolvimento do MyHeroSon em Godot. Use ao planejar, implementar, depurar, revisar ou testar Miguel, Formas, combate, movimento, salas, arte e áudio da campanha ou do Mirante. Também serve para controlar escopo, tokens e gerações nessas tarefas.
---

# Desenvolvimento do MyHeroSon

Leia as regras do [projeto](../../../AGENTS.md). Use o menor ciclo que consiga demonstrar o resultado.

## Ciclo de trabalho

1. Resuma em uma frase o efeito percebido, o que preservar e a prova de melhora. Registre a revisão, a cena, os comandos e o comportamento original uma vez. Separe decisões aprovadas de problemas abertos.
2. Abra só o roteiro pertinente. Para animação, postura, simetria e equipamento, siga [movimento](references/movimento.md). Para salas, áudio, combate e Formas, escolha a linha do [playtest](references/playtest.md). Consulte o [índice](../README.md) quando precisar de uma especialidade.
3. Reproduza o defeito. Isole uma causa por rodada em um trecho curto. Siga a seção 2 de `CLAUDE.md`. Proteja a versão jogável. Teste também os consumidores de código compartilhado.
4. Compare com o original sob as mesmas condições no Godot. Veja ou ouça o resultado. Registre em uma linha por rodada o sintoma, a hipótese, a evidência e a decisão. Se duas tentativas repetirem o defeito, mude o método de diagnóstico antes de gastar em outra variante. Mantenha a última versão boa se a candidata piorar.
5. Informe em português o que mudou, evidência, limites, como testar, gastos externos e commit publicado quando houver. Diferencie teste técnico, avaliação visual e aprovação de Paulo.

## Orçamento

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

Na entrega de alterações jogáveis da campanha, confirme a revisão final com os comandos abaixo. Para ferramentas ou documentos isolados, valide exemplos, links e comportamento da ferramenta.

```sh
godot --headless --path my-hero-son --import
godot --headless --path my-hero-son --quit-after 120
bash tools/run_tests.sh
```
