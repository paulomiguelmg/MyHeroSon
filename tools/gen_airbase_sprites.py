"""Desenha por código a arte da base aérea (área da Águia).

Uso: python tools/gen_airbase_sprites.py
Saídas:
- my-hero-son/assets/tilesets/airbase_tileset.png + airbase_tileset.tres: o
  TileSet 16x16 da base, com bordas automáticas (terrenos "Pista" e
  "Passarela", modo lados) e colisão na camada 1 (world). As passarelas de
  grade são de mão única (sobe-se por baixo). A última linha do atlas tem
  as paredes do fundo (sem colisão nem terreno): chapa ondulada do hangar,
  treliça, janela e portão do hangar.
- my-hero-son/assets/sprites/props/airbase_*.png: enfeites (cerca, guarita,
  cancela, contêiner, tambores de combustível, holofote e o brilho dele,
  luzes da pista, placa, radar, mastro de treliça, luminária do hangar,
  corrente com gancho, avião de carga e dirigível da PixelLab ajustados).
- my-hero-son/assets/sprites/patrol_drone/patrol_drone.png: o drone de
  patrulha (4 quadros 32x20: hélices em 2 quadros, olho verde; aceso âmbar).
- my-hero-son/assets/backgrounds/airbase_far.png e airbase_mid.png: as
  camadas da PixelLab (reference/backgrounds/airbase/) ajustadas: 2x, um
  pouco mais escuras; as luzes alaranjadas viram âmbar e o céu da camada do
  meio é apagado.

Paleta: azul-aço e grafite à noite, luzes da pista âmbar e verdes. Nada de
vermelho forte (o Miguel é vermelho).
"""
import colorsys
import math
import os
import random

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets')
REF = os.path.join(os.path.dirname(__file__), '..', 'reference')
TS = 16
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8
CLEAR = (0, 0, 0, 0)

# Concreto da pista / chapas de aço
K0 = (12, 16, 26, 255)     # contorno
K1 = (24, 30, 44, 255)
K2 = (34, 42, 58, 255)
K3 = (44, 54, 72, 255)     # recheio
K4 = (58, 70, 90, 255)
K5 = (78, 92, 114, 255)    # topo
K6 = (106, 122, 146, 255)  # brilho da borda
PAINT = (176, 184, 192, 255)   # faixa branca gasta
PAINT_D = (120, 128, 140, 255)
# Ferro da passarela
I0 = (16, 20, 30, 255)
I1 = (44, 52, 66, 255)
I2 = (72, 82, 100, 255)
I3 = (120, 132, 150, 255)
# Luzes
AMBER = (240, 168, 56, 255)
AMBER_L = (255, 226, 150, 255)
AMBER_D = (150, 94, 36, 255)
GREEN = (80, 220, 140, 255)
GREEN_L = (200, 255, 220, 255)
GREEN_D = (30, 110, 70, 255)
# Parede do fundo (hangar)
B0 = (14, 18, 28, 255)
B1 = (22, 28, 40, 255)
B2 = (30, 38, 52, 255)
B3 = (44, 56, 76, 255)
GLASS0 = (18, 30, 48, 255)
GLASS1 = (30, 48, 72, 255)
GLASS2 = (60, 86, 116, 255)


def save(im: Image.Image, *parts: str) -> None:
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


def rect(px, x0: int, y0: int, x1: int, y1: int, c) -> None:
    """Preenche de (x0, y0) até (x1, y1), inclusive."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = c


def box(px, x0: int, y0: int, x1: int, y1: int, fill, edge=K0) -> None:
    rect(px, x0, y0, x1, y1, edge)
    if x1 - x0 > 1 and y1 - y0 > 1:
        rect(px, x0 + 1, y0 + 1, x1 - 1, y1 - 1, fill)


def glow_image(w: int, h: int, color: tuple, alpha: int, cx: float = None, cy: float = None,
               rx: float = None, ry: float = None) -> Image.Image:
    """Mancha de luz (para somar com CanvasItemMaterial add)."""
    g = Image.new('RGBA', (w, h))
    q = g.load()
    cx = (w - 1) / 2 if cx is None else cx
    cy = (h - 1) / 2 if cy is None else cy
    rx = w / 2 if rx is None else rx
    ry = h / 2 if ry is None else ry
    for y in range(h):
        for x in range(w):
            d = math.hypot((x - cx) / rx, (y - cy) / ry)
            if d < 1.0:
                q[x, y] = (*color, int(alpha * (1.0 - d) ** 2))
    return g


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def tarmac_fill(px, ox: int, oy: int, rng: random.Random, style: str) -> None:
    """Recheio: placas de concreto com junta, manchas e parafusos."""
    for y in range(TS):
        for x in range(TS):
            r = rng.random()
            c = K3
            if r < 0.08:
                c = K2
            elif r < 0.13:
                c = K4
            px[ox + x, oy + y] = c
    if style == 'seam':        # junta entre placas
        for y in range(TS):
            px[ox + 7, oy + y] = K1
            px[ox + 8, oy + y] = K4
    elif style == 'rivets':
        for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)):
            px[ox + x, oy + y] = K5
            px[ox + x + 1, oy + y + 1] = K1
    elif style == 'grate':     # grade de dreno
        box(px, ox + 3, oy + 5, ox + 12, oy + 10, K1, K0)
        for x in range(4, 12, 2):
            rect(px, ox + x, oy + 6, ox + x, oy + 9, K0)
    elif style == 'stain':     # mancha de óleo
        for y in range(TS):
            for x in range(TS):
                if math.hypot((x - 8) / 6.0, (y - 9) / 3.5) < 1.0 and rng.random() < 0.85:
                    px[ox + x, oy + y] = K2


def tarmac_cell(px, ox: int, oy: int, mask: int, rng: random.Random, style: str = '') -> None:
    """Célula de concreto com borda iluminada onde não há vizinho."""
    tarmac_fill(px, ox, oy, rng, style if style in ('seam', 'rivets', 'grate', 'stain') else '')
    top = not mask & UP
    right = not mask & RIGHT
    bottom = not mask & DOWN
    left = not mask & LEFT
    if top:
        for x in range(TS):
            px[ox + x, oy + 0] = K0
            px[ox + x, oy + 1] = K6
            px[ox + x, oy + 2] = K5
            px[ox + x, oy + 3] = K5
            px[ox + x, oy + 4] = K4
        for x in (0, 8):  # emenda da placa no piso
            px[ox + x, oy + 2] = K4
            px[ox + x, oy + 3] = K4
        if style == 'dash':  # faixa branca da pista
            rect(px, ox + 2, oy + 2, ox + 13, oy + 3, PAINT)
            rect(px, ox + 2, oy + 4, ox + 13, oy + 4, PAINT_D)
        elif style in ('amber', 'green'):  # luz embutida no piso
            c, cl, cd = (AMBER, AMBER_L, AMBER_D) if style == 'amber' else (GREEN, GREEN_L, GREEN_D)
            rect(px, ox + 6, oy + 1, ox + 9, oy + 1, K0)
            rect(px, ox + 5, oy + 2, ox + 10, oy + 3, cd)
            rect(px, ox + 6, oy + 2, ox + 9, oy + 2, c)
            px[ox + 7, oy + 2] = cl
            px[ox + 8, oy + 2] = cl
        elif style == 'ring':  # argola de amarração
            box(px, ox + 5, oy + 2, ox + 10, oy + 4, K2, K0)
            px[ox + 7, oy + 3] = K6
    if left:
        for y in range(TS):
            px[ox + 0, oy + y] = K0
            if not (top and y < 1):
                px[ox + 1, oy + y] = K5 if (top and y < 5) else K4
    if right:
        for y in range(TS):
            px[ox + TS - 1, oy + y] = K0
            if not (top and y < 1):
                px[ox + TS - 2, oy + y] = K2
    if bottom:
        for x in range(TS):
            px[ox + x, oy + TS - 1] = K0
            px[ox + x, oy + TS - 2] = K1
            px[ox + x, oy + TS - 3] = K2
    if top and left:
        px[ox + 0, oy + 0] = CLEAR
    if top and right:
        px[ox + TS - 1, oy + 0] = CLEAR
    if bottom and left:
        px[ox + 0, oy + TS - 1] = CLEAR
    if bottom and right:
        px[ox + TS - 1, oy + TS - 1] = CLEAR


CATWALK_H = 8


def catwalk_cell(px, ox: int, oy: int, left_end: bool, right_end: bool, lamp: bool) -> None:
    """Passarela de grade (mão única), 8 px no alto da célula, com borda de
    faixas âmbar e grafite e mão-francesa embaixo."""
    for x in range(TS):
        px[ox + x, oy + 0] = I0
        px[ox + x, oy + 1] = I3
        px[ox + x, oy + 2] = AMBER_D if (x // 3) % 2 == 0 else I1
        for y in range(3, CATWALK_H - 1):
            px[ox + x, oy + y] = I0 if (x + y) % 3 == 0 else I1
        px[ox + x, oy + CATWALK_H - 1] = I0
    for y in range(3, CATWALK_H - 1):  # grade: barras verticais
        for x in (3, 7, 11, 15):
            px[ox + x, oy + y] = I2
    for i in range(4):  # mão-francesa
        px[ox + 4 + i, oy + CATWALK_H + i] = I1
        px[ox + 5 + i, oy + CATWALK_H + i] = I0
    if lamp:  # luzinha verde de sinalização embaixo
        px[ox + 12, oy + CATWALK_H] = I0
        px[ox + 11, oy + CATWALK_H + 1] = GREEN
        px[ox + 12, oy + CATWALK_H + 1] = GREEN_L
        px[ox + 13, oy + CATWALK_H + 1] = GREEN
        px[ox + 12, oy + CATWALK_H + 2] = GREEN_D
    if left_end:
        for y in range(CATWALK_H):
            px[ox + 0, oy + y] = I0
        px[ox + 0, oy + 0] = CLEAR
    if right_end:
        for y in range(CATWALK_H):
            px[ox + TS - 1, oy + y] = I0
        px[ox + TS - 1, oy + 0] = CLEAR


def back_cell(px, ox: int, oy: int, kind: str, rng: random.Random) -> None:
    """Paredes do fundo (sem colisão)."""
    if kind in ('hangar', 'hangar2'):  # chapa ondulada (nervuras verticais)
        for y in range(TS):
            for x in range(TS):
                c = (B2, B3, B3, B1)[x % 4]
                if kind == 'hangar2' and rng.random() < 0.06:
                    c = B1
                px[ox + x, oy + y] = c
        if kind == 'hangar2':  # rebites da emenda
            for x in range(1, TS, 4):
                px[ox + x, oy + 7] = B0
                px[ox + x, oy + 8] = B3
    elif kind == 'truss':  # treliça de vigas
        rect(px, ox, oy, ox + TS - 1, oy + TS - 1, B0)
        for i in range(TS):
            px[ox + i, oy + i] = B2
            px[ox + TS - 1 - i, oy + i] = B2
        rect(px, ox, oy, ox + TS - 1, oy + 1, B3)
        rect(px, ox, oy + TS - 2, ox + TS - 1, oy + TS - 1, B3)
        rect(px, ox, oy, ox + 1, oy + TS - 1, B2)
    elif kind == 'window':  # janela do hangar (céu da noite)
        rect(px, ox, oy, ox + TS - 1, oy + TS - 1, GLASS0)
        for y in range(TS):
            for x in range(TS):
                if (x - y) % 11 == 0 and 2 < x < 13:
                    px[ox + x, oy + y] = GLASS1
        if rng.random() < 0.5:
            px[ox + rng.randrange(2, 14), oy + rng.randrange(2, 10)] = GLASS2
        rect(px, ox, oy, ox + TS - 1, oy, B3)
        rect(px, ox, oy, ox, oy + TS - 1, B3)
        rect(px, ox + 7, oy, ox + 8, oy + TS - 1, B1)
    elif kind == 'door':  # portão do hangar: painéis horizontais
        for y in range(TS):
            for x in range(TS):
                c = B2 if y % 8 < 6 else B1
                if y % 8 == 0:
                    c = B3
                px[ox + x, oy + y] = c
        px[ox + 8, oy + 3] = B0


## Variações: (coluna, linha) -> (máscara, estilo, probabilidade)
TILESET_EXTRAS = {}
for _i, _style in enumerate(('seam', 'rivets', 'grate', 'stain')):
    TILESET_EXTRAS[(_i, 2)] = (15, _style, 0.05)
for _i, _style in enumerate(('dash', 'amber', 'green', 'ring')):
    TILESET_EXTRAS[(_i, 3)] = (14, _style, 0.08)
CATWALKS = {
    (0, 4): (True, True, False, ()),
    (1, 4): (True, False, False, ('right_side',)),
    (2, 4): (False, False, False, ('right_side', 'left_side')),
    (3, 4): (False, True, False, ('left_side',)),
    (4, 4): (False, False, True, ('right_side', 'left_side')),
}
BACK_ROW = 5
BACK_KINDS = ['hangar', 'hangar2', 'truss', 'window', 'door']
SIDE_BITS = ((UP, 'top_side'), (RIGHT, 'right_side'), (DOWN, 'bottom_side'), (LEFT, 'left_side'))


def airbase_tileset() -> None:
    rng = random.Random(23)
    im = Image.new('RGBA', (TS * 8, TS * 6))
    px = im.load()
    for m in range(16):
        tarmac_cell(px, (m % 8) * TS, (m // 8) * TS, m, rng)
    for (cx, cy), (m, style, _p) in TILESET_EXTRAS.items():
        tarmac_cell(px, cx * TS, cy * TS, m, rng, style)
    for (cx, cy), (le, re, lamp, _n) in CATWALKS.items():
        catwalk_cell(px, cx * TS, cy * TS, le, re, lamp)
    for i, kind in enumerate(BACK_KINDS):
        back_cell(px, i * TS, BACK_ROW * TS, kind, rng)
    save(im, 'tilesets', 'airbase_tileset.png')
    tileset_tres()


def tileset_tres() -> None:
    half = TS // 2
    full = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {half}, {-half}, {half})'
    walk = (f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {-half + CATWALK_H - 2}, '
            f'{-half}, {-half + CATWALK_H - 2})')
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
    for (cx, cy), (_le, _re, lamp, sides) in CATWALKS.items():
        tile(cx, cy, 1, sides, walk, 0.2 if lamp else 1.0, True)
    for i in range(len(BACK_KINDS)):
        tile(i, BACK_ROW, -1, [], '')
    text = '\n'.join([
        '[gd_resource type="TileSet" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://assets/tilesets/airbase_tileset.png" id="1_tex"]',
        '',
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_airbase"]',
        'texture = ExtResource("1_tex")',
        *lines,
        '',
        '[resource]',
        'physics_layer_0/collision_layer = 1',
        'physics_layer_0/collision_mask = 0',
        'terrain_set_0/mode = 2',
        'terrain_set_0/terrain_0/name = "Pista"',
        'terrain_set_0/terrain_0/color = Color(0.3, 0.36, 0.46, 1)',
        'terrain_set_0/terrain_1/name = "Passarela"',
        'terrain_set_0/terrain_1/color = Color(0.85, 0.6, 0.2, 1)',
        'sources/0 = SubResource("TileSetAtlasSource_airbase")',
        '',
    ])
    path = os.path.join(ROOT, 'tilesets', 'airbase_tileset.tres')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


# ---------------------------------------------------------------------------
# Enfeites (base na última linha, salvo dito o contrário)
# ---------------------------------------------------------------------------
def prop(name: str, im: Image.Image) -> None:
    save(im, 'sprites', 'props', f'airbase_{name}.png')


def fence() -> None:
    """Cerca de tela com arame no alto (repete na horizontal), 32x40."""
    im = Image.new('RGBA', (32, 40))
    p = im.load()
    for y in range(8, 40):  # tela em losango
        for x in range(32):
            if (x + y) % 6 == 0 or (x - y) % 6 == 0:
                p[x, y] = (40, 50, 66, 255)
    for x in range(32):  # cano de cima
        p[x, 8] = I2
        p[x, 9] = I0
    rect(p, 0, 2, 1, 39, I2)  # poste
    p[2, 2] = I0
    for y in range(2, 40):
        p[2, y] = I0
    for i in range(14):  # braço inclinado com arame farpado
        p[2 + i, 2 + i // 3] = I1
    for x in range(0, 32, 3):
        y = 3 + (x % 2)
        p[x, y] = I3
        p[x, y - 1] = I0
    prop('fence', im)


def booth() -> None:
    """Guarita do portão (48x56): janela iluminada âmbar e telhado."""
    im = Image.new('RGBA', (48, 56))
    p = im.load()
    box(p, 2, 8, 45, 55, K2)
    rect(p, 0, 4, 47, 9, K4)
    rect(p, 0, 4, 47, 4, K0)
    rect(p, 0, 9, 47, 9, K0)
    rect(p, 1, 5, 46, 5, K6)
    box(p, 7, 16, 40, 33, AMBER_D, K0)  # janela
    rect(p, 8, 17, 39, 24, AMBER)
    rect(p, 8, 25, 39, 32, (200, 130, 50, 255))
    rect(p, 23, 17, 24, 32, K0)
    for x in range(8, 40, 5):
        p[x, 18] = AMBER_L
    box(p, 14, 38, 33, 55, K1)  # porta
    p[30, 46] = I3
    rect(p, 2, 34, 45, 35, K1)
    for x in range(3, 45, 4):  # faixa âmbar/grafite na base
        rect(p, x, 51, x + 1, 54, AMBER_D)
    prop('booth', im)


def barrier() -> None:
    """Cancela do portão (72x28): poste e braço com faixas âmbar/grafite."""
    im = Image.new('RGBA', (72, 28))
    p = im.load()
    box(p, 2, 6, 11, 27, K3)
    rect(p, 3, 7, 10, 7, K5)
    p[6, 12] = GREEN
    p[7, 12] = GREEN_L
    for x in range(10, 71):  # braço
        c = AMBER if ((x - 10) // 6) % 2 == 0 else K1
        p[x, 9] = K0
        p[x, 10] = c
        p[x, 11] = c
        p[x, 12] = K0
    rect(p, 70, 8, 71, 13, K0)
    prop('barrier', im)


def container() -> None:
    """Contêiner de carga (64x34), azul-aço com faixa âmbar."""
    im = Image.new('RGBA', (64, 34))
    p = im.load()
    box(p, 0, 0, 63, 33, (46, 60, 82, 255))
    for x in range(2, 62):
        for y in range(2, 32):
            p[x, y] = (54, 70, 94, 255) if x % 4 < 2 else (40, 52, 72, 255)
    rect(p, 1, 1, 62, 1, (90, 108, 134, 255))
    rect(p, 1, 32, 62, 32, K1)
    rect(p, 2, 24, 61, 26, AMBER_D)
    rect(p, 2, 25, 61, 25, AMBER)
    for x in (48, 55):  # trincos da porta
        rect(p, x, 4, x, 30, K0)
        rect(p, x - 1, 14, x + 1, 16, I3)
    prop('container', im)


def barrels() -> None:
    """Três tambores de combustível (30x22)."""
    im = Image.new('RGBA', (30, 22))
    p = im.load()
    for x0, y0 in ((0, 4), (10, 4), (20, 4)):
        box(p, x0, y0, x0 + 9, 21, (52, 74, 70, 255))
        rect(p, x0 + 1, y0 + 1, x0 + 2, 20, (80, 106, 100, 255))
        for y in (y0 + 5, y0 + 12):
            rect(p, x0 + 1, y, x0 + 8, y, K0)
        rect(p, x0 + 3, y0 + 7, x0 + 6, y0 + 9, AMBER_D)
    prop('barrels', im)


def floodlight() -> None:
    """Poste de holofote (24x112) e o brilho (cone de luz para baixo)."""
    im = Image.new('RGBA', (24, 112))
    p = im.load()
    rect(p, 10, 14, 13, 111, I1)
    rect(p, 10, 14, 10, 111, I0)
    rect(p, 13, 14, 13, 111, I2)
    for y in range(20, 108, 10):  # degraus da escada
        rect(p, 14, y, 16, y, I2)
    box(p, 2, 2, 21, 12, I1, I0)  # cabeça com 3 lâmpadas
    for x in (5, 11, 17):
        rect(p, x - 1, 8, x + 1, 10, AMBER_L)
        p[x, 9] = (255, 250, 230, 255)
    rect(p, 3, 3, 20, 3, I3)
    rect(p, 6, 104, 17, 111, I0)
    prop('floodlight', im)
    prop('floodlight_glow', glow_image(120, 150, (255, 190, 90), 90, cx=60, cy=6, rx=60, ry=150))


def edge_lights() -> None:
    """Luzes da beira da pista (repete na horizontal, 48x8): âmbar e verde."""
    im = Image.new('RGBA', (48, 8))
    p = im.load()
    for x0, c, cl in ((8, AMBER, AMBER_L), (32, GREEN, GREEN_L)):
        rect(p, x0 - 1, 4, x0 + 1, 7, I1)
        rect(p, x0 - 2, 1, x0 + 2, 3, I0)
        rect(p, x0 - 1, 1, x0 + 1, 2, c)
        p[x0, 1] = cl
    prop('edge_lights', im)
    g = Image.new('RGBA', (48, 24))
    for x0, col in ((8, (255, 180, 70)), (32, (110, 255, 170))):
        g.alpha_composite(glow_image(24, 24, col, 110), (x0 - 12, 0))
    prop('edge_lights_glow', g)


def sign() -> None:
    """Placa com seta e avião (24x36)."""
    im = Image.new('RGBA', (24, 36))
    p = im.load()
    rect(p, 11, 16, 12, 35, I1)
    box(p, 0, 0, 23, 17, (40, 70, 64, 255))
    rect(p, 1, 1, 22, 1, (70, 110, 100, 255))
    # avião pequeno (silhueta clara)
    rect(p, 4, 7, 13, 8, GREEN_L)
    rect(p, 7, 4, 8, 11, GREEN_L)
    rect(p, 12, 5, 12, 10, GREEN_L)
    # seta
    rect(p, 15, 7, 19, 8, AMBER_L)
    p[18, 5] = AMBER_L
    p[18, 6] = AMBER_L
    p[18, 9] = AMBER_L
    p[18, 10] = AMBER_L
    p[20, 7] = AMBER_L
    p[20, 8] = AMBER_L
    prop('sign', im)


def radar() -> None:
    """Antena de radar num poste (40x56)."""
    im = Image.new('RGBA', (40, 56))
    p = im.load()
    rect(p, 18, 22, 21, 55, I1)
    rect(p, 18, 22, 18, 55, I0)
    rect(p, 12, 50, 27, 55, I0)
    for y in range(2, 26):  # prato (elipse inclinada)
        for x in range(4, 36):
            d = math.hypot((x - 20) / 16.0, (y - 13) / 11.0)
            if d < 1.0:
                p[x, y] = I0 if d > 0.85 else (I3 if x < 14 and y < 14 else I2 if d < 0.5 else I1)
    rect(p, 19, 13, 20, 21, I0)
    p[20, 12] = GREEN_L
    prop('radar', im)


def mast() -> None:
    """Mastro de treliça (repete na vertical, 24x16)."""
    im = Image.new('RGBA', (24, 16))
    p = im.load()
    for y in range(16):
        rect(p, 0, y, 1, y, I2)
        rect(p, 22, y, 23, y, I1)
        p[2, y] = I0
        p[21, y] = I0
    for i in range(16):
        x = 2 + int(i * 19 / 15)
        p[x, i] = I1
        p[23 - x, i] = I1
    rect(p, 0, 0, 23, 1, I2)
    prop('mast', im)


def hangar_lamp() -> None:
    """Luminária do hangar (presa pelo meio da borda de cima) e o brilho."""
    im = Image.new('RGBA', (20, 14))
    p = im.load()
    rect(p, 9, 0, 10, 5, I1)
    for y in range(6, 12):  # cúpula
        w = 3 + (y - 6) * 1.2
        for x in range(int(10 - w), int(10 + w)):
            p[x, y] = I1 if y < 11 else I0
    rect(p, 5, 11, 14, 13, AMBER_L)
    rect(p, 7, 12, 12, 13, (255, 250, 230, 255))
    prop('hangar_lamp', im)
    prop('hangar_lamp_glow', glow_image(96, 120, (255, 200, 110), 80, cx=48, cy=4, rx=48, ry=120))


def chain() -> None:
    """Corrente (repete na vertical, 6x8) e o gancho (12x14)."""
    im = Image.new('RGBA', (6, 8))
    p = im.load()
    box(p, 1, 0, 4, 4, CLEAR, I2)
    rect(p, 2, 5, 3, 7, I1)
    prop('chain', im)
    h = Image.new('RGBA', (12, 14))
    q = h.load()
    rect(q, 5, 0, 6, 5, I2)
    for a in range(0, 200, 8):
        t = math.radians(a)
        x = int(round(6 + 4 * math.sin(t)))
        y = int(round(9 + 4 * math.cos(t)))
        if 0 <= x < 12 and 0 <= y < 14:
            q[x, y] = I3 if a < 100 else I1
    q[2, 7] = I3
    prop('hook', h)


def hazard_floor() -> None:
    """Faixa de perigo no chão (repete na horizontal, 16x4)."""
    im = Image.new('RGBA', (16, 4))
    p = im.load()
    for x in range(16):
        for y in range(4):
            p[x, y] = AMBER_D if ((x + y) // 4) % 2 == 0 else K1
    prop('hazard', im)


# ---------------------------------------------------------------------------
# Avião e dirigível (PixelLab, ajustados)
# ---------------------------------------------------------------------------
def recolor_lights(im: Image.Image) -> Image.Image:
    """Luzes magenta/vermelhas viram verdes; amarelas viram âmbar."""
    p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a < 128:
                p[x, y] = CLEAR
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s > 0.45 and v > 0.5 and (h > 0.85 or h < 0.05):
                p[x, y] = GREEN if v < 0.85 else GREEN_L
            elif s > 0.45 and v > 0.5 and 0.05 <= h < 0.2:
                p[x, y] = AMBER if v < 0.9 else AMBER_L
            else:
                p[x, y] = (r, g, b, 255)
    return im


def plane() -> None:
    raw = Image.open(os.path.join(REF, 'props', 'airbase', 'plane_raw.png')).convert('RGBA')
    im = recolor_lights(raw.crop(raw.getbbox()))
    # um pouco mais claro que a noite do fundo, para ler como objeto
    p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a and max(r, g, b) < 110:
                p[x, y] = (min(255, r + 10), min(255, g + 14), min(255, b + 20), 255)
    prop('plane', im)


def airship() -> None:
    raw = Image.open(os.path.join(REF, 'props', 'airbase', 'airship_raw.png')).convert('RGBA')
    im = recolor_lights(raw.crop(raw.getbbox()))
    p = im.load()
    # cabos ligando a gôndola ao balão (a PixelLab deixou um vão)
    cols = [x for x in range(im.width) if any(p[x, y][3] for y in range(im.height * 2 // 3, im.height))]
    if cols:
        g0, g1 = min(cols), max(cols)
        for x in (g0 + 6, g1 - 6):
            y = im.height - 1
            while y > 0 and p[x, y][3] == 0:
                y -= 1
            while y > 0 and p[x, y][3] != 0:
                y -= 1
            while y > 0 and p[x, y][3] == 0:
                p[x, y] = I1
                y -= 1
    prop('airship', im)


# ---------------------------------------------------------------------------
# Drone de patrulha
# ---------------------------------------------------------------------------
def drone() -> None:
    """Drone (4 quadros de 32x20): hélices em 2 quadros; olho verde (patrulha)
    e âmbar (aviso antes do mergulho). Olha para a direita."""
    fw, fh = 32, 20
    im = Image.new('RGBA', (fw * 4, fh))
    p = im.load()
    for f in range(4):
        ox = f * fw
        spin = f % 2
        lit = f >= 2
        # braços e hélices
        rect(p, ox + 4, 6, ox + 27, 6, I1)
        rect(p, ox + 4, 7, ox + 27, 7, I0)
        for hx in (ox + 6, ox + 25):
            rect(p, hx - 1, 3, hx + 1, 6, I0)
            if spin == 0:
                rect(p, hx - 6, 2, hx + 6, 2, I3)
                p[hx - 6, 2] = I2
                p[hx + 6, 2] = I2
            else:
                rect(p, hx - 3, 2, hx + 3, 2, I2)
                p[hx, 1] = I3
        # corpo (casco arredondado)
        for y in range(7, 17):
            for x in range(8, 24):
                d = math.hypot((x - 15.5) / 8.0, (y - 11) / 5.6)
                if d < 1.0:
                    c = K4 if y < 10 else K3
                    if d > 0.82:
                        c = K0
                    p[ox + x, y] = c
        rect(p, ox + 10, 8, ox + 18, 8, K6)
        # olho (lente) virado para a frente/baixo
        eye, eye_l = (AMBER, AMBER_L) if lit else (GREEN, GREEN_L)
        box(p, ox + 17, 11, ox + 22, 14, eye, K0)
        p[ox + 20, 12] = eye_l
        # trem de pouso / antena
        rect(p, ox + 12, 17, ox + 12, 18, I1)
        rect(p, ox + 19, 17, ox + 19, 18, I1)
        rect(p, ox + 11, 19, ox + 13, 19, I0)
        rect(p, ox + 18, 19, ox + 20, 19, I0)
    save(im, 'sprites', 'patrol_drone', 'patrol_drone.png')


# ---------------------------------------------------------------------------
# Fundos
# ---------------------------------------------------------------------------
def amberize(r: int, g: int, b: int) -> tuple:
    """Laranja/vermelho saturado vira âmbar (não briga com o Miguel)."""
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s > 0.35 and v > 0.35 and (h < 0.1 or h > 0.92):
        h = 0.11
    return h, s, v


def adjust(raw: Image.Image, keep_sat: float, bright: float, fog: tuple, fog_amount: float,
           glow_bright: float) -> Image.Image:
    out = raw.copy()
    p = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = p[x, y]
            if a < 128:
                p[x, y] = CLEAR
                continue
            h, s, v = amberize(r, g, b)
            glow = v > 0.6 and s > 0.35
            r2, g2, b2 = colorsys.hsv_to_rgb(h, s * keep_sat, v * (glow_bright if glow else bright))
            rgb = [c * 255 for c in (r2, g2, b2)]
            k = fog_amount * (0.3 if glow else 1.0)
            p[x, y] = (*[round(c + (f - c) * k) for c, f in zip(rgb, fog)], 255)
    return out.resize((out.width * 2, out.height * 2), Image.NEAREST)


def far_background() -> None:
    raw = Image.open(os.path.join(REF, 'backgrounds', 'airbase', 'far_raw.png')).convert('RGBA')
    out = adjust(raw, 0.85, 0.85, (14, 18, 40), 0.12, 0.95)
    save(out, 'backgrounds', 'airbase_far.png')
    print(f'airbase_far.png: {out.width}x{out.height}; cor do alto {out.getpixel((0, 0))}')


def is_sky(c: tuple) -> bool:
    r, g, b, a = c
    return a < 128 or (g > 70 and b > 110 and r < 140)


def mid_background() -> None:
    """Apaga o céu e as nuvens (preenchendo a partir de cima) e escurece."""
    raw = Image.open(os.path.join(REF, 'backgrounds', 'airbase', 'mid_raw.png')).convert('RGBA')
    p = raw.load()
    w, h = raw.size
    seen = set()
    stack = [(x, 0) for x in range(w)]
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h) or not is_sky(p[x, y]):
            continue
        seen.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    for x, y in seen:
        p[x, y] = CLEAR
    # sobras escuras da borda de cima (cantos que a PixelLab pintou)
    for y in range(12):
        for x in range(w):
            if p[x, y][3] and max(p[x, y][:3]) < 16:
                p[x, y] = CLEAR
    bbox = raw.getbbox()
    raw = raw.crop((0, bbox[1], w, bbox[3]))
    out = adjust(raw, 0.55, 0.5, (14, 20, 40), 0.38, 0.85)
    save(out, 'backgrounds', 'airbase_mid.png')
    print(f'airbase_mid.png: {out.width}x{out.height}')


if __name__ == '__main__':
    far_background()
    mid_background()
    airbase_tileset()
    fence()
    booth()
    barrier()
    container()
    barrels()
    floodlight()
    edge_lights()
    sign()
    radar()
    mast()
    hangar_lamp()
    chain()
    hazard_floor()
    plane()
    airship()
    drone()
    print('arte da base aérea gerada')
