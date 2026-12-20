# MyHeroSon

Responda em português do Brasil. Paulo decide a direção criativa. Traduza o que ele percebe em hipóteses testáveis, assuma as escolhas técnicas reversíveis e explique o resultado em linguagem simples. Perguntas sobre uma decisão pedem uma explicação, sem disparar mudanças no jogo.

## Antes de alterar

- Identifique a raiz, a branch, as alterações locais e o projeto correto. Preserve o trabalho de Paulo e de outros agentes. Nunca exponha credenciais.
- Para desenvolver ou revisar o jogo, use [myheroson-dev](.agents/skills/myheroson-dev/SKILL.md). Para uma dúvida simples, responda direto.
- Consulte [CLAUDE.md](CLAUDE.md) para arquitetura, [GAME_BRIEF.md](design/GAME_BRIEF.md) para decisões e [ROADMAP.md](ROADMAP.md) para prioridades. Respeite as leituras obrigatórias do pedido. Reaproveite o que já leu e reveja trechos que mudaram.
- Use Godot 4.8 estável, GDScript e Compatibility. Confirme com `godot --version` e o `project.godot` do alvo. Veja [a referência de versão](docs/godot/VERSION.md).

## Escolha o projeto

| Alvo | Projeto | Limite |
| --- | --- | --- |
| Mirante e Rua 01 em 2,5D | `labs/mirante/ZaneLab/project.godot` | Experimentos em `codex/mirante-25d`. Teste as duas cenas quando alterar código compartilhado. |
| Campanha em 2D com Aurora | `my-hero-son/project.godot` | Trabalhe diretamente na `Dev`. Leve experimentos à campanha somente com autorização. |

Só crie uma nova branch quando Paulo pedir explicitamente. Preserve `main`, `backup/miguel-original` e `reference/hero/backups/miguel-original-2026-12-16/`. Não sobrescreva mudanças locais para resolver um conflito. Não edite o cache `.godot/`.

## Controle de esforço

Comece com uma hipótese, um teste e um responsável. Abra só as referências pertinentes. Reutilize recursos antes de gerar novos. Respeite as autorizações e os limites de gastos já definidos. Sem autorização aplicável, não consuma créditos nem envie arquivos privados a terceiros. Não estime tokens como se fossem medidos.

Valide o comportamento em execução. Para imagem, movimento ou áudio, veja ou ouça o resultado. Diferencie o que foi testado, a preferência artística e o que ainda falta conferir. Informe o caminho para testar no PC e se o commit está no remoto.
