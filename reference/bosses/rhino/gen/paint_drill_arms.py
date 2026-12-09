"""Redesenha por código as brocas dos braços sobre concept2_drills_raw.png
(a PixelLab deixou as brocas chapadas): cone com volume (luz à esquerda,
sombra à direita), rosca laranja em espiral, colar de aço com rebites.
Saída: concept2_drills.png.

Uso (da raiz do repositório): python reference/bosses/rhino/gen/paint_drill_arms.py [fase]
"""
import os
import sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUTLINE = (26, 24, 32, 255)
STEEL = ((70, 72, 84, 255), (100, 102, 116, 255), (136, 140, 152, 255), (176, 180, 190, 255), (214, 218, 224, 255))
ORANGE = ((120, 60, 20, 255), (200, 96, 28, 255), (240, 140, 40, 255), (255, 196, 90, 255), (255, 214, 130, 255))
# (x esquerdo, x direito, y do colar, ponta x, ponta y)
DRILLS = [(16, 42, 80, 29, 119), (89, 111, 84, 100, 119)]
COLLAR_H = 5
# Largura (px) de cada faixa da rosca.
STRIPE = 3


def clear_old(im: Image.Image, d: tuple) -> None:
    """Apaga a broca chapada (cone + colar, com 1 px de folga)."""
    left, right, top, tip_x, tip_y = d
    mask = Image.new('L', im.size, 0)
    md = ImageDraw.Draw(mask)
    md.rectangle((left - 1, top - 1, right + 1, top + COLLAR_H + 1), fill=255)
    md.polygon([(left - 1, top + COLLAR_H), (right + 1, top + COLLAR_H), (tip_x, tip_y + 1)], fill=255)
    im.paste((0, 0, 0, 0), (0, 0), mask)


def paint(im: Image.Image, d: tuple, phase: int) -> None:
    left, right, top, tip_x, tip_y = d
    px = im.load()
    cone_top = top + COLLAR_H
    for y in range(cone_top, tip_y + 1):
        t = (y - cone_top) / max(1, tip_y - cone_top)
        lx = left + (tip_x - left) * t
        rx = right + (tip_x - right) * t
        x0, x1 = round(lx), round(rx)
        for x in range(x0, x1 + 1):
            if x in (x0, x1) or y == tip_y:
                px[x, y] = OUTLINE
                continue
            u = (x - lx) / max(1.0, rx - lx)  # 0 = borda esquerda, 1 = direita
            shade = 3 if u < 0.3 else (2 if u < 0.6 else (1 if u < 0.85 else 0))
            if 0.18 < u < 0.3:
                shade = 4
            # rosca: faixas inclinadas que "andam" com a fase
            band = ((y - phase) + round(u * 4)) // STRIPE
            pal = ORANGE if band % 2 == 0 else STEEL
            px[x, y] = pal[shade]
    # colar de aço com rebites
    dr = ImageDraw.Draw(im)
    dr.rectangle((left - 1, top, right + 1, top + COLLAR_H - 1), fill=STEEL[2], outline=OUTLINE)
    dr.line([(left, top + 1), (right, top + 1)], fill=STEEL[4])
    dr.line([(left, top + COLLAR_H - 2), (right, top + COLLAR_H - 2)], fill=STEEL[1])
    for x in range(left + 2, right - 1, 5):
        px[x, top + 2] = ORANGE[2]


def main() -> None:
    phase = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    im = Image.open(os.path.join(HERE, 'concept2_drills_raw.png')).convert('RGBA')
    for d in DRILLS:
        clear_old(im, d)
        paint(im, d, phase)
    im.save(os.path.join(HERE, 'concept2_drills.png'))


if __name__ == '__main__':
    main()
