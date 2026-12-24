# Tigre Solar na Avenida das Torres

No Godot 4.8, abra `res://tests/tigre_solar/avenida.tscn` e pressione **F6**.
O ensaio carrega a mesma Forma Tigre Solar da campanha. As saídas ficam
fechadas. A arte e o canhão ficam em `entities/player/tigre_solar/`.
Na Avenida da campanha, use **C** a partir da Forma Base. Nas arenas com
bloqueio, o chefe Tigre continua liberando a transformação ao ser derrotado.
O identificador `tiger` mantém os desbloqueios dos saves anteriores.
A comparação por teclas e a parede de treino são exclusivas do ensaio.
As duas primeiras torres deixam livre o espaço entre
x = 315 e x = 592. Miguel começa em x = 376, fora do alcance do Vigia
(x = 464). Há espaço atrás dele para sentir o recuo do canhão.

## Canhão de ombro

- Use **1** para a posição A, rente à ombreira, ou **2** para a posição B,
  elevada sobre o capacete. A sala começa em A. A troca abre o canhão por
  um segundo sem disparar. Faça a comparação fora do ataque e da carga.
- Toque **J** parado. O canhão gira e lança uma garra de energia quando
  termina de alinhar o cano. Segurar e soltar a partir de 0,5 s produz
  o tiro médio. Os dois tiros causam 1 e 2 de dano, respectivamente.
- Segure **J** por **3 s** até o anel claro aparecer na boca do canhão.
  Miguel pode andar e pular durante toda a carga. Um golpe inimigo a interrompe.
- No chão, solte **J** com o anel aceso. Miguel apoia as palmas em 0,10 s,
  firma as garras e dispara o Rugido Solar no oitavo quadro de física (60 Hz).
  O X atravessa inimigos e causa 9 de dano. O recuo arrasta Miguel por
  cerca de 28 unidades em piso livre.
- Para o Rugido no ar, carregue **J**, segure **Z** para pular e solte **J**
  no alto. O tiro sai sem a pose de apoio. No salto vertical em espaço livre,
  o impulso horizontal dura 0,18 s e recua 24, 42 ou 72 unidades conforme
  a carga. O pouso e as paredes interrompem o recuo. A posição inicial
  fica perto da torre, que limita a distância do tiro mais forte.
- **R** reinicia a sala. **T** alterna entre o Solar e o Tigre anterior
  em pé e fora do ataque.

## Garras

Use **A/D** ou as setas. Avance um passo e toque **K** quando o Vigia se
abaixar para atacar. De longe a garra passa no vazio. Se demorar, o soco
dele pode interromper a entrada. No chão, um toque combina o corte diagonal
desde o ombro (1 de dano), o corte ascendente da outra pata (2) e a
descida das duas garras (4). Assim os três cortes alcançam o Vigia de 4 PV.
O teste reproduz a entrada a 68 unidades nos dois sentidos.

No salto, **K** cruza as garras num X de seis rastros. A área de dano
de 48 × 54 acompanha o centro do corte e causa 3 de dano por alvo.
Experimente um salto curto para atingir o Vigia no piso.

## Treino na parede

A tecla **3** leva à torre 04, no fim da mesma Avenida. O terceiro Vigia
fica desativado neste ensaio. O ponto de partida deixa espaço para medir
o recuo aéreo completo. Avance à direita, segure **L** junto à parede e
use **↑** para começar a subir. Solte a seta mantendo **L** para se pendurar.
Use **↓** para descer ou **Z** para saltar da parede. Toque **K** durante
o salto para ver o X longe do chão. **R** volta ao primeiro Vigia.

## Referência visual e verificações

Compare os dois Tigres na posição inicial com a janela em 1280 × 720.
Na primeira versão o Solar parecia magro e o capacete pequeno. Na versão
aprovada o corpo mede cerca de 126 pixels em guarda, contra 122 do Tigre
anterior e 116 do Vigia. Confira também se as solas continuam no chão,
se o capacete deixa as garras visíveis e se as duas mãos descem juntas.

A folha transparente `solar.png` traz 180 quadros de 256 × 176 renderizados
a partir do modelo 3D do Miguel. Corrida e escalada têm 24 quadros cada.
Um ciclo cobre 92,4 unidades na horizontal e 23 na vertical. A distância
percorrida controla os quadros, inclusive na descida. O salto e a queda
usam seis quadros cada. O salto da parede reaproveita a subida do pulo,
e o deslizamento segura uma pose da escalada. Dash e dano ainda usam poses
provisórias.

A carcaça retangular segue o laranja e as placas de metal da armadura.
A folha `canhao.png` contém 23 vistas do modelo 3D com iluminação a cada
5 graus, de −100° a +10°. O cano gira de forma contínua. A área visível
mede cerca de 33 × 8,5 unidades.

O canhão anterior ficava inclinado para trás mesmo quando Miguel avançava.
Agora, `coluna.gd` fornece a posição da bacia e o ângulo até a nuca para
cada quadro de `solar.png`. O encaixe acompanha esse eixo. A peça sobe
pelo trilho antes de girar sobre o ombro em 0,18 s. Confira se a boca
fica abaixo do topo do capacete em guarda e se acompanha o dorso nos
quadros 12 e 21 de `claw_3`, quando a inclinação muda de sentido.

Na posição A o tiro sai a 46,1 unidades do chão. Em B, sai a 62,7 unidades
e segue a inclinação de 8° para baixo. Nas quatro patas, os dois suportes
apontam para a frente. Confira a origem dos tiros e o acerto no Vigia antes
de mudar o alcance ou a inclinação.

A folha `apoio.png` inclui a articulação das garras separada da rotação
dos punhos. Confira a cintura acima dos ombros e as duas palmas inteiras
no piso a partir do quadro 26 de `brace`, inclusive no disparo (30) e
na compressão (35). Os testes medem o contato até o fim do recuo,
a ordem dos movimentos e o cancelamento por dano. Para o tiro aéreo,
comparam a altura a cada passo com a de um salto livre, nas duas direções.

Para repetir o teste a partir da raiz do repositório, execute
`godot --headless --path my-hero-son res://tests/test_tigre_solar.tscn`.
