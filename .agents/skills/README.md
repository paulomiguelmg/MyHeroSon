# Skills do MyHeroSon

O [AGENTS.md](../../AGENTS.md) contém as regras comuns do projeto. A skill [myheroson-dev](myheroson-dev/SKILL.md) orienta o trabalho do pedido à entrega. Pode ser chamada com `$myheroson-dev`. Use o índice para selecionar a especialidade necessária.

| Trabalho | Referências técnicas |
| --- | --- |
| Projeto e código | [Godot](godot-core/SKILL.md), [GDScript](godot-gdscript/SKILL.md) |
| Campanha e laboratório | [2D](godot-2d/SKILL.md), [3D](godot-3d/SKILL.md) |
| Movimento e combate | [Animação](godot-animation/SKILL.md), [sensação dos controles](godot-game-feel/SKILL.md) |
| Controles e colisão | [Entradas](godot-input/SKILL.md), [física](godot-physics/SKILL.md) |
| Interface e som | [Menus](godot-ui/SKILL.md), [áudio](godot-audio/SKILL.md) |
| Verificação e distribuição | [Testes](godot-testing-debug/SKILL.md), [exportação](godot-export-platforms/SKILL.md) |

## Origem e seleção

- As 12 pastas `godot-*` são uma seleção de [Godot Agent Skills v2.0.0](https://github.com/EL4CTEO/godot-skills/tree/v2.0.0), com [licença MIT](LICENSE-godot-agent-skills).
- Para a skill própria, consultamos o [controle de escopo](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/v1.3.0/.claude/skills/scope-check/SKILL.md) e o [registro de playtest](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/v1.3.0/.claude/skills/playtest-report/SKILL.md) do Claude Code Game Studios. Adotamos a comparação entre intenção e resultado, com evidência reproduzível.
- A referência [Game Dev Agentic Skills](https://github.com/thedivergentai/Game-Dev-Agentic-Skills/blob/db004d74c40686ca2f7a35fe067b119a9cda593e/skills/godot-testing-patterns/SKILL.md) descreve testes por camada com GdUnit4. Aqui, o [verificador](myheroson-dev/scripts/check.py) usa as cenas e scripts que já existem.
