# Skills do MyHeroSon 2.0

Comece pela [skill do projeto](myheroson-dev/SKILL.md) e consulte as especialidades abaixo conforme a tarefa.
O Codex encontra estas skills no checkout do projeto. A seleção inclui Godot, GDScript, 2D, animação, áudio, física, menus, controles, sensação de jogo, testes e exportação.

Siga as decisões de `CLAUDE.md`, `design/GAME_BRIEF.md` e `ROADMAP.md` para o MyHeroSon. Use Godot 4.8 estável, GDScript e Compatibility. Aplique os [testes do alvo](myheroson-dev/SKILL.md#testes). Para arte, animação e áudio, também confira o resultado em execução no jogo.

| Especialidades instaladas | Aplicação no projeto |
| --- | --- |
| [Núcleo](godot-core/SKILL.md), [GDScript](godot-gdscript/SKILL.md), [depuração](godot-testing-debug/SKILL.md) | [Integridade, desempenho, shaders e saves](myheroson-dev/references/integracao.md) |
| [2D](godot-2d/SKILL.md), [física](godot-physics/SKILL.md) | [Ritmo, alcance e câmera](myheroson-dev/references/percurso.md) |
| [Animação](godot-animation/SKILL.md), [áudio](godot-audio/SKILL.md), [sensação de jogo](godot-game-feel/SKILL.md) | [IA e impacto](myheroson-dev/references/combate.md), [acervo visual](myheroson-dev/references/acervo.md) |
| [Interface](godot-ui/SKILL.md), [controles](godot-input/SKILL.md), [exportação](godot-export-platforms/SKILL.md) | [HUD e tablet](myheroson-dev/references/integracao.md#hud-e-salvamento) |

## Origem

Os roteiros locais adaptam práticas de [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/38c0e8316cb056e2c7ffd7e7a7c0422c254a495f), revisão `38c0e8316cb056e2c7ffd7e7a7c0422c254a495f`. O diretório [gamedev](myheroson-dev/scripts/gamedev) contém os scripts de inspeção de imagens, prancha, saltos e integridade, com [licença Apache 2.0](myheroson-dev/scripts/gamedev/LICENSE) e [NOTICE](myheroson-dev/scripts/gamedev/NOTICE). Alterações locais protegem a prancha contra sobrescrita e detectam imagens invisíveis. As quatro especialidades de nomes coincidentes mantêm a entrada local e os acréscimos MyHeroSon. Conserve as licenças e revise as diferenças antes de atualizar.

As pastas `godot-*` vieram do [Godot Agent Skills v2.0.0](https://github.com/EL4CTEO/godot-skills/tree/v2.0.0), com a [licença MIT](LICENSE-godot-agent-skills). Os pacotes [Game Dev Agentic Skills](https://github.com/thedivergentai/Game-Dev-Agentic-Skills/tree/db004d74c40686ca2f7a35fe067b119a9cda593e) e [Claude Code Game Studios v1.3.0](https://github.com/Donchitos/Claude-Code-Game-Studios/tree/v1.3.0) podem servir de consulta para planejamento e playtests.
