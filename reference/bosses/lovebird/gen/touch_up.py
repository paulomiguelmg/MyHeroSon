"""Retoques por código na opção escolhida pelo dono (edit_21.png, "a do meio"):
- anel branco no olho: testado e recusado pelo dono (o olho original tem cara de mau);
- bico redesenhado igual ao de um agapórnis: alto na base, curto, a parte de
  cima bem curva caindo em gancho sobre a de baixo, rosa-salmão com a ponta
  mais clara (a bicada é o ataque forte).
Não gasta geração. Saída: base.png

Uso (da raiz do repositório): python reference/bosses/lovebird/gen/touch_up.py
"""
import math
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUTLINE = (24, 24, 34, 255)
HEAD_GREY = (72, 72, 80, 255)
RING_LIGHT = (238, 238, 242, 255)
RING_SHADE = (186, 188, 198, 255)
EYE_CENTER = (91.0, 34.5)
RING_INNER = 6.0
RING_OUTER = 8.6
RING_EDGE = 9.6
# Cabeça como elipse (centro, raios) e região do bico antigo a apagar.
HEAD_C = (89.5, 35.0)
HEAD_R = (20.5, 21.5)
ERASE_BOX = (99, 22, 135, 60)
# Bico (em pixels do quadro 160x160): mandíbula de cima e de baixo.
UPPER = [(101, 26), (106, 24), (111, 25), (116, 28), (120, 33), (122, 39), (122, 45),
         (120, 51), (117, 55), (115, 54), (116, 49), (115, 45), (111, 43), (106, 43), (101, 45)]
LOWER = [(102, 44), (108, 43), (112, 45), (114, 48), (112, 51), (107, 52), (102, 50)]
BEAK = (234, 124, 118, 255)
BEAK_LIGHT = (250, 172, 158, 255)
BEAK_SHADE = (198, 86, 92, 255)
BEAK_DARK = (150, 58, 70, 255)
BEAK_TIP = (250, 214, 176, 255)
SS = 8


def p(name: str) -> str:
    return os.path.join(HERE, name)


def in_head(x: float, y: float) -> bool:
    return ((x - HEAD_C[0]) / HEAD_R[0]) ** 2 + ((y - HEAD_C[1]) / HEAD_R[1]) ** 2 < 1.0


def raster(points: list) -> set:
    """Polígono em supersample; o pixel entra se metade dele estiver dentro."""
    w, h = 160 * SS, 160 * SS
    m = Image.new('L', (w, h), 0)
    ImageDraw.Draw(m).polygon([(x * SS, y * SS) for x, y in points], fill=255)
    small = m.resize((160, 160), Image.BOX)
    sp = small.load()
    return {(x, y) for y in range(160) for x in range(160) if sp[x, y] >= 128}


def erase_old_beak(im: Image.Image) -> None:
    """Apaga só o bico antigo (rosa, brilho e o contorno encostado nele); o
    que fica dentro da cabeça vira cinza da cabeça."""
    px = im.load()

    def pink(c: tuple) -> bool:
        r, g, b, a = c
        return a != 0 and r > g + 40 and r > 120

    old = set()
    for y in range(ERASE_BOX[1], ERASE_BOX[3]):
        for x in range(ERASE_BOX[0], ERASE_BOX[2]):
            c = px[x, y]
            if pink(c) or (c[3] and min(c[:3]) > 200 and x > 100):
                old.add((x, y))
    for (x, y) in list(old):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                c = px[q]
                if q not in old and c[3] and max(c[:3]) < 45 and q[0] >= ERASE_BOX[0]:
                    old.add(q)
    for (x, y) in old:
        px[x, y] = HEAD_GREY if in_head(x + 0.5, y + 0.5) else (0, 0, 0, 0)


def draw_beak(im: Image.Image) -> None:
    px = im.load()
    upper = raster(UPPER)
    lower = raster(LOWER) - upper
    beak = upper | lower
    tip_y = max(y for _, y in upper)
    for (x, y) in lower:
        c = BEAK_SHADE if (x, y + 1) not in beak else BEAK
        px[x, y] = c
    for (x, y) in upper:
        c = BEAK
        if (x, y - 1) not in upper or (x - 1, y) not in upper and y < 36:
            c = BEAK_LIGHT
        if (x + 1, y) not in upper and y > 34 or (x, y + 1) not in upper:
            c = BEAK_SHADE
        if y >= tip_y - 5 and x >= 114:
            c = BEAK_TIP if (x + 1, y) in upper else BEAK_SHADE
        px[x, y] = c
    # Brilho na curva de cima e linha da boca entre as mandíbulas.
    for (x, y) in [(108, 27), (109, 27), (110, 27), (112, 28), (113, 29), (107, 28)]:
        if (x, y) in upper:
            px[x, y] = (255, 226, 214, 255)
    for (x, y) in upper:
        if (x, y + 1) in lower:
            px[x, y + 1] = BEAK_DARK
    # Contorno em volta do bico e de onde a cabeça foi apagada.
    region = {(x, y) for y in range(ERASE_BOX[1] - 1, ERASE_BOX[3] + 1)
              for x in range(ERASE_BOX[0] - 1, ERASE_BOX[2] + 1)}
    for (x, y) in region:
        if px[x, y][3] != 0:
            continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if px[q][3] != 0 and px[q] != OUTLINE:
                px[x, y] = OUTLINE
                break
    # Separa o bico da cabeça com uma linha escura na base.
    for (x, y) in beak:
        if (x - 1, y) not in beak and px[x - 1, y][3] and px[x - 1, y] != OUTLINE:
            px[x - 1, y] = OUTLINE


def eye_ring(im: Image.Image) -> None:
    px = im.load()
    cx, cy = EYE_CENTER
    for y in range(int(cy - RING_EDGE) - 1, int(cy + RING_EDGE) + 2):
        for x in range(int(cx - RING_EDGE) - 1, int(cx + RING_EDGE) + 2):
            d = math.hypot(x - cx, y - cy)
            if RING_INNER <= d < RING_OUTER:
                px[x, y] = RING_SHADE if y > cy + 3 else RING_LIGHT
            elif RING_OUTER <= d < RING_EDGE or RING_INNER - 1 <= d < RING_INNER:
                px[x, y] = OUTLINE


def main() -> None:
    im = Image.open(p('edit_21.png')).convert('RGBA')
    erase_old_beak(im)
    # Olho: o original da PixelLab (cara de mau, escolha do dono); eye_ring() fica guardado.
    draw_beak(im)
    im.save(p('base.png'))


if __name__ == '__main__':
    main()
