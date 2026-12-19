"""Retoques por código no macaco escolhido pelo dono (robot_42.png, "B": um
olho só, lente vermelha): troca a pele que sobrou (pés e orelha, bege/rosa) por metal e
espelha para olhar à direita (padrão do jogo). Não gasta geração. Saída: base.png

Uso (da raiz do repositório): python reference/bosses/monkey/gen/touch_up.py
"""
import colorsys
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FEET_TOP = 0
# Tons de aço do próprio desenho, do escuro ao claro.
STEEL = [(70, 71, 80), (108, 108, 116), (155, 155, 164), (201, 202, 206), (226, 226, 230)]


def is_skin(r: int, g: int, b: int) -> bool:
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return 0.0 <= h < 0.17 and 0.15 < s < 0.7 and v > 0.55 and r > 150 and g > 90


def main() -> None:
    im = Image.open(os.path.join(HERE, 'robot_42.png')).convert('RGBA')
    px = im.load()
    for y in range(FEET_TOP, im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and is_skin(r, g, b):
                lum = (0.3 * r + 0.59 * g + 0.11 * b) / 255
                i = min(len(STEEL) - 1, max(0, int((lum - 0.45) / 0.1)))
                px[x, y] = STEEL[i] + (255,)
    im.transpose(Image.FLIP_LEFT_RIGHT).save(os.path.join(HERE, 'base.png'))


if __name__ == '__main__':
    main()
