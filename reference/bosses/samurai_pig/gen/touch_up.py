"""Retoques por código no Porco escolhido pelo dono (pig_raw_51_450.png, "a
versão mais limpa"): tira as gotas vermelhas que pingam da espada (pedido do
dono) e dá folga embaixo, fechando a sola das botas que encostavam na borda.
Não gasta geração. Saída: base.png

Uso (da raiz do repositório): python reference/bosses/samurai_pig/gen/touch_up.py
"""
import colorsys
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
DRIP_BOX = (94, 104, 110, 128)
SHIFT_UP = 4
OUTLINE = (18, 18, 24, 255)


def is_drip(c: tuple) -> bool:
    r, g, b, a = c
    if a == 0:
        return False
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return s > 0.12 and (h < 0.15 or h > 0.9)


def main() -> None:
    im = Image.open(os.path.join(HERE, 'pig_raw_51_450.png')).convert('RGBA')
    px = im.load()
    for y in range(DRIP_BOX[1], DRIP_BOX[3]):
        for x in range(DRIP_BOX[0], DRIP_BOX[2]):
            if is_drip(px[x, y]):
                px[x, y] = (0, 0, 0, 0)
    # Pontinhos que sobraram soltos das gotas (até 1 vizinho).
    for _ in range(2):
        for y in range(DRIP_BOX[1], DRIP_BOX[3]):
            for x in range(DRIP_BOX[0], DRIP_BOX[2]):
                if not px[x, y][3]:
                    continue
                n = sum(1 for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx or dy)
                        and 0 <= y + dy < im.height and px[x + dx, y + dy][3])
                if n <= 1:
                    px[x, y] = (0, 0, 0, 0)
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    out.alpha_composite(im, (0, -SHIFT_UP))
    op = out.load()
    last = im.height - 1 - SHIFT_UP
    for x in range(im.width):
        if op[x, last][3]:
            op[x, last + 1] = OUTLINE
    out.save(os.path.join(HERE, 'base.png'))


if __name__ == '__main__':
    main()
