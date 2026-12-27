# Percurso, ritmo e câmera

Use com o [playtest das salas](playtest.md), [godot-2d](../../godot-2d/SKILL.md) e, para colisões, [godot-physics](../../godot-physics/SKILL.md). Na campanha, parta do mapa e do gerador existentes. Para a [Torre Vértice](../../../../design/TORRE_VERTICE.md), edite o gerador e confira o diff das cenas. Preserve mudanças manuais.

## O que torna a passagem difícil

- Registre por trecho a decisão, a novidade, o instante do primeiro sinal, o último comando que ainda funciona, os PV antes e depois, a saída e o custo de errar. Separe o plano de intensidade do que o teste mediu.
- Desenhe o caminho obrigatório com a Forma disponível na primeira visita e separe os desvios que exigem poderes. Verifique volta, atalhos, retorno do checkpoint e a consequência de chegar sem recursos ao chefe.
- Ensine uma ação em condição legível, repita com uma mudança, combine com outra ameaça e ofereça espaço para recuperar o controle. Procure repetições sem decisão, picos consecutivos e longos períodos sem agir. Um elevador pode ser descanso ou risco. Confira se o jogador realmente tem esse intervalo.
- Se a dificuldade for intencional, preserve a pressão. Por exemplo, na Fachada compare o tempo disponível para sair da viga sob vento com o tempo necessário para corrigir a aterrissagem. Registre o primeiro salto inviável antes de ajustar toda a sequência. Respeite os indícios naturais e os ataques de surpresa aprovados.

## Saltos e colisões

A partir da raiz, para uma hipótese de 3,5 blocos de 16 px com ápice em 0,35 s a 60 Hz, use

```sh
python .agents/skills/myheroson-dev/scripts/gamedev/jump_tuner.py --height 3.5 --apex-time 0.35 --tile 16 --tick 60 --json
```

Troque pelos alvos da tarefa. Para comparar um salto registrado, acrescente `--log salto.csv`, com colunas `t,y` em segundos e pixels, uma linha por passo desde a impulsão. Y positivo para baixo. O limite padrão de 5% compara o ápice com a hipótese. A ferramenta usa gravidades constantes por fase. Miguel tem gravidade variável no ápice, corte ao soltar o botão, buffer e tolerância de borda. Use o resultado para levantar hipóteses, sem recalibrar o Player por ele.

Teste toques curtos e longos, com e sem corrida, dos dois lados. Meça o centro dos pés, a largura realmente utilizável e a folga no pouso. Em plataforma móvel anote também a posição relativa. Registre camada, máscara e sentido da colisão. Teste a subida por baixo, o pouso, a saída lateral e a reposição com o jogador no vão. Em contatos de área, aguarde o passo de física antes de consultar a sobreposição. Isole vento e inimigos só para diagnosticar. Repita com tudo ligado.

## Enquadramento

Compare o mesmo comando em 16∶9 e 4∶3, incluindo os controles virtuais. Marque o primeiro quadro em que a ameaça aparece e o último em que é possível reagir. Compare pés, próxima plataforma, origem do golpe e área coberta pela interface. Para um salto de câmera, inspecione troca de sala, teleporte, morte e reentrada. Para atraso, compare a mesma trajetória a duas taxas de renderização mantendo o passo físico.

Na Girafa, Paulo aprovou [a arena inteira com zoom fixo](../../../../design/TORRE_VERTICE.md#câmera-da-subida-e-do-duelo). Examine os dois poleiros com Miguel no extremo oposto, a origem do laser, a janela de esquiva e as duas saídas após a vitória. No poço, confira desde o início do giro da serra e durante uma queda. Para outras arenas, teste primeiro um deslocamento limitado. Se precisar incluir dois alvos, enquadre as silhuetas com margem, respeite a escala do herói, os limites da arena e o HUD. Compare perto e longe para evitar zoom oscilante.

Testes úteis pelo [verificador](../scripts/check.py) incluem `test_movement`, `test_tower_area`, `test_tower_traps` e `test_boss_giraffe`. Para medir a subida completa, use a cena `res://tests/aurora/percurso_torre.tscn` conforme o plano da torre. Uma travessia automática demonstra viabilidade. A percepção de dificuldade continua dependendo de quem joga.
