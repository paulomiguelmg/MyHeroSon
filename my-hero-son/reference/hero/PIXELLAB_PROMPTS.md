# Herói: prompts do PixelLab

Guia para gerar os sprites do herói com cuidado e consistência. Siga **na ordem** e só avance quando a etapa anterior for aprovada.

## 1. Referências escolhidas

| Uso | Arquivo | Por quê |
|---|---|---|
| **Referência principal** (identidade, roupa, cores) | `hero_pixelart_pose_01.png` | Visão lateral, mais detalhada, mostra cicatriz, X no peito e circuitos vermelhos. |
| Checagem de contraste | `hero_pixelart_pose_02.png` | Mesma pose em fundo preto: mostra se a armadura some no escuro. |
| Rosto e expressão | `hero_concept_03.jpeg` | Cicatriz em X bem legível, rosto de frente. |
| Paleta fixa | `hero_palette.png` (16 cores, 16×1 px) | Usar como *color reference / force palette* em toda geração. |

**Não usar:**
- `hero_pixelart_front.png`, porque tem fundo magenta e marca d'água.
- `hero_concept_01` e `_02`, porque o estilo é muito diferente (armadura volumosa, outro rosto).
- `hero_base_pose_64/512.png`, porque a armadura ficou preta demais e perdeu o vermelho e a cicatriz. Esta pose será substituída.

### Paleta (`hero_palette.png`)
| Grupo | Cores |
|---|---|
| Contorno | `#141016` |
| Armadura (grafite, escuro → claro) | `#26262c` `#3d3e47` `#62646f` `#9597a3` |
| Circuitos vermelhos | `#6e0d16` `#c2202e` `#ff5248` (brilho) |
| Cabelo | `#2e1a0c` `#5a3418` `#8a5530` |
| Pele | `#b9765a` `#e6b48e` `#fadcc0` |
| Olho / brilho | `#1c1a26` `#f4f1ec` |

## 2. Configuração fixa (igual em todas as gerações)
- Canvas **64×64**, visão **side**, olhando para a **direita**.
- Outline: *single color black outline*. Shading: *basic/medium*. Detail: *medium*.
- Fundo transparente, sem anti-aliasing.
- Paleta: `hero_palette.png`.
- Personagem com **~58–62 px** de altura, **pés na última linha** e corpo centralizado.

## 3. Pose base (etapa 1)

> **O PixelLab não tem campo de negative prompt.** Tudo vai num prompt só, e o que deve ser evitado entra no fim, em frases afirmativas ou com "no ...".

**Prompt (único campo):**
```
side view pixel art chibi boy cyborg hero, facing right, neutral standing pose, messy spiky brown hair, big dark eyes, light skin, X-shaped scar on the cheek, bare head with no helmet, sleek slim form-fitting robotic armor suit in graphite gray (not pure black), glowing red circuit lines along arms, chest and legs, small white X emblem on the chest, round mechanical shoulder joints, segmented armored forearms and empty fists, armored boots, full body visible from head to feet, feet touching the bottom edge, single color black outline, crisp hard pixels, medium shading, medium detail, plain transparent background, no weapon, no cape, no text
```

Gere de 4 a 8 variações e me mande as melhores. Eu avalio tamanho, contraste e identidade. **Só siga para as animações com a pose base aprovada.**

## 4. Animações (etapa 2)

Use a **pose base aprovada** como referência em todas (*animate from reference / init image*). A primeira linha de cada prompt é sempre esta, para manter a consistência (lembrando: sem negative prompt, tudo num campo só):

```
same character as reference, side view facing right, keep exact proportions,
colors and outline, graphite gray armor not pure black, no helmet, no weapon,
feet on the bottom edge, crisp hard pixels, transparent background,
```

Depois dela, acrescente a descrição do movimento abaixo.

| # | Animação | Quadros | FPS | Loop | Descrição do movimento (acrescentar ao prompt) |
|---|---|---|---|---|---|
| 1 | `idle` | 6 | 8 | sim | `idle breathing loop, chest rises and falls slightly, hair sways gently, fists relaxed, subtle red circuit glow pulse` |
| 2 | `run` | 10 | 14 | sim | `fast running cycle, leaning forward, arms pumping, full stride with contact, down, passing and up poses, hair bouncing` |
| 3 | `run_start` | 2 | 14 | não | `first step from standing into a run, body leans forward, one leg pushes off` |
| 4 | `jump` | 3 | 12 | não | `jump takeoff: crouch anticipation, launch with legs extending, rising pose with knees tucked and one arm up` |
| 5 | `fall` | 3 | 10 | últimos 2 | `jump apex then falling: body straightens at the top, then falling pose with legs slightly apart and arms out for balance, hair blown upward` |
| 6 | `land` | 2 | 16 | não | `landing impact: knees bend deeply to absorb the fall, then recover to standing` |
| 7 | `dash` | 4 | 16 | meio 2 | `forward dash: quick crouch start, low horizontal dash pose with body almost parallel to the ground, legs stretched back, red circuit lines glowing bright, then brake pose` |
| 8 | `wall_slide` | 3 | 8 | sim | `sliding down a wall on the right side, back toward camera edge, one hand and one foot pressed against the wall, other arm out, sparks at the boot` |
| 9 | `wall_jump` | 3 | 12 | não | `kicking off a wall to the left: crouched against the wall, explosive push, flying away with legs extended` |
| 10 | `hurt` | 3 | 12 | não | `taking a hit: body jerks backward, head snaps back, eyes shut, then recovering stance` |

**Total: 39 quadros.** Tiro (`shoot_*`) e transformação (`transform`) ficam para depois, conforme o `CLAUDE.md`.

> Se o PixelLab gerar menos quadros por vez do que a tabela pede, gere a animação em partes (ex.: `run` em 2 × 5 quadros, descrevendo cada metade do ciclo) e me mande as partes. Eu junto e confiro a emenda.

## 5. Checklist de cada animação (antes de salvar)
- [ ] Mesma altura da pose base (diferença máxima de 1–2 px, exceto agachado).
- [ ] Pés na última linha nos quadros em que ele está no chão.
- [ ] Só cores da paleta, sem pixels "sujos" ou semitransparentes.
- [ ] O rosto, a cicatriz e o X do peito não mudam de lugar nem de forma entre quadros.
- [ ] O braço e a perna da frente não trocam de lado sem querer.
- [ ] O loop fecha (o último quadro emenda no primeiro sem pulo).

Salve cada animação aprovada como faixa horizontal em `assets/sprites/hero/hero_<animação>.png`.
