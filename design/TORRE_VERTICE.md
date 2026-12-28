# Torre Vértice · área da Girafa

Revisão da campanha 2D em 27/12/2026 na Dev. Base de comparação `45f6edc`. O nome Vértice e a fachada de hotel são propostas de direção visual. A organização do vilão ocupa o prédio. No alto, a Girafa guarda o heliponto.

## Arte da torre

**Aprovado por Paulo na prévia 3** — Manter a recepção azul do hotel com o V em latão, a luminária e o terminal de check-in. A referência no jogo é o Saguão de `b8feb29`. Para futuras salas, preservar a qualidade dos materiais e desenhar os móveis de acordo com o uso e a identidade do ambiente.

Na revisão `7135eb9`, o percurso já funcionava, mas os perfis, a cabine e as malas pareciam planos em comparação ao [Jungle Royale](JUNGLE_ROYALE.md#arte). A primeira prévia no Godot comparou a Recepção, o Santuário e o Saguão a 1024 × 768. Paulo gostou do novo acabamento e apontou que o balcão do cassino havia sido repetido no hotel. Cada ambiente precisa de peças próprias, com o mesmo cuidado nos reflexos, no relevo e na luz de contato.

- **Hotel Vértice.** O Tripo Studio gerou seis modelos de texto em HD v3.5 com materiais PBR. O Blender produziu as vistas ortográficas transparentes do portal, porta minada, carrinho, serra, viga e recepção do hotel. A campanha carrega apenas os [sprites finais](../my-hero-son/assets/sprites/vertice). O balcão verde permanece no cassino.
- **Movimento.** O vidro, a estrutura e as peças móveis têm desenhos separados. As folhas da porta vibram antes da explosão. As rodas acompanham o deslocamento das malas e o centro do disco acompanha o alcance da armadilha. A cabine cobre o eixo nos dois sentidos. A colisão das lajes continua no mapa original.
- **Vista.** A pintura noturna do Higgsfield mede 2336 × 1752. [A câmera](../my-hero-son/levels/props/tower/city.gd) move e aproxima uma única pintura ao longo dos cinco setores. Vidros, colunas, cabos e plataformas se movem em relação à cidade. A cúpula iluminada fica para trás e a lua aparece na cobertura.
- **Créditos.** Seis gerações no Tripo com referência de 30 créditos por modelo e uma imagem no Higgsfield com estimativa de 0,75 crédito. Os serviços têm saldos distintos. O débito final não foi confirmado. Foram usadas descrições em texto, sem envio dos arquivos do jogo.

### Heliponto

O topo usa o azul esmaltado do Saguão, vidro fumê, luz fria de pouso e o V em latão nas duas casas de acesso. A pista em perspectiva fica atrás da luta. O dirigível do hotel atravessa a vista da cidade e continua voando quando o teto cai. A baliza acompanha a inclinação da antena. O helicóptero antigo ficou fora da cena para deixar os apoios visíveis. Esta direção está em avaliação.

- A [campanha](../my-hero-son/levels/rooms/room_boss_giraffe.tscn) e a [prévia jogável](../my-hero-son/tests/girafa_vertice/duelo.tscn) usam o mesmo cenário. Só a prévia traz a Girafa articulada, os reforços em V feitos com a viga do Tripo, as granadas e a queda. As luzes de pouso são ambientais e independentes dos ataques.
- O piso começa em y = 248. As duas torres começam em x = 16 e 640, com topo em y = 120. O teste de área compara a arte das cinco plataformas com as colisões de `Layout` e `Steps`. Os tirantes nascem sob os degraus e encurtam junto com os pistões quando a viga quebra.
- O [modelo da cobertura](../reference/bosses/giraffe/vertice/heliponto.py) gera 13 peças transparentes no Blender 5.2 com Cycles. O jogo usa os [PNGs](../my-hero-son/assets/sprites/vertice/cobertura) a ¼ do tamanho, exceto a pista a ⅓ e o dirigível mais distante. Não houve novo gasto no Tripo nem no Higgsfield.

Para rever os renders sem substituir os arquivos do jogo, rode na raiz do repositório e compare a saída antes de importar.

```powershell
blender -b --factory-startup --python-exit-code 1 --python reference/bosses/giraffe/vertice/heliponto.py -- build/heliponto
```

## Próxima revisão da Girafa · andar em chamas

Ideia de Paulo para a fase, ainda sem andar definido. Um incêndio bloqueia a passagem interna de um dos andares. Miguel precisa sair do prédio e atravessar a fachada andando de lado, rente à parede, até conseguir voltar para dentro depois do trecho em chamas.

Na revisão, estudar como mostrar o apoio dos pés, o contato das mãos e a altura da queda durante a travessia lateral. A fumaça e as chamas precisam explicar o desvio e deixar visível o ponto de reentrada. Avaliar a ligação com a Fachada sem substituir a escalada já existente.

## Percurso

As cinco salas têm 640 px de largura. A câmera acompanha a altura. Os números nas lajes e a vista da cidade orientam o jogador. Os setores preservam as entradas da campanha, as bandeiras e os faróis `shaft` e `roof`. Não houve mudança no combate do chefe, nas Formas ou no canhão.

| Setor | Subida jogável | Decisão e consequência | Recuperação |
| --- | ---: | --- | --- |
| Saguão · 01–07 | 1.152 px | Puxar a embreagem com as garras. Depois, observar o trinco, recuar ou atravessar no dash. Saltar o carrinho ou atirar nas malas de longe. | Soltar cedo devolve Miguel ao piso seguro. A primeira viga aguenta 1,22 s. |
| Suítes · 08–14 | 1.536 px | Esperar a retração da serra antes de sair da laje. Um tiro nas malas também pode atingir a patrulha. | Apoios de 1 s. A viga reforçada com cura permite parar. |
| Poço · 15–21 | 1.248 px | Alternar as paredes ou entrar pela chapa do Tigre. A abertura baixa fica junto da primeira serra. A alta desemboca acima dela. | Farol no fundo, apoio de 1,05 s na saída baixa e três descansos fixos. O recuo da torreta não derruba mais pelo vão no topo. |
| Fachada · 22–29 | 1.472 px | Ganhar impulso nas rajadas contrárias, inverter o sentido e antecipar o disco da fachada. | Apoios de 0,90 s e dois descansos. A chapa lisa lateral guarda a cápsula opcional do Tigre. |
| Cúpula · 30–37 | 1.472 px | Combinar portas, explosões e serras em patamares de alturas diferentes. O teto baixo favorece o tiro no carrinho. | Apoios de 0,78 s. O farol no último patamar separa a subida da arena. |

As cabines abertas no Saguão, nas Suítes e na Cúpula sobem com Miguel sobre o piso físico. Ele pode sair durante o percurso. A cabine vazia retorna à base. Os elevadores entre setores fecham a grade, sobem ou descem com o herói e transferem a partida pela porta original. Entrar pela direita ou pela esquerda usa os mesmos controles da campanha.

- **56 apoios que cedem.** O prazo começa ao pousar. A trinca abre, saem partículas e a viga inclina. A colisão some na queda. O apoio se recompõe em 2,43 s, esperando se o corpo ocupar o vão. As vigas com reforço dourado e as lajes ficam firmes.
- **10 portas minadas.** O trinco sacode e solta faíscas durante 0,62 s. A explosão tira 3 PV. A moldura vazia fica segura até recarregar a sala.
- **9 bagageiros.** As malas trepidam 0,44 s antes de acelerar. Tiro, impacto ou fim de curso detonam a carga de 3 PV. A rota do carrinho continua no mesmo sentido depois de um salto.
- **16 serras.** O disco gira no trilho durante 0,54 s antes de avançar. Atinge uma vez por extensão, tira 2 PV e dá 1,38 s de descanso depois de recolher.

## Câmera da subida e do duelo

**Aprovado por Paulo** — Enquadrar o heliponto inteiro durante a luta. Com a câmera anterior de 640 px, Miguel junto a uma parede deixava a Girafa fora do quadro no poleiro oposto. Deslocar o centro não resolve a distância entre os dois extremos. A [câmera de arena](../my-hero-son/levels/full_width_arena.gd) mantém 768 px de largura até a saída, com zoom constante de 5/6. As barras ficam no topo, longe da mira. O modo tablet reserva espaço sob os pés para os controles. O periscópio considera o zoom ao limitar o deslocamento. As dimensões das colisões, os poleiros e as janelas de ataque foram preservados.

No [poço](../my-hero-son/levels/props/tower/shaft.gd), as três serras começavam a girar a −8, −30 e −34 px do topo na subida 16∶9. O ajuste local de altura e atraso da câmera passou a mostrar os centros a 46, 50 e 46 px. Na simulação 4∶3, a 144, 126 e 122 px. O teste de percurso verifica a primeira rotação de cada uma. Uma queda intencional desde y ≈ 656 até o piso y = 1408 manteve os pés pelo menos 64 px acima da borda inferior em 16∶9.

As duas travessias com comandos chegaram à luta no passo 9.257, com 7 PV e oito impactos. O poço concentrou a maior perda de vida, de 12 para 6 PV. Na Fachada, a espera pela serra consumiu mais de 90% do tempo das vigas Deck86 e Deck54 nessa rota. Preservar a dificuldade até uma avaliação manual desses pontos.

## Como reproduzir

Para jogar com o Tigre já adquirido, abra [piloto_vertice.tscn](../my-hero-son/tests/aurora/piloto_vertice.tscn) com F6. O atalho usa um perfil separado. Encoste no vidro com a Forma Tigre e segure Especial e Cima por 96 px de escalada. A roda libera a passagem e a cabine. O salto da Girafa sozinho não move o cabo. A abertura persiste na campanha. Entrar diretamente na sala pelo editor ou chegar sem a Forma usa a passagem de manutenção e não concede o Tigre.

Abra [o Saguão](../my-hero-son/levels/rooms/room_tower_01.tscn) com F6 no Godot 4.8 estável, Compatibility. Para assistir ao percurso com entradas simuladas, use [percurso_torre.tscn](../my-hero-son/tests/aurora/percurso_torre.tscn). Para reproduzir os tempos, rode na raiz a 60 Hz fixos.

```powershell
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_tower_area.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_tower_traps.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_boss_giraffe.tscn
godot --headless --path my-hero-son --fixed-fps 60 --resolution 1024x768 res://tests/test_boss_giraffe.tscn -- --ipad
godot --headless --path my-hero-son --fixed-fps 60 res://tests/aurora/percurso_torre.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/aurora/percurso_torre.tscn -- --com-tigre
godot --headless --path my-hero-son --fixed-fps 60 --resolution 1024x768 res://tests/aurora/percurso_torre.tscn -- --ipad
```

- Abra a [luta](../my-hero-son/levels/rooms/room_boss_giraffe.tscn) com F6. Confira os dois poleiros a partir do lado oposto, do início da mira até o disparo. Depois da vitória, as duas saídas devem continuar à vista. O teste `test_boss_giraffe` cobre esses enquadramentos.
- `test_tower_area` examina portas, apoios, ida e volta, checkpoints, vento, cápsula e arena. A parte geométrica desliga os ataques e o vento. As vigas e as cabines continuam funcionando.
- `test_tower_traps` isola os perigos na cena, incluindo pausa, dano, reposição de piso, volta da cabine, descida, recompensa por explodir as malas perto de um soldado e morte na porta da casa de máquinas.
- `percurso_torre` usa comandos, sem alterar a posição ou os PV durante o percurso. Mantém inimigos, vento e transições. Chega à apresentação da Girafa, sem medir a vitória.

## Registro de revisão

- Na revisão de arte do Vértice, 52 cenas passaram com 3.194 verificações. Seis verificações novas cobrem a sequência da paisagem e a altura dos setores. Depois de trocar o balcão, os testes da torre passaram de novo com 180 verificações na área e 28 nas armadilhas. A revisão visual incluiu a entrada, a explosão da bagagem, o disco estendido, o elevador entre lajes, o embarque e a mira vermelha contra o céu. Com Miguel longe do poleiro direito, a Girafa pode ficar fora do quadro enquanto a linha de mira continua visível. A câmera de combate não mudou.
- Revisão jogável `7135eb9` na Dev. `bash tools/run_tests.sh` passou nas 52 cenas com 3.188 verificações no Godot 4.8. Os testes da torre somaram 174 verificações de percurso e estrutura e 28 de armadilhas e cabines. A travessia contínua é separada da suíte.
- Antes da mudança, o térreo media 1.440 × 368 px e a rota de geometria tinha 121 verificações. A primeira versão vertical somava 4.896 px de elevação e chegou à arena em 6.553 passos, com 8 PV. Paulo pediu cerca de 40% a mais, queda dos apoios e entrada nos elevadores.
- A segunda rota soma 6.880 px de elevação entre as entradas e as saídas, incluindo as três cabines internas. Não conta o curso visual durante a transição. Aumento de 40,5%. As duas proporções testadas deram 9.257 passos até a arena, 154,3 s, com oito impactos. Os PV por entrada foram 16, 14, 12, 6, 8 e 7. Um teste anterior apareceu com 5 PV porque a cura da fachada podia ficar abaixo da plataforma. Os apoios com cura agora são reforçados e os kits são colocados logo acima do piso.
- Conferir com Paulo a janela da última viga e o impacto de chegar à Girafa com a vida acumulada. A simulação 4∶3 no PC não mede desempenho no iPad físico. Nenhum crédito externo usado.

Edite a disposição em [build_tower_rooms.py](../tools/build_tower_rooms.py). `python tools/build_tower_rooms.py --ascii` mostra as lajes e apoios. Sem opções o gerador reescreve só as cinco salas. A cobertura requer `--arena` explícito. Confira o diff antes de salvar as cenas pelo editor.
