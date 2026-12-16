"""Retoques por código na opção escolhida pelo dono (edit_21.png, "a do meio"):
anel branco grosso em volta do olho (marca do agapórnis) e bico maior e mais
pesado (a bicada é o ataque forte). Não gasta geração. Saída: base.png

Uso (da raiz do repositório): python reference/bosses/lovebird/gen/touch_up.py
"""
import colorsys
import math
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUTLINE = (24, 24, 34, 255)
RING_LIGHT = (238, 238, 242, 255)
RING_SHADE = (186, 188, 198, 255)
EYE_CENTER = (91.0, 34.5)
RING_INNER = 6.0
RING_OUTER = 8.6
RING_EDGE = 9.6
BEAK_BOX = (99, 28, 140, 54)
BEAK_ANCHOR = (100.0, 40.0)
BEAK_SCALE = 1.3


def p(name: str) -> str:
    return os.path.join(HERE, name)


def is_beak(c: tuple) -> bool:
    r, g, b, a = c
    if a == 0:
        return False
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    warm = (h < 0.08 or h > 0.92) and s > 0.25 and v > 0.4
    white = s < 0.12 and v > 0.85
    return warm or white


def bigger_beak(im: Image.Image) -> Image.Image:
    """Amplia o bico (com o contorno e a linha da boca) a partir da base dele."""
    sp = im.load()
    beak = {}
    for y in range(BEAK_BOX[1], BEAK_BOX[3]):
        for x in range(BEAK_BOX[0], BEAK_BOX[2]):
            if is_beak(sp[x, y]):
                beak[(x, y)] = sp[x, y]
    # Contorno e linha da boca: pixels escuros encostados no bico.
    for (x, y) in list(beak):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                if q in beak or q[0] < BEAK_ANCHOR[0]:
                    continue
                r, g, b, a = sp[q]
                if a and max(r, g, b) < 60:
                    beak[q] = sp[q]
    ax, ay = BEAK_ANCHOR
    out = im.copy()
    op = out.load()
    for y in range(BEAK_BOX[1] - 10, BEAK_BOX[3] + 10):
        for x in range(BEAK_BOX[0], min(im.width, BEAK_BOX[2] + 14)):
            sx = math.floor(ax + (x + 0.5 - ax) / BEAK_SCALE)
            sy = math.floor(ay + (y + 0.5 - ay) / BEAK_SCALE)
            if (sx, sy) in beak:
                op[x, y] = beak[(sx, sy)]
    return out


def eye_ring(im: Image.Image) -> Image.Image:
    out = im.copy()
    op = out.load()
    cx, cy = EYE_CENTER
    for y in range(int(cy - RING_EDGE) - 1, int(cy + RING_EDGE) + 2):
        for x in range(int(cx - RING_EDGE) - 1, int(cx + RING_EDGE) + 2):
            if is_beak(op[x, y]) and x >= BEAK_BOX[0]:
                continue
            d = math.hypot(x - cx, y - cy)
            if RING_INNER <= d < RING_OUTER:
                op[x, y] = RING_SHADE if y > cy + 3 else RING_LIGHT
            elif RING_OUTER <= d < RING_EDGE or RING_INNER - 1 <= d < RING_INNER:
                op[x, y] = OUTLINE
    return out


def main() -> None:
    im = Image.open(p('edit_21.png')).convert('RGBA')
    im = bigger_beak(im)
    im = eye_ring(im)
    im.save(p('base.png'))


if __name__ == '__main__':
    main()
