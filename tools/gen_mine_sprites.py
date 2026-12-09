"""Desenha por código a arte da Mina (área do Rinoceronte).

Uso: python tools/gen_mine_sprites.py
Saídas:
- my-hero-son/assets/tilesets/mine_tileset.png + mine_tileset.tres: o
  TileSet 16x16 da mina, com bordas automáticas (terrenos "Rocha" e
  "Madeira", modo lados) e colisão na camada 1 (world). As tábuas de
  madeira são de mão única (sobe-se por baixo). A última linha do atlas tem
  as paredes do fundo (sem colisão nem terreno).
- my-hero-son/assets/sprites/props/mine_*.png: enfeites (trilho, poste e
  viga de escora, lampião e o brilho dele, vagonete cheio de minério raro e
  vazio, caixotes de explosivos, cristais, torre do poço, placa, cabo e a
  gaiola do elevador de carga).
- my-hero-son/assets/backgrounds/mine_far.png (por código: paredes da
  caverna, escoras e lampiões ao longe) e mine_mid.png (camada da PixelLab,
  reference/backgrounds/mine/mid_raw.png, escurecida e ampliada 2x).

Paleta: rocha marrom-acinzentada escura, madeira, luz âmbar dos lampiões e
minérios: **violeta = o minério raro** que o Rinoceronte tira para fazer
armas e bombas do exército do inimigo (só ele tem essa cor: veios, vagonetes
e caixotes), ciano = minério comum. Nada de vermelho forte (o Miguel é
vermelho).
"""
import colorsys
import math
import os
import random

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets')
BG_REF = os.path.join(os.path.dirname(__file__), '..', 'reference', 'backgrounds', 'mine')
TS = 16
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8
CLEAR = (0, 0, 0, 0)

# Rocha
R0 = (18, 14, 16, 255)     # contorno
R1 = (32, 26, 28, 255)
R2 = (46, 39, 38, 255)
R3 = (60, 51, 48, 255)     # rocha
R4 = (78, 67, 60, 255)
R5 = (100, 88, 76, 255)    # luz
R6 = (128, 114, 96, 255)   # brilho da borda
# Madeira
W0 = (40, 24, 16, 255)
W1 = (70, 44, 26, 255)
W2 = (100, 66, 38, 255)
W3 = (134, 94, 56, 255)
W4 = (170, 124, 76, 255)
# Lampião
AMBER = (236, 164, 58, 255)
AMBER_L = (255, 226, 150, 255)
AMBER_D = (146, 90, 40, 255)
# Minério raro (violeta) e comum (ciano)
V0 = (52, 24, 90, 255)
V1 = (110, 54, 180, 255)
V2 = (170, 110, 240, 255)
V3 = (230, 200, 255, 255)
C0 = (20, 70, 80, 255)
C1 = (50, 150, 160, 255)
C2 = (120, 220, 220, 255)
# Ferro e faixa de perigo
I0 = (34, 36, 44, 255)
I1 = (62, 66, 78, 255)
I2 = (100, 106, 120, 255)
I3 = (150, 158, 172, 255)
HAZ = (226, 184, 60, 255)
# Parede do fundo
B0 = (22, 18, 19, 255)
B1 = (30, 25, 26, 255)
B2 = (38, 32, 32, 255)
B3 = (48, 41, 40, 255)


def save(im: Image.Image, *parts: str) -> None:
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


def rect(px, x0: int, y0: int, x1: int, y1: int, c) -> None:
    """Preenche de (x0, y0) até (x1, y1), inclusive."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = c


def box(px, x0: int, y0: int, x1: int, y1: int, fill, edge=R0) -> None:
    rect(px, x0, y0, x1, y1, edge)
    if x1 - x0 > 1 and y1 - y0 > 1:
        rect(px, x0 + 1, y0 + 1, x1 - 1, y1 - 1, fill)


def crystal(px, x: int, y: int, h: int, cols, lean: int = 0) -> None:
    """Prisma de cristal de `h` px com a base em (x, y)."""
    dark, mid, light, hot = cols
    for i in range(h):
        yy = y - i
        xx = x + (lean * i) // max(h, 1)
        w = 1 if i > h - 3 else 2
        for dx in range(-w, w + 1):
            c = mid
            if dx == -w:
                c = dark
            elif dx == w:
                c = light
            px[xx + dx, yy] = c
        px[xx - w - 1, yy] = R0
        px[xx + w + 1, yy] = R0
    px[x + lean, y - h] = R0
    px[x + lean, y - h + 1] = hot


VIOLET = (V0, V1, V2, V3)
CYAN = (C0, C1, C2, (220, 255, 255, 255))


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def rock_fill(px, ox: int, oy: int, rng: random.Random, style: str) -> None:
    """Recheio de rocha: manchas, estratos e pedrinhas."""
    for y in range(TS):
        for x in range(TS):
            r = rng.random()
            c = R3
            if r < 0.10:
                c = R2
            elif r < 0.16:
                c = R4
            if (y + (ox // 4)) % 7 == 0 and rng.random() < 0.6:
                c = R2  # estrato
            px[ox + x, oy + y] = c
    for _ in range(2):  # pedrinhas
        x, y = rng.randrange(2, 13), rng.randrange(2, 13)
        px[ox + x, oy + y] = R5
        px[ox + x + 1, oy + y + 1] = R1
    if style in ('violet', 'cyan'):  # veio de minério que brilha
        cols = V1, V2, V3 if style == 'violet' else C1, C2, (220, 255, 255, 255)
        dark, mid, hot = (V0, V2, V3) if style == 'violet' else (C0, C1, C2)
        pts = [(2, 11), (4, 10), (6, 8), (8, 8), (10, 6), (12, 5), (13, 3)]
        for x, y in pts:
            px[ox + x, oy + y] = mid
            px[ox + x + 1, oy + y] = mid
            px[ox + x, oy + y + 1] = dark
        px[ox + 6, oy + 7] = hot
        px[ox + 11, oy + 5] = hot
        del cols
    elif style == 'pebbles':
        for x, y in ((3, 4), (9, 10), (12, 3)):
            box(px, ox + x, oy + y, ox + x + 2, oy + y + 2, R4, R1)
            px[ox + x + 1, oy + y + 1] = R6
    elif style == 'crack':
        for i, (x, y) in enumerate(((7, 1), (7, 2), (8, 3), (8, 4), (7, 5), (6, 6), (6, 7), (7, 8), (8, 9))):
            px[ox + x, oy + y] = R0
            px[ox + x + 1, oy + y] = R5 if i % 2 else R4


def rock_cell(px, ox: int, oy: int, mask: int, rng: random.Random, style: str = '') -> None:
    """Célula de rocha com borda iluminada onde não há vizinho."""
    rock_fill(px, ox, oy, rng, style if style in ('violet', 'cyan', 'pebbles', 'crack') else '')
    top = not mask & UP
    right = not mask & RIGHT
    bottom = not mask & DOWN
    left = not mask & LEFT
    if top:
        for x in range(TS):
            bump = 1 if (x + ox // 16) % 5 == 0 else 0
            px[ox + x, oy + 0] = R0 if not bump else CLEAR
            px[ox + x, oy + 1] = R6 if not bump else R0
            px[ox + x, oy + 2] = R5 if not bump else R6
            px[ox + x, oy + 3] = R4
        if style == 'gravel':
            for x in range(1, TS - 1, 3):
                px[ox + x, oy + 2] = R2
                px[ox + x + 1, oy + 1] = R5
        elif style in ('violet_top', 'cyan_top'):  # minério aflorando no chão
            dark, mid, light, hot = VIOLET if style == 'violet_top' else CYAN
            for x in range(5, 11):
                px[ox + x, oy + 2] = mid
                px[ox + x, oy + 3] = dark
            px[ox + 7, oy + 2] = hot
            px[ox + 9, oy + 2] = light
        elif style == 'scuff':
            for x in range(4, 10):
                px[ox + x, oy + 2] = R4
                px[ox + x, oy + 3] = R5
    if left:
        for y in range(TS):
            px[ox + 0, oy + y] = R0
            if not (top and y < 1):
                px[ox + 1, oy + y] = R5 if (top and y < 4) else R4
    if right:
        for y in range(TS):
            px[ox + TS - 1, oy + y] = R0
            if not (top and y < 1):
                px[ox + TS - 2, oy + y] = R2
    if bottom:
        for x in range(TS):
            px[ox + x, oy + TS - 1] = R0
            px[ox + x, oy + TS - 2] = R1
            px[ox + x, oy + TS - 3] = R2
        for x in (3, 10):  # ponta de estalactite
            px[ox + x, oy + TS - 1] = R1
    if top and left:
        px[ox + 0, oy + 0] = CLEAR
    if top and right:
        px[ox + TS - 1, oy + 0] = CLEAR
    if bottom and left:
        px[ox + 0, oy + TS - 1] = CLEAR
    if bottom and right:
        px[ox + TS - 1, oy + TS - 1] = CLEAR


PLANK_H = 8


def plank_cell(px, ox: int, oy: int, left_end: bool, right_end: bool, lamp: bool) -> None:
    """Tábua de andaime (mão única) de 8 px no alto da célula, com mão-francesa."""
    for y in range(PLANK_H):
        for x in range(TS):
            c = W2
            if y == 0 or y == PLANK_H - 1:
                c = W0
            elif y == 1:
                c = W4
            elif y == 2:
                c = W3
            elif y == PLANK_H - 2:
                c = W1
            px[ox + x, oy + y] = c
    for x in (5, 13):  # emenda e prego
        px[ox + x, oy + 3] = W1
        px[ox + x, oy + 4] = W1
        px[ox + x - 1, oy + 3] = I3
    if lamp:  # gancho com lampião pequeno pendurado embaixo
        px[ox + 8, oy + PLANK_H] = I1
        px[ox + 8, oy + PLANK_H + 1] = I1
        box(px, ox + 6, oy + PLANK_H + 2, ox + 10, oy + PLANK_H + 6, AMBER, AMBER_D)
        px[ox + 8, oy + PLANK_H + 4] = AMBER_L
    if left_end:
        for y in range(PLANK_H):
            px[ox + 0, oy + y] = W0
        px[ox + 0, oy + 0] = CLEAR
    if right_end:
        for y in range(PLANK_H):
            px[ox + TS - 1, oy + y] = W0
        px[ox + TS - 1, oy + 0] = CLEAR


def back_cell(px, ox: int, oy: int, kind: str, rng: random.Random) -> None:
    """Paredes do fundo (sem colisão)."""
    for y in range(TS):
        for x in range(TS):
            r = rng.random()
            c = B2
            if kind in ('rock', 'ore'):
                c = B1 if r < 0.25 else B3 if r < 0.33 else B2
                if (y + x // 5) % 6 == 0:
                    c = B1
            elif kind == 'rock2':
                c = B1 if r < 0.5 else B2
            px[ox + x, oy + y] = c
    if kind == 'timber':  # parede de tábuas (galeria escorada)
        for y in range(TS):
            for x in range(TS):
                c = (52, 34, 22, 255) if (y // 4) % 2 == 0 else (44, 28, 18, 255)
                if y % 4 == 3:
                    c = (28, 18, 12, 255)
                px[ox + x, oy + y] = c
        for y in range(0, TS, 4):
            px[ox + 3 + (y // 4) * 3 % 12, oy + y + 1] = (78, 56, 34, 255)
    elif kind == 'ore':  # brilhinhos do minério raro no fundo
        for x, y in ((4, 5), (11, 11)):
            px[ox + x, oy + y] = (86, 50, 130, 255)
            px[ox + x + 1, oy + y] = (60, 34, 92, 255)


## Variações: (coluna, linha) -> (máscara, estilo, probabilidade)
TILESET_EXTRAS = {}
for _i, _style in enumerate(('violet', 'cyan', 'pebbles', 'crack')):
    TILESET_EXTRAS[(_i, 2)] = (15, _style, 0.05)
for _i, _style in enumerate(('gravel', 'cyan_top', 'violet_top', 'scuff')):
    TILESET_EXTRAS[(_i, 3)] = (14, _style, 0.08)
PLANKS = {
    (0, 4): (True, True, False, ()),
    (1, 4): (True, False, False, ('right_side',)),
    (2, 4): (False, False, False, ('right_side', 'left_side')),
    (3, 4): (False, True, False, ('left_side',)),
    (4, 4): (False, False, True, ('right_side', 'left_side')),
}
BACK_ROW = 5
BACK_KINDS = ['rock', 'rock2', 'timber', 'ore']
SIDE_BITS = ((UP, 'top_side'), (RIGHT, 'right_side'), (DOWN, 'bottom_side'), (LEFT, 'left_side'))


def mine_tileset() -> None:
    rng = random.Random(41)
    im = Image.new('RGBA', (TS * 8, TS * 6))
    px = im.load()
    for m in range(16):
        rock_cell(px, (m % 8) * TS, (m // 8) * TS, m, rng)
    for (cx, cy), (m, style, _p) in TILESET_EXTRAS.items():
        rock_cell(px, cx * TS, cy * TS, m, rng, style)
    for (cx, cy), (le, re, lamp, _n) in PLANKS.items():
        plank_cell(px, cx * TS, cy * TS, le, re, lamp)
    for i, kind in enumerate(BACK_KINDS):
        back_cell(px, i * TS, BACK_ROW * TS, kind, rng)
    save(im, 'tilesets', 'mine_tileset.png')
    tileset_tres()


def tileset_tres() -> None:
    half = TS // 2
    full = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {half}, {-half}, {half})'
    plank = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {-half + PLANK_H - 2}, {-half}, {-half + PLANK_H - 2})'
    lines = []

    def tile(cx: int, cy: int, terrain: int, sides, poly: str, prob: float = 1.0, one_way: bool = False) -> None:
        k = f'{cx}:{cy}/0'
        lines.append(f'{k} = 0')
        if prob != 1.0:
            lines.append(f'{k}/probability = {prob}')
        if terrain >= 0:
            lines.append(f'{k}/terrain_set = 0')
            lines.append(f'{k}/terrain = {terrain}')
        if poly:
            lines.append(f'{k}/physics_layer_0/polygon_0/points = {poly}')
            if one_way:
                lines.append(f'{k}/physics_layer_0/polygon_0/one_way = true')
        for side in sides:
            lines.append(f'{k}/terrains_peering_bit/{side} = {terrain}')

    for m in range(16):
        tile(m % 8, m // 8, 0, [n for b, n in SIDE_BITS if m & b], full)
    for (cx, cy), (m, _style, p) in TILESET_EXTRAS.items():
        tile(cx, cy, 0, [n for b, n in SIDE_BITS if m & b], full, p)
    for (cx, cy), (_le, _re, lamp, sides) in PLANKS.items():
        tile(cx, cy, 1, sides, plank, 0.2 if lamp else 1.0, True)
    for i in range(len(BACK_KINDS)):
        tile(i, BACK_ROW, -1, [], '')
    text = '\n'.join([
        '[gd_resource type="TileSet" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://assets/tilesets/mine_tileset.png" id="1_tex"]',
        '',
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_mine"]',
        'texture = ExtResource("1_tex")',
        *lines,
        '',
        '[resource]',
        'physics_layer_0/collision_layer = 1',
        'physics_layer_0/collision_mask = 0',
        'terrain_set_0/mode = 2',
        'terrain_set_0/terrain_0/name = "Rocha"',
        'terrain_set_0/terrain_0/color = Color(0.45, 0.38, 0.32, 1)',
        'terrain_set_0/terrain_1/name = "Madeira"',
        'terrain_set_0/terrain_1/color = Color(0.7, 0.48, 0.25, 1)',
        'sources/0 = SubResource("TileSetAtlasSource_mine")',
        '',
    ])
    path = os.path.join(ROOT, 'tilesets', 'mine_tileset.tres')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


# ---------------------------------------------------------------------------
# Enfeites (base na última linha, salvo dito o contrário)
# ---------------------------------------------------------------------------
def rail() -> None:
    """Trilho (repete na horizontal): dormentes de madeira e dois trilhos."""
    im = Image.new('RGBA', (16, 6))
    p = im.load()
    rect(p, 0, 1, 15, 1, I3)
    rect(p, 0, 2, 15, 2, I1)
    for x0 in (1, 9):
        box(p, x0, 3, x0 + 5, 5, W2, W0)
    save(im, 'sprites', 'props', 'mine_rail.png')


def post() -> None:
    """Poste de escora (repete na vertical)."""
    im = Image.new('RGBA', (8, 16))
    p = im.load()
    for y in range(16):
        p[0, y] = W0
        p[1, y] = W3
        rect(p, 2, y, 5, y, W2)
        p[6, y] = W1
        p[7, y] = W0
    p[3, 5] = W1
    p[4, 11] = W1
    save(im, 'sprites', 'props', 'mine_post.png')


def beam() -> None:
    """Viga de escora (repete na horizontal)."""
    im = Image.new('RGBA', (16, 8))
    p = im.load()
    for x in range(16):
        p[x, 0] = W0
        p[x, 1] = W4
        p[x, 2] = W3
        for y in range(3, 6):
            p[x, y] = W2
        p[x, 6] = W1
        p[x, 7] = W0
    p[4, 3] = I3
    p[12, 3] = I3
    save(im, 'sprites', 'props', 'mine_beam.png')


def lantern() -> None:
    """Lampião pendurado (preso pelo meio da borda de cima) e o brilho."""
    im = Image.new('RGBA', (10, 18))
    p = im.load()
    rect(p, 4, 0, 5, 4, I1)
    box(p, 2, 5, 7, 6, I2, I0)
    box(p, 1, 7, 8, 15, AMBER, I0)
    rect(p, 3, 9, 6, 13, AMBER_L)
    p[4, 10] = (255, 250, 220, 255)
    rect(p, 2, 15, 7, 17, I1)
    p[1, 17] = I0
    p[8, 17] = I0
    save(im, 'sprites', 'props', 'mine_lantern.png')
    g = Image.new('RGBA', (64, 64))
    q = g.load()
    for y in range(64):
        for x in range(64):
            d = math.hypot(x - 31.5, y - 31.5) / 32.0
            if d < 1.0:
                a = int(120 * (1.0 - d) ** 2)
                q[x, y] = (255, 170, 70, a)
    save(g, 'sprites', 'props', 'mine_lantern_glow.png')


def cart(full: bool) -> None:
    """Vagonete de ferro; cheio = carregado de minério raro (violeta)."""
    im = Image.new('RGBA', (32, 26))
    p = im.load()
    # caçamba trapézio
    for y in range(8, 20):
        inset = (y - 8) // 4
        for x in range(1 + inset, 31 - inset):
            c = I1
            if y == 8 or x == 1 + inset or x == 30 - inset or y == 19:
                c = I0
            elif y in (9, 10):
                c = I2
            elif x % 7 == 0:
                c = I0
            p[x, y] = c
    for x in range(4, 28, 6):  # rebites
        p[x, 12] = I3
    rect(p, 6, 14, 25, 15, HAZ)  # faixa da carga perigosa
    for x in range(6, 26, 4):
        p[x, 14] = I0
        p[x + 1, 15] = I0
    for cx in (8, 23):  # rodas
        for y in range(19, 26):
            for x in range(cx - 3, cx + 4):
                d = math.hypot(x - cx, y - 22)
                if d <= 3.4:
                    p[x, y] = I0 if d > 2.4 else I2 if d > 1 else I3
    if full:
        rng = random.Random(5)
        for i in range(9):
            x = 4 + i * 3
            h = 3 + rng.randrange(5)
            crystal(p, x, 8, h, VIOLET, rng.choice((-1, 0, 1)))
        for x in range(3, 29):
            if p[x, 7][3] == 0:
                p[x, 7] = V0
    save(im, 'sprites', 'props', 'mine_cart.png' if full else 'mine_cart_empty.png')


def crates() -> None:
    """Pilha de caixotes de explosivos feitos com o minério raro: madeira,
    faixas de perigo amarelas e o símbolo da bomba em violeta."""
    im = Image.new('RGBA', (44, 34))
    p = im.load()

    def crate(x0: int, y0: int, w: int, h: int) -> None:
        box(p, x0, y0, x0 + w - 1, y0 + h - 1, W2, W0)
        rect(p, x0 + 1, y0 + 1, x0 + w - 2, y0 + 1, W4)
        for x in range(x0 + 1, x0 + w - 1):  # faixa de perigo
            p[x, y0 + 3] = HAZ if ((x - x0) // 2) % 2 == 0 else R0
        # bomba: círculo violeta com pavio
        cx, cy = x0 + w // 2, y0 + h // 2 + 2
        for y in range(cy - 3, cy + 4):
            for x in range(cx - 3, cx + 4):
                if math.hypot(x - cx, y - cy) <= 3.2:
                    p[x, y] = V1 if math.hypot(x - cx + 1, y - cy + 1) > 1.5 else V3
        p[cx + 2, cy - 4] = W0
        p[cx + 3, cy - 5] = AMBER
    crate(0, 14, 20, 20)
    crate(20, 18, 22, 16)
    crate(9, 0, 18, 14)
    save(im, 'sprites', 'props', 'mine_crates.png')


def crystals(name: str, cols) -> None:
    im = Image.new('RGBA', (18, 16))
    p = im.load()
    crystal(p, 5, 15, 9, cols, -1)
    crystal(p, 10, 15, 13, cols, 1)
    crystal(p, 14, 15, 6, cols, 1)
    for x in range(2, 17):  # base de rocha
        p[x, 15] = R1
    save(im, 'sprites', 'props', name)


def headframe() -> None:
    """Torre de madeira da boca do poço (polia no alto), 64x112."""
    im = Image.new('RGBA', (64, 112))
    p = im.load()
    for y in range(18, 112):  # pernas inclinadas
        t = (y - 18) / 94.0
        for leg in (0, 1):
            x = int(26 - t * 22) if leg == 0 else int(37 + t * 22)
            for dx in range(3):
                p[x + dx, y] = (W0, W3, W1)[dx]
    for y in (40, 70, 100):  # travessas
        t = (y - 18) / 94.0
        xa, xb = int(26 - t * 22), int(37 + t * 22)
        rect(p, xa + 2, y, xb, y + 2, W2)
        rect(p, xa + 2, y, xb, y, W4)
        rect(p, xa + 2, y + 3, xb, y + 3, W0)
    for i in range(30):  # X
        y = 42 + i
        t1 = (y - 18) / 94.0
        xa, xb = int(26 - t1 * 22) + 3, int(37 + t1 * 22)
        x = xa + (xb - xa) * i // 29
        x2 = xb - (xb - xa) * i // 29
        p[x, y] = W1
        p[x2, y] = W1
    # polia
    for y in range(4, 22):
        for x in range(23, 41):
            d = math.hypot(x - 31.5, y - 12.5)
            if d <= 8.5:
                p[x, y] = I0 if d > 7.5 else I2 if d > 6 else I1 if d > 2 else I3
    rect(p, 20, 20, 43, 23, W2)
    rect(p, 20, 20, 43, 20, W4)
    rect(p, 31, 23, 32, 111, I1)  # cabo
    save(im, 'sprites', 'props', 'mine_headframe.png')


def sign() -> None:
    """Placa da mina: picareta cruzada e a seta (24x32, poste incluso)."""
    im = Image.new('RGBA', (24, 32))
    p = im.load()
    rect(p, 11, 14, 12, 31, W1)
    p[11, 14] = W3
    box(p, 0, 0, 23, 15, W2, W0)
    rect(p, 1, 1, 22, 1, W4)
    for i in range(10):  # picareta
        p[7 + i, 3 + i] = I3 if i else I2
    for x in range(5, 12):
        p[x, 4 - (x - 8) // 3 if x < 8 else 3] = I2
    for i in range(9):  # cabo
        p[16 - i, 4 + i] = W4
    crystal(p, 20, 13, 5, VIOLET)
    save(im, 'sprites', 'props', 'mine_sign.png')


def cable() -> None:
    im = Image.new('RGBA', (4, 8))
    p = im.load()
    for y in range(8):
        p[1, y] = I0
        p[2, y] = I2 if y % 4 < 2 else I1
    save(im, 'sprites', 'props', 'mine_cable.png')


def elevator() -> None:
    """Gaiola do elevador de carga: plataforma de 48 px (16 px de grade
    embaixo) e grades dos lados; o topo da plataforma fica na linha 48."""
    im = Image.new('RGBA', (48, 64))
    p = im.load()
    box(p, 0, 48, 47, 55, I1, I0)
    rect(p, 1, 49, 46, 49, I3)
    for x in range(2, 46, 4):
        rect(p, x, 51, x + 1, 54, I0)
    rect(p, 4, 56, 43, 58, HAZ)
    for x in range(4, 44, 4):
        p[x, 57] = I0
        p[x + 1, 58] = I0
    rect(p, 6, 59, 41, 61, I0)
    for x in (1, 46):  # colunas da gaiola
        rect(p, x - 1, 0, x, 47, I2)
        p[x - 1 if x > 1 else x, 0] = I3
    rect(p, 0, 0, 47, 2, I1)
    rect(p, 0, 0, 47, 0, I3)
    for y in (12, 24, 36):
        for x in range(2, 46):
            if x % 2 == 0:
                p[x, y] = I1
    rect(p, 22, 0, 25, 1, I0)  # argola do cabo
    save(im, 'sprites', 'props', 'mine_elevator.png')


# ---------------------------------------------------------------------------
# Fundos
# ---------------------------------------------------------------------------
FAR_W, FAR_H = 640, 360
FAR_TOP = (14, 11, 14)


def far_background() -> None:
    """Fundo da caverna por código (repete na horizontal): paredes ao longe
    em camadas, escoras e lampiõezinhos, brilhos do minério raro."""
    rng = random.Random(7)
    im = Image.new('RGBA', (FAR_W, FAR_H), (*FAR_TOP, 255))
    p = im.load()
    for y in range(FAR_H):  # degradê vertical: mais claro no meio (poeira iluminada)
        t = 1.0 - abs(y - FAR_H * 0.55) / (FAR_H * 0.55)
        c = tuple(int(a + (b - a) * max(t, 0) * 0.7) for a, b in zip(FAR_TOP, (40, 32, 34)))
        for x in range(FAR_W):
            p[x, y] = (*c, 255)
    # duas camadas de silhueta de rocha (teto e chão irregulares)
    for layer, (col, amp, base_top, base_bot) in enumerate((((26, 21, 24), 26, 70, 280),
                                                            ((20, 16, 19), 18, 40, 310))):
        ph = rng.random() * 6
        for x in range(FAR_W):
            a = 2 * math.pi * x / FAR_W
            top = base_top + amp * math.sin(a * 3 + ph) + 10 * math.sin(a * 11 + ph * 2)
            bot = base_bot + amp * 0.6 * math.sin(a * 4 + ph * 1.5) + 6 * math.sin(a * 13)
            for y in range(0, int(top)):
                p[x, y] = (*col, 255)
            for y in range(int(bot), FAR_H):
                p[x, y] = (*col, 255)
            if layer == 0:
                for y in (int(top), int(bot)):
                    if 0 <= y < FAR_H:
                        p[x, y] = (44, 36, 36, 255)
    # estalactites
    for _ in range(40):
        x = rng.randrange(FAR_W)
        h = rng.randrange(10, 40)
        w = rng.randrange(2, 5)
        y0 = 40
        while y0 < FAR_H and p[x, y0][:3] == (20, 16, 19):
            y0 += 1
        for i in range(h):
            ww = max(0, w - i * w // h)
            for dx in range(-ww, ww + 1):
                if 0 <= x + dx < FAR_W and y0 + i < FAR_H:
                    p[x + dx, y0 + i] = (22, 18, 21, 255)
    # escoras de madeira ao longe e lampiõezinhos
    for i in range(6):
        x0 = 40 + i * 107 + rng.randrange(-10, 10)
        top, bot = 120 + rng.randrange(-15, 15), 262 + rng.randrange(-8, 8)
        for y in range(top, bot):
            for xx in (x0, x0 + 46):
                p[xx, y] = (46, 32, 24, 255)
                p[xx + 1, y] = (34, 24, 18, 255)
        for x in range(x0 - 3, x0 + 50):
            p[x % FAR_W, top] = (56, 40, 28, 255)
            p[x % FAR_W, top + 1] = (34, 24, 18, 255)
        lx = x0 + 23
        for y in range(top + 2, top + 8):
            p[lx, y] = (40, 34, 34, 255)
        for y in range(top + 8, top + 12):
            for x in range(lx - 1, lx + 2):
                p[x, y] = (230, 160, 70, 255)
        for y in range(top - 6, top + 28):  # halo
            for x in range(lx - 18, lx + 19):
                d = math.hypot(x - lx, y - (top + 10)) / 18.0
                if d < 1.0 and 0 <= x < FAR_W:
                    r, g, b, a = p[x, y]
                    k = 0.35 * (1.0 - d) ** 2
                    p[x, y] = (int(r + (200 - r) * k), int(g + (120 - g) * k), int(b + (60 - b) * k), 255)
        for x in range(x0 - 8, x0 + 56):  # trilho ao longe
            p[x % FAR_W, bot - 1] = (60, 56, 60, 255)
    # brilhos do minério raro nas paredes
    for _ in range(70):
        x, y = rng.randrange(FAR_W), rng.randrange(FAR_H)
        if p[x, y][:3] in ((26, 21, 24), (20, 16, 19)):
            p[x, y] = (120, 70, 190, 255) if rng.random() < 0.7 else (70, 170, 180, 255)
    save(im, 'backgrounds', 'mine_far.png')
    print(f'mine_far.png: {FAR_W}x{FAR_H}; cor do alto {im.getpixel((0, 0))}')


def mid_background() -> None:
    """Camada do meio (PixelLab): escurece, tira saturação e amplia 2x."""
    raw = Image.open(os.path.join(BG_REF, 'mid_raw.png')).convert('RGBA')
    p = raw.load()
    for y in range(raw.height):
        for x in range(raw.width):
            r, g, b, a = p[x, y]
            if a < 128:
                p[x, y] = CLEAR
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            glow = v > 0.6 and s > 0.3  # lampiões e cristais continuam vivos
            r2, g2, b2 = colorsys.hsv_to_rgb(h, s * (0.8 if glow else 0.5), v * (0.6 if glow else 0.36))
            p[x, y] = (round(r2 * 255), round(g2 * 255), round(b2 * 255), 255)
    box = raw.getbbox()
    raw = raw.crop((0, box[1], raw.width, box[3]))
    out = raw.resize((raw.width * 2, raw.height * 2), Image.NEAREST)
    save(out, 'backgrounds', 'mine_mid.png')
    print(f'mine_mid.png: {out.width}x{out.height}')


if __name__ == '__main__':
    far_background()
    mid_background()
    mine_tileset()
    rail()
    post()
    beam()
    lantern()
    cart(True)
    cart(False)
    crates()
    crystals('mine_crystal_violet.png', VIOLET)
    crystals('mine_crystal_cyan.png', CYAN)
    headframe()
    sign()
    cable()
    elevator()
    print('arte da mina gerada')
