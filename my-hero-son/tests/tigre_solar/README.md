# Tigre Solar na Avenida das Torres

No Godot 4.8, abra `res://tests/tigre_solar/avenida.tscn` e pressione **F6**.
A cena herda a Avenida da campanha. As saídas ficam fechadas e a primeira
torre vigia só até x = 315 para deixar o ponto de partida livre.

- Use **A/D** ou as setas. Avance um passo e toque **K** quando o Vigia
  se abaixar para atacar. De longe a garra passa no vazio. Se demorar,
  o soco dele pode interromper a entrada.
- No chão, um toque combina um corte diagonal desde o ombro (2 de dano)
  e a descida das duas garras (4). O teste reproduz a entrada a 68 unidades
  do Vigia nos dois sentidos.
- **T** alterna entre o Solar e o Tigre da campanha quando Miguel está no
  chão e fora do ataque. **R** reinicia a sala.

## Referência visual

Compare os dois Tigres na posição inicial com a janela em 1280 × 720.
Na primeira versão o Solar parecia magro e o capacete pequeno. Na versão
aprovada ele mede cerca de 126 pixels em guarda, contra 122 do Tigre
original e 116 do Vigia. Confira também se as solas continuam no chão,
se o capacete deixa as garras visíveis e se as duas mãos descem juntas.

A folha transparente `solar.png` traz 100 quadros de 256 × 176 renderizados
a partir do modelo 3D do Miguel. A guarda, a corrida e os dois ataques no
chão têm animação própria. Pulo, queda, dash, dano e deslizamento na parede
usam poses provisórias. O ataque no ar reaproveita a diagonal.

Para repetir o teste automático a partir da raiz do repositório, execute
`godot --headless --path my-hero-son res://tests/test_tigre_solar.tscn`.
