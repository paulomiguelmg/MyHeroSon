# Torre Vértice · área da Girafa

Revisão da campanha 2D em 27/12/2026 na Dev. Base de comparação `45f6edc`. O nome Vértice e a fachada de hotel são propostas de direção visual. A organização do vilão ocupa o prédio. No alto, a Girafa guarda o heliponto.

## Arte em revisão

Paulo gostou da estética da torre, mas apontou a diferença de acabamento em relação ao cassino. A comparação das entradas a 1024 × 768 mostrou a fachada e o balcão do [Jungle Royale](JUNGLE_ROYALE.md#arte) com relevo, reflexos e sombras. No Saguão, os perfis dourados, a cabine e a bagagem têm superfícies planas. A cidade ainda usa `tower_far.png`. Os testes de percurso abaixo não encerram a revisão de arte.

**Proposta para a primeira amostra** — Comparar o Saguão com a Recepção e o Santuário no Godot, com Miguel Aurora na mesma escala. Manter a arquitetura vertical da torre e experimentar metal polido, vidro e pedra com luz quente. Avaliar no Tripo o conjunto de elevador e moldura, seguido pelo carrinho com malas. Separar as peças móveis na renderização para usar as colisões e os tempos já testados.

Para a vista, compor uma cidade tecnológica à noite em camadas. Perto da entrada, o jogador vê o complexo iluminado do cassino. Durante a subida, os prédios próximos saem do enquadramento mais rápido que o horizonte. Conferir no heliponto se a paisagem se mantém coerente e se a mira da Girafa continua visível. Avaliar a amostra antes de repetir os materiais pelos cinco setores.

## Percurso

As cinco salas têm 640 px de largura. A câmera acompanha a altura. Os números nas lajes e a vista da cidade orientam o jogador. Os setores preservam as entradas da campanha, as bandeiras e os faróis `shaft` e `roof`. Não houve mudança no combate do chefe, nas Formas ou no canhão.

| Setor | Subida jogável | Decisão e consequência | Recuperação |
| --- | ---: | --- | --- |
| Saguão · 01–07 | 1.152 px | Observar o trinco, recuar ou atravessar no dash. Saltar o carrinho ou atirar nas malas de longe. | A primeira viga aguenta 1,22 s. Um erro devolve Miguel ao andar de baixo. |
| Suítes · 08–14 | 1.536 px | Esperar a retração da serra antes de sair da laje. Um tiro nas malas também pode atingir a patrulha. | Apoios de 1 s. A viga reforçada com cura permite parar. |
| Poço · 15–21 | 1.248 px | Alternar as paredes, subir entre as serras e vencer a guarda da casa de máquinas. | Farol no fundo e três apoios fixos. O recuo da torreta não derruba mais pelo vão no topo. |
| Fachada · 22–29 | 1.472 px | Ganhar impulso nas rajadas contrárias, inverter o sentido e antecipar o disco da fachada. | Apoios de 0,90 s e dois descansos. A chapa lisa lateral guarda a cápsula opcional do Tigre. |
| Cúpula · 30–37 | 1.472 px | Combinar portas, explosões e serras em patamares de alturas diferentes. O teto baixo favorece o tiro no carrinho. | Apoios de 0,78 s. O farol no último patamar separa a subida da arena. |

As cabines abertas no Saguão, nas Suítes e na Cúpula sobem com Miguel sobre o piso físico. Ele pode sair durante o percurso. A cabine vazia retorna à base. Os elevadores entre setores fecham a grade, sobem ou descem com o herói e transferem a partida pela porta original. Entrar pela direita ou pela esquerda usa os mesmos controles da campanha.

- **56 apoios que cedem.** O prazo começa ao pousar. A trinca abre, saem partículas e a viga inclina. A colisão some na queda. O apoio se recompõe em 2,43 s, esperando se o corpo ocupar o vão. As vigas com reforço dourado e as lajes ficam firmes.
- **10 portas minadas.** O trinco sacode e solta faíscas durante 0,62 s. A explosão tira 3 PV. A moldura vazia fica segura até recarregar a sala.
- **9 bagageiros.** As malas trepidam 0,44 s antes de acelerar. Tiro, impacto ou fim de curso detonam a carga de 3 PV. A rota do carrinho continua no mesmo sentido depois de um salto.
- **16 serras.** O disco gira no trilho durante 0,54 s antes de avançar. Atinge uma vez por extensão, tira 2 PV e dá 1,38 s de descanso depois de recolher.

## Como reproduzir

Abra [o Saguão](../my-hero-son/levels/rooms/room_tower_01.tscn) com F6 no Godot 4.8 estável, Compatibility. Para assistir ao percurso com entradas simuladas, use [percurso_torre.tscn](../my-hero-son/tests/aurora/percurso_torre.tscn). Para reproduzir os tempos, rode na raiz a 60 Hz fixos.

```powershell
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_tower_area.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_tower_traps.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/aurora/percurso_torre.tscn
godot --headless --path my-hero-son --fixed-fps 60 --resolution 1024x768 res://tests/aurora/percurso_torre.tscn -- --ipad
```

- `test_tower_area` examina portas, apoios, ida e volta, checkpoints, vento, cápsula e arena. A parte geométrica desliga os ataques e o vento. As vigas e as cabines continuam funcionando.
- `test_tower_traps` isola os perigos na cena, incluindo pausa, dano, reposição de piso, volta da cabine, descida, recompensa por explodir as malas perto de um soldado e morte na porta da casa de máquinas.
- `percurso_torre` usa comandos, sem alterar a posição ou os PV durante o percurso. Mantém inimigos, vento e transições. Chega à apresentação da Girafa, sem medir a vitória.

## Registro de revisão

- Revisão jogável `7135eb9` na Dev. `bash tools/run_tests.sh` passou nas 52 cenas com 3.188 verificações no Godot 4.8. Os testes da torre somaram 174 verificações de percurso e estrutura e 28 de armadilhas e cabines. A travessia contínua é separada da suíte.
- Antes da mudança, o térreo media 1.440 × 368 px e a rota de geometria tinha 121 verificações. A primeira versão vertical somava 4.896 px de elevação e chegou à arena em 6.553 passos, com 8 PV. Paulo pediu cerca de 40% a mais, queda dos apoios e entrada nos elevadores.
- A segunda rota soma 6.880 px de elevação entre as entradas e as saídas, incluindo as três cabines internas. Não conta o curso visual durante a transição. Aumento de 40,5%. As duas proporções testadas deram 9.257 passos até a arena, 154,3 s, com oito impactos. Os PV por entrada foram 16, 14, 12, 6, 8 e 7. Um teste anterior apareceu com 5 PV porque a cura da fachada podia ficar abaixo da plataforma. Os apoios com cura agora são reforçados e os kits são colocados logo acima do piso.
- Conferir com Paulo a janela da última viga e o impacto de chegar à Girafa com a vida acumulada. A simulação 4∶3 no PC não mede desempenho no iPad físico. Nenhum crédito externo usado.

Edite a disposição em [build_tower_rooms.py](../tools/build_tower_rooms.py). `python tools/build_tower_rooms.py --ascii` mostra as lajes e apoios. Sem opções o gerador reescreve só as cinco salas. A cobertura requer `--arena` explícito. Confira o diff antes de salvar as cenas pelo editor.
