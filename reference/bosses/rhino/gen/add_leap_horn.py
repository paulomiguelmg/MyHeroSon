"""O salto (horn_leap_raw.png) saiu da PixelLab sem o chifre: copia o chifre da
pose parada (horn_base_raw.png) para a ponta do focinho. Saída: horn_leap.png.

Uso (da raiz do repositório): python reference/bosses/rhino/gen/add_leap_horn.py [dx dy]
"""
import os
import sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
# Contorno do chifre na pose parada.
HORN_POLY = [(94, 45), (100, 37), (106, 28), (109, 23), (112, 26), (112, 41), (109, 46), (104, 51), (96, 51)]
OFFSET = (-5, 3)


def main() -> None:
    dx, dy = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 else OFFSET
    base = Image.open(os.path.join(HERE, 'horn_base_raw.png')).convert('RGBA')
    leap = Image.open(os.path.join(HERE, 'horn_leap_raw.png')).convert('RGBA')
    mask = Image.new('L', base.size, 0)
    ImageDraw.Draw(mask).polygon(HORN_POLY, fill=255)
    horn = Image.new('RGBA', base.size)
    horn.paste(base, (0, 0), mask)
    leap.alpha_composite(horn, (dx, dy))
    leap.save(os.path.join(HERE, 'horn_leap.png'))


if __name__ == '__main__':
    main()
