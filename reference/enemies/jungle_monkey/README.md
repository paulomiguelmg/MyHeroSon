# Macaco-robô (inimigo da Selva) — teste do Higgsfield

Ideia (dono, dez/2026): inimigo da Selva que **se balança nos cipós e joga coisas** no
Miguel (porcas, parafusos e cocos de sucata). Ainda não implementado no jogo.

## Teste do Higgsfield (dez/2026)
- A conta está em período de teste: o Higgsfield só aceita gerar pelo **conector (MCP)**,
  não pelo CLI (`only_mcp_usage_on_trial_is_available`). O dono vai conectar o Higgsfield em
  claude.ai e continuar numa sessão nova. Saldo: 10 créditos.
- Plano (~5,5 créditos): imagem base (Nano Banana 2, 1,5) + `autosprite` turbo
  `custom` (balanço no cipó) e `attack` (arremesso), 2 cada. Depois: reduzir os quadros para pixel art por código
  (moda por área, como a Morcega) e comparar com a PixelLab.
- O conector **Higgsfield AI** que aparece em claude.ai é só leitura (saldo, modelos, histórico).
  Para gerar é preciso o conector completo: passos em https://higgsfield.ai/mcp?tab=claude
  (depois, abrir uma sessão nova). Conferido em dez/2026: saldo 10, plano ultra.
- Referência de estilo: `style_ref_soldier.png` (soldado do jogo em fundo magenta, 8×).

## Prompt da imagem base (pendurado no cipó)
16-bit pixel art game sprite, same pixel art style, outline and shading as the reference
robot soldier: a robot monkey enemy for a jungle level of a 2D action platformer. Side view
facing right, full body, hanging from a thick green jungle vine by one long mechanical arm
raised above the head, the other arm holding a rusty metal bolt ready to throw, legs tucked,
curled mechanical tail. Gunmetal grey armor plates with rusty orange joints, a single
glowing amber eye visor, small antenna ears. The vine goes straight up out of the top of the
frame. Single-color dark outline, limited palette, no anti-aliasing, crisp hard pixels.
Centered with empty margin below the feet, flat solid magenta (#FF00FF) background, no
shadow, no text.

## Prompt da animação 1: balanço (`autosprite`, kind `custom`, 8 quadros, loop)
The robot monkey swings back and forth on the jungle vine like a pendulum, holding the vine
with one hand above its head. The hand stays fixed at the top of the vine, the body swings
left and right under it, tail and legs trailing behind the motion. Smooth looping cycle,
first and last frame identical. Same pixel art style, side view facing right, magenta
background, no camera movement.

## Prompt da animação 2: arremesso (`autosprite`, kind `attack`, 6 quadros)
Still hanging from the vine with one hand, the robot monkey pulls its free arm back
(anticipation, amber eye flashes brighter), then throws the rusty metal bolt forward and
slightly down toward the right, the arm following through, then returns to the hanging
pose. The bolt leaves the hand in the throw frame. Same pixel art style, side view facing
right, magenta background, no camera movement.

## Depois (se o teste ficar bom)
- Projétil: porca/parafuso de sucata girando (4 quadros 12×12) e um estouro, por código,
  como a semente da cuspidora.
- Comportamento: balança no cipó (fica fora do alcance do pulo na ponta do balanço), joga
  a porca em arco nos pés do Miguel com aviso (olho acende), e ao levar dano solta do cipó,
  cai e corre para outro.

## Também pendente
Vídeo de abertura com o Miguel (Kling 3.0 Turbo, 5 s, 720p, 7,5 créditos), a partir de um
quadro montado com a arte do jogo (Miguel 2× na cidade em ruínas à noite).
