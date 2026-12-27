# Combate, comportamento e impacto

Parta do [playtest](playtest.md) e dos estados existentes. Para o herói use também a [revisão de movimento](movimento.md). Consulte [animação](../../godot-animation/SKILL.md), [sensação de jogo](../../godot-game-feel/SKILL.md) ou [áudio](../../godot-audio/SKILL.md) conforme o sintoma.

## Decisão do inimigo

1. Registre o que ele percebe e quando. Distância, direção, chão, linha de visão, vida e recargas devem explicar a ação. Separe percepção, escolha, movimento e execução. Identifique onde a decisão fica travada até o fim do golpe.
2. Para poucas transições, mantenha a máquina de estados. Compartilhe interrupções comuns como morte e atordoamento. Avalie árvore de comportamento só quando houver prioridades que os estados não expressem com clareza. Se várias ações válidas competirem, pontue somente as disponíveis e registre o motivo da escolha. Use uma margem de troca ou um compromisso mínimo para evitar indecisão.
3. Para cada ação anote entrada, preparação, janela ativa, recuperação, cancelamento e recarga. Ao sair, desligue hitbox, timers, avisos, sons contínuos e reservas do grupo. Após `await`, confirme que o alvo ainda existe e que a ação e a sala continuam atuais. Interrompa o teste no quadro anterior à ativação e durante o golpe.
4. Teste parado, aproximando, fugindo e oscilando no limite. Para grupos, verifique quem pode atacar ao mesmo tempo e se existe rota de defesa. Fixe a semente para reproduzir a falha e repita com outra. Teste cada instância. O segundo crupiê também precisa resolver a Dama de Copas nas condições previstas. Injete a condição apenas no teste e volte a conferir a escolha normal.

## Como separar pose, contato e efeito

Monte uma linha do tempo por ação com início, compromisso, primeiro contato, dano, liberação e retorno. Anote os quadros no vídeo e o passo de física. Uma propriedade deve ter um controlador ativo por vez. Procure conflitos entre animação, Tween, script e nó pai. O estado real deve orientar a pose. Verifique clipes em loop e cancelamentos sem depender apenas de um sinal de término.

- Compare o ataque sem efeitos em cópia de teste. Se o arco, a pega ou a transferência de peso estiverem errados, corrija a causa antes do polimento. A katana exige conferência do fio, da orientação do pulso e do contato das duas mãos no terceiro golpe.
- Compare golpe leve, golpe forte e finalização lado a lado. Escolha o que deve crescer entre eles, como deslocamento corporal, duração da pausa de impacto, tamanho do rastro ou resposta do alvo. Preserve a leitura da próxima ameaça. Use o canhão aprovado como referência e mantenha seus parâmetros salvo pedido específico.
- Separe antecipação, disparo, contato e recuperação. Um erro no vazio pode soar como corte, mas não deve produzir o impacto de acerto. Acione a resposta pelo evento confirmado. Em golpes múltiplos, conte os impactos previstos por alvo e evite somar congelamento ou tremor a cada quadro.
- Confira o barramento real, volume, sobreposição e posição do som. Escute um golpe isolado, uma sequência com música, pausa, cancelamento e troca de sala. Confira se a pausa de impacto termina e se a mixagem volta ao estado correto.

Use [check.py](../scripts/check.py) com `transicoes`, `test_hero_attacks`, `test_aurora_fire`, `test_audio`, `test_jungle_royale` ou o teste do chefe afetado. Compare também em velocidade normal. Um log de dano correto não comprova a pegada da espada.
