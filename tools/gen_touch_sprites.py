"""Desenha por código os botões de toque na tela (HUD).

Uso: python tools/gen_touch_sprites.py
Saída: my-hero-son/assets/sprites/ui/touch/
- touch_button.png / touch_button_lit.png: botão redondo de 44x44 (normal e
  apertado, com o vermelho do Miguel).
- touch_icons.png: faixa de ícones de 20x20, na ordem de ICONS (pulo, dash,
  tiro, golpe, especial, Forma, pausa).
- touch_pause.png / touch_pause_lit.png: botão pequeno de pausa (22x22).
- touch_dpad.png: direcional em cruz de 88x88 (com as setas).
- touch_dpad_arm_lit.png: braço da direita aceso (a cena gira em passos de
  90°, que não estragam o pixel art).
- touch_dpad_knob.png: bolinha que mostra onde está o polegar (20x20).

O fundo é semitransparente já no PNG; a cena ainda baixa a opacidade do
conjunto (`TouchControls.idle_alpha`). Sem anti-aliasing.
"""
import math
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets', 'sprites', 'ui', 'touch')

OUTLINE = (12, 10, 24, 230)
FILL = (22, 20, 44, 150)
RIM = (122, 128, 170, 255)
RIM_DARK = (70, 74, 110, 230)
ICON = (220, 224, 245, 255)
ICON_OUTLINE = (12, 10, 24, 255)
LIT_FILL = (176, 22, 40, 215)
LIT_RIM = (255, 150, 130, 255)
LIT_RIM_DARK = (210, 60, 64, 255)
WHITE = (255, 255, 255, 255)

BUTTON_SIZE = 44
PAUSE_SIZE = 22
ICON_SIZE = 20
DPAD_SIZE = 88
DPAD_ARM = 30  # largura de cada braço da cruz
KNOB_SIZE = 20

## Ícones em texto: '#' = traço claro. O contorno escuro é posto por código.
ICONS = {
    'jump': [
        '.....#.....',
        '....###....',
        '...#####...',
        '..#######..',
        '.#########.',
        '....###....',
        '....###....',
        '....###....',
        '...........',
        '###########',
    ],
    'dash': [
        '#....#.....',
        '##...##....',
        '.##...##...',
        '..##...##..',
        '...##...##.',
        '..##...##..',
        '.##...##...',
        '##...##....',
        '#....#.....',
    ],
    'shoot': [
        '.......###..',
        '......#####.',
        '###..#######',
        '.....#######',
        '##...#######',
        '......#####.',
        '.......###..',
    ],
    'melee': [
        '..........##',
        '.........###',
        '........###.',
        '.......###..',
        '......###...',
        '.....###....',
        '.#..###.....',
        '..####......',
        '...##.......',
        '..#..#......',
        '.#..........',
    ],
    'special': [
        '.....#.....',
        '.....#.....',
        '....###....',
        '#########..',
        '.#######...',
        '..#####....',
        '..##.##....',
        '.##...##...',
    ],
    'form': [
        '...#.......',
        '..##.......',
        '.#########.',
        '..##.......',
        '...#.......',
        '...........',
        '.......#...',
        '.......##..',
        '.#########.',
        '.......##..',
        '.......#...',
    ],
    'pause': [
        '##.##',
        '##.##',
        '##.##',
        '##.##',
        '##.##',
        '##.##',
    ],
}
ICON_ORDER = ['jump', 'dash', 'shoot', 'melee', 'special', 'form', 'pause']


def save(im: Image.Image, name: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name))


def round_button(size: int, fill, rim, rim_dark) -> Image.Image:
    """Botão redondo: contorno escuro, aro claro (mais escuro embaixo) e miolo."""
    im = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    px = im.load()
    c = size / 2.0
    r = size / 2.0
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - c, y + 0.5 - c)
            if d > r:
                continue
            if d > r - 1.2:
                px[x, y] = OUTLINE
            elif d > r - 2.6:
                px[x, y] = rim if y < c else rim_dark
            else:
                px[x, y] = fill
    return im


def icon_image(rows: list) -> Image.Image:
    """Ícone centralizado num quadro de ICON_SIZE, com contorno de 1 px."""
    im = Image.new('RGBA', (ICON_SIZE, ICON_SIZE), (0, 0, 0, 0))
    h = len(rows)
    w = max(len(r) for r in rows)
    ox = (ICON_SIZE - w) // 2
    oy = (ICON_SIZE - h) // 2
    on = set()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == '#':
                on.add((ox + x, oy + y))
    px = im.load()
    for (x, y) in on:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                p = (x + dx, y + dy)
                if p not in on and 0 <= p[0] < ICON_SIZE and 0 <= p[1] < ICON_SIZE:
                    px[p] = ICON_OUTLINE
    for p in on:
        px[p] = ICON
    return im


def in_cross(x: int, y: int) -> bool:
    lo = (DPAD_SIZE - DPAD_ARM) // 2
    hi = lo + DPAD_ARM
    return (lo <= x < hi) or (lo <= y < hi)


def dpad() -> Image.Image:
    """Cruz com contorno, aro e setinhas nas pontas."""
    im = Image.new('RGBA', (DPAD_SIZE, DPAD_SIZE), (0, 0, 0, 0))
    px = im.load()
    for y in range(DPAD_SIZE):
        for x in range(DPAD_SIZE):
            if not in_cross(x, y):
                continue
            edge = any(not in_cross(x + dx, y + dy) or not (0 <= x + dx < DPAD_SIZE and 0 <= y + dy < DPAD_SIZE)
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            edge2 = any(not in_cross(x + dx, y + dy) or not (0 <= x + dx < DPAD_SIZE and 0 <= y + dy < DPAD_SIZE)
                        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)))
            if edge:
                px[x, y] = OUTLINE
            elif edge2:
                px[x, y] = RIM if y < DPAD_SIZE // 2 else RIM_DARK
            else:
                px[x, y] = FILL
    # miolo um pouco mais escuro
    c = DPAD_SIZE // 2
    for y in range(c - 6, c + 6):
        for x in range(c - 6, c + 6):
            if math.hypot(x + 0.5 - c, y + 0.5 - c) <= 6:
                px[x, y] = OUTLINE
    _draw_arrows(im, ICON)
    return im


def _arrow_right(size: int) -> list:
    """Triângulo apontando para a direita (coordenadas relativas)."""
    pts = []
    for i in range(size):
        for j in range(-(size - 1 - i), size - i):
            pts.append((i, j))
    return pts


def _draw_arrows(im: Image.Image, color) -> None:
    px = im.load()
    c = DPAD_SIZE // 2
    tip = DPAD_SIZE - 9  # ponta da seta, perto da borda
    base_x = tip - 5
    tri = _arrow_right(6)
    for k in range(4):
        for (i, j) in tri:
            x, y = base_x + i, c + j
            # gira em volta do centro em passos de 90°
            for _ in range(k):
                x, y = DPAD_SIZE - 1 - y, x
            px[x, y] = color


def dpad_arm_lit() -> Image.Image:
    """Braço da direita aceso (do miolo até a ponta)."""
    im = Image.new('RGBA', (DPAD_SIZE, DPAD_SIZE), (0, 0, 0, 0))
    px = im.load()
    lo = (DPAD_SIZE - DPAD_ARM) // 2
    hi = lo + DPAD_ARM
    c = DPAD_SIZE // 2
    for y in range(lo + 2, hi - 2):
        for x in range(c + 7, DPAD_SIZE - 2):
            px[x, y] = LIT_FILL
    tip = DPAD_SIZE - 9
    for (i, j) in _arrow_right(6):
        px[tip - 5 + i, c + j] = WHITE
    return im


def knob() -> Image.Image:
    return round_button(KNOB_SIZE, (200, 206, 235, 120), LIT_RIM, LIT_RIM_DARK)


def main() -> None:
    save(round_button(BUTTON_SIZE, FILL, RIM, RIM_DARK), 'touch_button.png')
    save(round_button(BUTTON_SIZE, LIT_FILL, LIT_RIM, LIT_RIM_DARK), 'touch_button_lit.png')
    save(round_button(PAUSE_SIZE, FILL, RIM, RIM_DARK), 'touch_pause.png')
    save(round_button(PAUSE_SIZE, LIT_FILL, LIT_RIM, LIT_RIM_DARK), 'touch_pause_lit.png')
    strip = Image.new('RGBA', (ICON_SIZE * len(ICON_ORDER), ICON_SIZE), (0, 0, 0, 0))
    for i, name in enumerate(ICON_ORDER):
        strip.paste(icon_image(ICONS[name]), (i * ICON_SIZE, 0))
    save(strip, 'touch_icons.png')
    save(dpad(), 'touch_dpad.png')
    save(dpad_arm_lit(), 'touch_dpad_arm_lit.png')
    save(knob(), 'touch_dpad_knob.png')
    print('sprites de toque salvos em', os.path.normpath(OUT))


if __name__ == '__main__':
    main()
