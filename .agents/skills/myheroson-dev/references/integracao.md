# Integração e diagnóstico

## Recursos, código e testes

Use a raiz do repositório e Python 3.10 ou superior. Com `GODOT_BIN` apontando para o executável 4.8 estável, rode somente os casos relevantes. Para os scripts genéricos de [godot-core](../../godot-core/SKILL.md) a variável é `GODOT_EXE`. A campanha tem testes próprios, sem dependência de GdUnit.

```sh
python .agents/skills/myheroson-dev/scripts/gamedev/check_godot_project.py my-hero-son --json
python .agents/skills/myheroson-dev/scripts/check.py aurora
```

Depois de mover ou gerar recursos, examine os caminhos quebrados, os UIDs e a capitalização dos nomes. UID válido com caminho antigo pode emitir aviso. Confira a origem no Godot antes de corrigir. Preserve arquivos auxiliares e compare o diff do gerador com as cenas. Para o Mirante aponte o verificador para `labs/mirante/ZaneLab` na branch apropriada. Não misture os dois projetos.

Para [GDScript](../../godot-gdscript/SKILL.md), confira a ordem de inicialização, tipagem ao sair de Variant e a vida de objetos após sinais ou esperas. Teste trocar de sala durante a espera. No teste sem janela, confira o código de saída, marcador de conclusão e erros no log. Um processo interrompido ou sem asserções deixa a validação inconclusiva. Execute a suíte da campanha em alterações jogáveis conforme a skill principal.

## Desempenho e shaders

- Fixe cena, câmera, comando, aparelho, resolução e duração. Separe carregamento a frio de travessia aquecida. Para 60 FPS o orçamento é 16,67 ms por quadro. Compare mediana, percentil 95 e piores travamentos, juntamente com o número de quadros medidos. A duração de uma gravação com passo fixo não mede o desempenho em tempo real.
- Compare o mesmo trecho com um único efeito desativado numa cópia. Se o custo variar com resolução ou transparências, examine preenchimento, camadas e passes. Se acompanhar entidades, examine scripts, física e alocações. Confira memória e carregamento dos atlas antes de reduzir a qualidade. Verifique também o retorno da sala para detectar crescimento acumulado.
- Para shader 2D use a configuração Compatibility do projeto. Confira material compartilhado, cor, UV, espaço de coordenadas e alfa nas bordas. Compare parado, em movimento e com duas instâncias diferentes. Confira o log do renderizador real e uma captura na resolução de entrega. O modo sem janela não comprova renderização.
- Repita o cenário de referência após a alteração, quantifique o ganho e confira se Miguel, alvos e sinais mantêm legibilidade. Declare o que depende de dispositivo físico.

## HUD e salvamento

- Com [godot-ui](../../godot-ui/SKILL.md) e [godot-input](../../godot-input/SKILL.md), respeite a área lógica e a adaptação de [tablet](../../../../my-hero-son/ui/tablet_layout.gd). Confira margens, textos longos, origem do foco, volta ao menu, pausa, retomada e comandos simultâneos. Compare em 1280 × 720 e 1024 × 768 com `-- --ipad`. Use `test_menus` e `test_touch_controls`. Diferencie a simulação do teste no Xogot.
- Para progresso, consulte [GameState](../../../../my-hero-son/autoload/game_state.gd). Isole `save_path` antes de qualquer gravação ou exclusão. Use cópias descartáveis para versão anterior, atual, futura e truncada. Verifique que falhas mantêm a sessão e a última gravação válida. Compare Formas, cápsulas, resgates e farol após salvar, reiniciar e voltar. Ao mudar o formato, teste migrações encadeadas e gravação interrompida com arquivo temporário no mesmo volume. Não sobrescreva o save real para testar.
