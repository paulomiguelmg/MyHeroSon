"""Desenha por código os props do mundo (transição e checkpoint).

Uso: python tools/gen_world_props.py
Saídas (em my-hero-son/assets/sprites/props/):
- checkpoint.png: o "farol do pai" (terminal com tela e luz no alto), faixa
  de 3 quadros de 32x56 (apagado, aceso, aceso forte), pés na última linha.
- checkpoint_glow.png: brilho verde (somado) da tela e da luz quando aceso.
- health_capsule.png: cápsula de energia (aumenta a vida máxima), faixa de
  2 quadros de 16x24 (normal e brilhando), com o coração do farol dentro.

Mesma paleta noturna do gen_level_sprites.py (metal grafite da torre) e luz
verde: cor de "vida/casa", diferente do vermelho do Miguel, do laranja dos
perigos e do ciano dos soldados. Sem anti-aliasing.
"""
import os

from PIL import Image

from gen_level_sprites import SHADOW, T_DARK, T_LIGHT, T_MID, T_SHINE, outline, save

FRAME_W = 32
FRAME_H = 56
## Quadros: apagado, aceso, aceso forte (o script pisca entre os dois acesos).
FRAMES = ('off', 'on', 'bright')

SCREEN_OFF = (22, 30, 36, 255)
SCREEN_OFF_LINE = (30, 40, 48, 255)
GREEN_D = (36, 112, 76, 255)
GREEN = (78, 196, 120, 255)
GREEN_L = (168, 252, 188, 255)
GREEN_W = (232, 255, 238, 255)
LAMP_OFF = (70, 74, 92, 255)

## Coração na tela (o laço do pai com o Miguel), 5x4.
HEART = (
    '.X.X.',
    'XXXXX',
    '.XXX.',
    '..X..',
)


def rect(px, x0: int, y0: int, x1: int, y1: int, color) -> None:
    """Preenche de (x0, y0) até (x1, y1), inclusive."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = color


def checkpoint_frame(state: str) -> Image.Image:
    im = Image.new('RGBA', (FRAME_W, FRAME_H))
    p = im.load()
    lit = state != 'off'
    bright = state == 'bright'
    # Base (pedestal) com borda de cima clara.
    rect(p, 5, 48, 26, 55, T_DARK)
    rect(p, 5, 48, 26, 48, T_LIGHT)
    rect(p, 7, 51, 24, 51, SHADOW)
    # Coluna com brilho à esquerda e sombra à direita, faixas a cada 10 px.
    rect(p, 10, 22, 21, 47, T_MID)
    rect(p, 11, 22, 11, 47, T_LIGHT)
    rect(p, 20, 22, 21, 47, T_DARK)
    for y in (32, 42):
        rect(p, 10, y, 21, y, SHADOW)
    # Luzinhas de estado na coluna.
    for y in (27, 37):
        p[15, y] = GREEN_L if lit else SHADOW
        p[16, y] = GREEN if lit else SHADOW
    # Cabeça: moldura grafite e tela.
    rect(p, 6, 9, 25, 22, T_DARK)
    rect(p, 6, 9, 25, 9, T_LIGHT)
    rect(p, 8, 11, 23, 20, SCREEN_OFF)
    if lit:
        for y in range(11, 21):
            rect(p, 8, y, 23, y, GREEN if y % 2 else GREEN_D)
        heart_color = GREEN_W if bright else GREEN_L
        for row, line in enumerate(HEART):
            for col, cell in enumerate(line):
                if cell == 'X':
                    p[13 + col, 13 + row] = heart_color
    else:
        rect(p, 8, 15, 23, 15, SCREEN_OFF_LINE)
    # Antena e luz no alto.
    rect(p, 15, 5, 16, 8, T_SHINE)
    lamp = GREEN_L if bright else (GREEN if lit else LAMP_OFF)
    rect(p, 13, 1, 18, 4, lamp)
    if lit:
        rect(p, 15, 2, 16, 3, GREEN_W)
    outline(im)
    return im


def checkpoint() -> None:
    strip = Image.new('RGBA', (FRAME_W * len(FRAMES), FRAME_H))
    for index, state in enumerate(FRAMES):
        strip.paste(checkpoint_frame(state), (index * FRAME_W, 0))
    save(strip, 'sprites', 'props', 'checkpoint.png')


def checkpoint_glow() -> None:
    """Brilho redondo pontilhado (como o do poste), 64x64, centro na tela."""
    size = 64
    glow = Image.new('RGBA', (size, size))
    p = glow.load()
    center = (size - 1) / 2.0
    for y in range(size):
        for x in range(size):
            dist = ((x - center) ** 2 + (y - center) ** 2) ** 0.5 / center
            if dist >= 1.0:
                continue
            alpha = int(90 * (1.0 - dist) ** 1.5)
            # pontilhado nas bordas (pixel art sem degradê liso)
            if alpha > 30 or (alpha > 4 and (x + y) % 2 == 0):
                p[x, y] = (110, 255, 150, alpha)
    save(glow, 'sprites', 'props', 'checkpoint_glow.png')


CAPSULE_W = 16
CAPSULE_H = 24


def capsule_frame(bright: bool) -> Image.Image:
    """Cápsula de vidro com tampas de metal e energia verde (cor de "vida")."""
    im = Image.new('RGBA', (CAPSULE_W, CAPSULE_H))
    p = im.load()
    # Tampas de metal em cima e embaixo.
    for y0, y1 in ((1, 4), (19, 22)):
        rect(p, 3, y0, 12, y1, T_MID)
        rect(p, 3, y0, 12, y0, T_LIGHT)
        rect(p, 11, y0, 12, y1, T_DARK)
    rect(p, 6, 0, 9, 0, T_SHINE)
    # Vidro com a energia (faixas alternadas) e brilho à esquerda.
    for y in range(5, 19):
        rect(p, 4, y, 11, y, GREEN if y % 2 else GREEN_D)
    rect(p, 4, 6, 4, 17, GREEN_W if bright else GREEN_L)
    heart_color = GREEN_W if bright else GREEN_L
    for row, line in enumerate(HEART):
        for col, cell in enumerate(line):
            if cell == 'X':
                p[6 + col, 10 + row] = heart_color
    outline(im)
    return im


def health_capsule() -> None:
    strip = Image.new('RGBA', (CAPSULE_W * 2, CAPSULE_H))
    for index, bright in enumerate((False, True)):
        strip.paste(capsule_frame(bright), (index * CAPSULE_W, 0))
    save(strip, 'sprites', 'props', 'health_capsule.png')


if __name__ == '__main__':
    checkpoint()
    checkpoint_glow()
    health_capsule()
    print('props do mundo gerados')
