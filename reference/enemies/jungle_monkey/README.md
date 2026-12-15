# Macaco-robô (inimigo da Selva) — teste do Higgsfield

Ideia (proposta do Claude, aceita para teste): inimigo forte da Selva que pula entre
galhos e cai de cima no Miguel. Ainda não implementado no jogo.

## Teste do Higgsfield (dez/2026)
- A conta está em período de teste: o Higgsfield só aceita gerar pelo **conector (MCP)**,
  não pelo CLI (`only_mcp_usage_on_trial_is_available`). O dono vai conectar o Higgsfield em
  claude.ai e continuar numa sessão nova. Saldo: 10 créditos.
- Plano (~5,5 créditos): imagem base (Nano Banana 2, 1,5) + `autosprite` turbo
  `walk` e `attack` (2 cada). Depois: reduzir os quadros para pixel art por código
  (moda por área, como a Morcega) e comparar com a PixelLab.
- O conector **Higgsfield AI** que aparece em claude.ai é só leitura (saldo, modelos, histórico).
  Para gerar é preciso o conector completo: passos em https://higgsfield.ai/mcp?tab=claude
  (depois, abrir uma sessão nova). Conferido em dez/2026: saldo 10, plano ultra.
- Referência de estilo: `style_ref_soldier.png` (soldado do jogo em fundo magenta, 8×).

## Prompt da imagem base
16-bit pixel art game sprite, same pixel art style, outline and shading as the reference
robot soldier: a robot monkey enemy for a jungle level of a 2D action platformer. Side view
facing right, full body, crouched agile ape pose with long arms and knuckles near the ground,
curled mechanical tail. Gunmetal grey armor plates with rusty orange joints and a single
glowing amber eye visor, small antenna ears. Single-color dark outline, limited palette,
no anti-aliasing, crisp hard pixels. Centered with empty margin above the head and below
the feet, flat solid magenta (#FF00FF) background, no shadow, no text.

## Também pendente
Vídeo de abertura com o Miguel (Kling 3.0 Turbo, 5 s, 720p, 7,5 créditos), a partir de um
quadro montado com a arte do jogo (Miguel 2× na cidade em ruínas à noite).
