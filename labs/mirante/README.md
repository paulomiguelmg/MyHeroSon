# Mirante e Rua 01 · Miguel em 2,5D

![Miguel no primeiro corte com o sabre de energia](mirante.png)

O laboratório tem duas cenas jogáveis no Godot 4.8. Abra [ZaneLab/project.godot](ZaneLab/project.godot), pressione **F5** e use **Tab** para ir à rua. As duas cenas compartilham o mesmo Miguel e os mesmos controles. O protótipo é silencioso, com física própria e sem acesso aos saves da campanha.

| Tecla | Ação |
| --- | --- |
| A e D ou setas laterais | Correr |
| Ctrl e direção | Caminhar |
| Z, espaço ou seta para cima | Pular |
| X ou Shift | Dash terrestre ou aéreo. Cancela o combo. |
| J | Disparar. Segure para repetir. |
| K | Atacar. Toque três vezes no chão para encadear os golpes. No ar, use a estocada. |
| Tab | Alternar entre o Mirante e a rua, reiniciando a cena |
| V | Alternar entre câmera de ação, close e visão ampla |
| H | Mostrar ou esconder a interface |
| R | Reiniciar a cena atual |
| Esc | Sair |

## Mirante

Aproxime-se do drone e toque **K** três vezes, um toque a cada quarto de segundo. Cada golpe aceita um comando antecipado para o próximo. O corte descendente e o corte ascendente tiram um ponto cada. O remate por cima do ombro tira três. O drone tem três pontos e reaparece após a destruição. O contador registra acertos, inclusive do canhão. O indicador azul sob o nome mostra a recarga do dash.

Aperte **V** para ver a pega do sabre. A guarda e o pomo ficam junto à mão. Nos três golpes no chão, o rastro segue o arco da lâmina. Na estocada aérea, duas linhas convergem na ponta. Apenas a lâmina causa dano.

## Corrida e propulsão

Use **A** ou **D** para correr e **V** no Mirante para ver de perto. A cada apoio, o quadril absorve o peso e o peito se inclina logo depois. Quando o pé empurra o chão, o tronco volta a subir. Os ombros giram no sentido oposto ao quadril e o pescoço compensa parte da inclinação. O ciclo acompanha a distância percorrida.

O teste de movimento mede a transferência de peso, compara a inclinação no apoio e no voo e confere a oposição entre a mão e o pé da frente nas duas direções. Também verifica o deslizamento das botas no chão e os comprimentos dos ossos.

Segure uma direção e toque em **X** ou **Shift** para avançar. A direção escolhida no instante do toque vale para todo o impulso. Se mantiver a tecla lateral, Miguel sai do dash correndo. Com Ctrl, ele volta à caminhada. O dash no ar mantém a altura e só pode ser repetido após o pouso e a recarga. A física percorre 2,795 unidades em 13 passos a 60 Hz em terreno livre.

![Miguel em voo com os propulsores nas solas](propulsao.jpg)

## Rua 01

![Primeira tela da rua em 2,5D](rua.png)

Use **Tab** ou execute [rua.tscn](ZaneLab/rua.tscn) com **F6**. Salte a barreira, derrote o soldado e alcance a extremidade direita para ver “Rua livre”. A barra vermelha indica a vida do Miguel. O soldado tem cinco pontos de vida e sinaliza a investida com uma luz vermelha. Se a vida do Miguel acabar, a rua reinicia.

O trecho representa os primeiros 640 pixels de `room_city_01` em escala de 30 pixels por unidade. Miguel parte de X 72, a barreira cobre X 352–400 e a patrulha começa em X 560. A câmera acompanha o jogador. A vitrine, o carro, as luzes, a rua e o soldado são uma interpretação em 3D. O restante da fase, o giro aéreo e a conexão à campanha ficam fora deste protótipo.

## Produção

A [prancha de três poses](sources/Miguel-referencia.png) orienta o Miguel. Os [critérios visuais](sources/REFERENCIA.md) registram as decisões mais recentes. As [quatro vistas](sources/Miguel-vistas.png) geradas no Higgsfield serviram de base ao Tripo H3.1. O GLB já tem 21 ossos e 53.740 triângulos. As duas cenas reutilizam esse modelo e a pintura do horizonte.

- `ZaneLab/motion.gd` anima o corpo, incluindo apoio das botas, transferência de peso, passada, troca de direção, salto e dash.
- `ZaneLab/jatos.gd` calcula o ponto de exaustão de cada bota a partir da pose do tornozelo. `jatos.gdshader` desenha o núcleo e a cauda do jato.
- `ZaneLab/combo.gd` controla a sequência, a janela de comando, a pausa de impacto e os passos do ataque.
- `ZaneLab/gear.gd` prende o cabo na mão, estende a lâmina a partir do emissor e usa `rastro.gdshader` para desenhar o caminho do gume. A colisão mede a distância do alvo ao segmento da lâmina no plano de jogo.
- `ZaneLab/rua.gd`, `avenida.gd` e `patrulha.gd` implementam a tela, a cenografia e o soldado.
- `sources/sculpt.py` reconstrói os pesos da malha original do pacote de produção com Python e NumPy. Execute `python sculpt.py tripo.glb candidato.glb` somente para reconstruir o GLB.

## Verificação

Na pasta `labs/mirante`, com o Godot 4.8 no PATH, execute os testes.

```sh
godot --headless --path ZaneLab --import
godot --headless --path ZaneLab --fixed-fps 60 --script ../sources/verificar.gd
godot --headless --path ZaneLab --fixed-fps 60 --script ../sources/verificar_movimento.gd
godot --headless --path ZaneLab --fixed-fps 60 --script ../sources/verificar_combo.gd
godot --headless --path ZaneLab --fixed-fps 60 --script ../sources/verificar_rua.gd
godot --headless --path ZaneLab --fixed-fps 60 --script ../sources/verificar_dash.gd
```

Para inspecionar os movimentos com controles programados, execute uma demonstração por vez.

```sh
godot --path ZaneLab --fixed-fps 60 --script ../sources/percurso_sabre.gd
godot --path ZaneLab --fixed-fps 60 --script ../sources/percurso_sabre.gd -- esquerda sem_rastro
godot --path ZaneLab --fixed-fps 60 --script ../sources/percurso_corrida.gd
godot --path ZaneLab --fixed-fps 60 --script ../sources/percurso_dash.gd
godot --path ZaneLab --fixed-fps 60 -- treino close
godot --path ZaneLab --fixed-fps 60 res://rua.tscn -- percurso
godot --path ZaneLab --fixed-fps 60 -- demo
```

O percurso de corrida mostra a partida, a freada e a volta em close. O percurso de dash usa a câmera próxima e mostra os dois tipos de impulso nas duas direções. O treino mostra caminhada, corrida e dois combos em sentidos opostos. O percurso atravessa a barreira, testa os três golpes contra o soldado e chega ao fim da tela. A demonstração original exercita salto, dash, tiro, espada e câmera. O passo fixo serve para comparar movimentos e não mede desempenho em tempo real.
