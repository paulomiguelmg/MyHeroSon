"""Desenha por código a arte do arranha-céu (área da Girafa).

Uso: python tools/gen_tower_sprites.py
Saídas:
- my-hero-son/assets/tilesets/tower_tileset.png + tower_tileset.tres: o
  TileSet 16x16 do prédio, com bordas automáticas (terrenos "Aço", "Metal"
  e "Vidro", modo lados) e colisão na camada 1 (world). A última linha do
  atlas tem as paredes do fundo (sem colisão nem terreno).
- my-hero-son/assets/sprites/props/tower_*.png: enfeites (mesa de
  escritório, vaso, arquivo, servidor, duto, andaime, portas do elevador e
  da escada, emblema da organização, caixa d'água, torre de antena,
  ar-condicionado, guarda-corpo, biruta, luzes do heliponto) e o
  helicóptero, que vem da PixelLab (reference/props/tower/helicopter_raw.png)
  e aqui só é escurecido.

Paleta: azul-marinho e verde-azulado (teal) do prédio "corporativo" da
organização do vilão, com detalhes âmbar. Sem vermelho forte (o Miguel é
vermelho); a Girafa é creme e laranja e se destaca no fundo frio.
"""
import os
import random

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets')
REF = os.path.join(os.path.dirname(__file__), '..', 'reference', 'props', 'tower')
TS = 16
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8
CLEAR = (0, 0, 0, 0)

# Aço / concreto polido
K0 = (10, 14, 26, 255)     # contorno
K1 = (20, 28, 44, 255)     # junta / sombra funda
K2 = (30, 41, 60, 255)
K3 = (39, 53, 76, 255)     # concreto polido
K4 = (52, 70, 96, 255)
K5 = (78, 104, 134, 255)   # luz
K6 = (150, 186, 208, 255)  # brilho do perfil de aço
# Detalhes
CYAN = (92, 204, 214, 255)
CYAN_D = (40, 116, 136, 255)
AMBER = (236, 164, 58, 255)
AMBER_L = (255, 226, 150, 255)
AMBER_D = (146, 90, 40, 255)
# Vidro
G0 = (14, 30, 48, 255)
G1 = (22, 44, 66, 255)
G2 = (34, 66, 92, 255)
G3 = (62, 112, 140, 255)
G4 = (128, 188, 206, 255)
# Parede do fundo
W0 = (16, 20, 34, 255)
W1 = (24, 29, 46, 255)
W2 = (30, 36, 56, 255)
W3 = (38, 46, 68, 255)
# Folhas (vaso)
LEAF_D = (30, 74, 66, 255)
LEAF = (48, 108, 90, 255)
LEAF_L = (82, 146, 116, 255)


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


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def steel_fill(px, ox: int, oy: int, rng: random.Random, style: str) -> None:
    """Recheio de concreto polido: placas com junta e pouco ruído."""
    for y in range(TS):
        for x in range(TS):
            c = K3
            r = rng.random()
            if r < 0.05:
                c = K2
            elif r < 0.08 and (x + y) % 2 == 0:
                c = K4
            px[ox + x, oy + y] = c
    if style == 'seam':
        for x in range(TS):
            px[ox + x, oy + 7] = K1
            px[ox + x, oy + 8] = K4
    elif style == 'bolts':
        for bx, by in ((3, 3), (12, 3), (3, 12), (12, 12)):
            px[ox + bx, oy + by] = K5
            px[ox + bx + 1, oy + by + 1] = K1
    elif style == 'vent':
        box(px, ox + 3, oy + 4, ox + 12, oy + 11, K1)
        for y in range(5, 11, 2):
            for x in range(4, 12):
                px[ox + x, oy + y] = K4
    elif style == 'conduit':
        for x in range(TS):
            px[ox + x, oy + 10] = K1
            px[ox + x, oy + 11] = CYAN_D
            px[ox + x, oy + 12] = K1
        px[ox + 7, oy + 11] = CYAN


def steel_cell(px, ox: int, oy: int, mask: int, rng: random.Random, style: str = '') -> None:
    """Célula de aço/concreto polido com perfil de aço onde não há vizinho."""
    steel_fill(px, ox, oy, rng, style)
    top = not mask & UP
    right = not mask & RIGHT
    bottom = not mask & DOWN
    left = not mask & LEFT
    if top:
        for x in range(TS):
            px[ox + x, oy + 0] = K0
            px[ox + x, oy + 1] = K6
            px[ox + x, oy + 2] = K5
            px[ox + x, oy + 3] = K4
            px[ox + x, oy + 4] = K1
        for x in range(2, TS, 8):  # parafusos do perfil
            px[ox + x, oy + 3] = K6
        if style == 'hazard':  # faixa de atenção âmbar
            for x in range(TS):
                c = AMBER if (x // 3) % 2 == 0 else K1
                px[ox + x, oy + 3] = c
                px[ox + x, oy + 4] = AMBER_D if c == AMBER else K0
        elif style == 'lamp':  # filete de luz teal no piso
            for x in range(3, 13):
                px[ox + x, oy + 3] = CYAN
            px[ox + 2, oy + 3] = CYAN_D
            px[ox + 13, oy + 3] = CYAN_D
        elif style == 'grate':
            for x in range(1, TS - 1, 2):
                px[ox + x, oy + 2] = K1
        elif style == 'scuff':
            for x in range(5, 9):
                px[ox + x, oy + 2] = K4
    if left:
        for y in range(TS):
            px[ox + 0, oy + y] = K0
            if not (top and y < 1):
                px[ox + 1, oy + y] = K5 if (top and y < 5) else K4
    if right:
        for y in range(TS):
            px[ox + TS - 1, oy + y] = K0
            if not (top and y < 1):
                px[ox + TS - 2, oy + y] = K4 if (top and y < 3) else K2
    if bottom:
        for x in range(TS):
            px[ox + x, oy + TS - 1] = K0
            px[ox + x, oy + TS - 2] = K1
            px[ox + x, oy + TS - 3] = K2
        for x in (4, 11):  # ferragens por baixo da laje
            px[ox + x, oy + TS - 2] = K5
    if top and left:
        px[ox + 0, oy + 0] = CLEAR
    if top and right:
        px[ox + TS - 1, oy + 0] = CLEAR
    if bottom and left:
        px[ox + 0, oy + TS - 1] = CLEAR
    if bottom and right:
        px[ox + TS - 1, oy + TS - 1] = CLEAR


def glass_cell(px, ox: int, oy: int, mask: int) -> None:
    """Célula de fachada de vidro (sólida): vidro escuro com reflexo em
    diagonal e caixilho de aço nas bordas e a cada 16 px."""
    for y in range(TS):
        for x in range(TS):
            d = (x + y + ox + oy) % 24
            c = G1
            if d in (5, 6):
                c = G3
            elif d in (4, 7, 15):
                c = G2
            elif y > 11:
                c = G0 if (x + y) % 2 else G1
            px[ox + x, oy + y] = c
    # caixilho interno (grade de 16 px)
    for i in range(TS):
        px[ox + i, oy + 0] = K2
        px[ox + 0, oy + i] = K2
    if not mask & UP:
        for x in range(TS):
            px[ox + x, oy + 0] = K0
            px[ox + x, oy + 1] = K6
            px[ox + x, oy + 2] = K4
    if not mask & DOWN:
        for x in range(TS):
            px[ox + x, oy + TS - 1] = K0
            px[ox + x, oy + TS - 2] = K2
    if not mask & LEFT:
        for y in range(TS):
            px[ox + 0, oy + y] = K0
            px[ox + 1, oy + y] = K5
    if not mask & RIGHT:
        for y in range(TS):
            px[ox + TS - 1, oy + y] = K0
            px[ox + TS - 2, oy + y] = K2
    px[ox + 3, oy + 3] = G4  # brilho


def girder_cell(px, ox: int, oy: int, left_end: bool, right_end: bool, lamp: bool) -> None:
    """Viga/passarela de aço de 12 px (topo da célula); resto transparente."""
    H = 12
    for y in range(H):
        for x in range(TS):
            if y == 0 or y == H - 1:
                c = K0
            elif y == 1:
                c = K6
            elif y == 2:
                c = K5
            elif y in (3, 9):
                c = K4
            elif y == 10:
                c = K2
            else:
                c = K1
            px[ox + x, oy + y] = c
    for i in range(5):  # treliça em "V"
        px[ox + i, oy + 4 + i] = K4
        px[ox + 15 - i, oy + 4 + i] = K4
        px[ox + 6 + (i % 2), oy + 4 + i] = K2
    for x in (4, 11):
        px[ox + x, oy + 2] = K6
    if lamp:
        px[ox + 7, oy + 10] = CYAN_D
        px[ox + 8, oy + 10] = CYAN
    if left_end:
        for y in range(H):
            px[ox + 0, oy + y] = K0
            if 0 < y < H - 1:
                px[ox + 1, oy + y] = K5
        px[ox + 0, oy + 0] = CLEAR
    if right_end:
        for y in range(H):
            px[ox + TS - 1, oy + y] = K0
            if 0 < y < H - 1:
                px[ox + TS - 2, oy + y] = K2
        px[ox + TS - 1, oy + 0] = CLEAR


def back_cell(px, ox: int, oy: int, kind: str, rng: random.Random) -> None:
    """Paredes do fundo (sem colisão)."""
    if kind == 'window':  # caixilho de janela: o vidro é transparente (vê a cidade)
        for y in range(TS):
            for x in range(TS):
                px[ox + x, oy + y] = CLEAR
        for i in range(TS):
            px[ox + i, oy + 0] = W0
            px[ox + i, oy + 1] = W2
            px[ox + 0, oy + i] = W0
            px[ox + 1, oy + i] = W2
        return
    for y in range(TS):
        for x in range(TS):
            c = W2
            if kind == 'shaft':
                c = W1 if rng.random() < 0.7 else W2
            elif kind == 'office2' and y in (6, 7):
                c = W3 if y == 6 else W1
            px[ox + x, oy + y] = c
    if kind in ('office', 'office2'):  # painéis verticais
        for y in range(TS):
            px[ox + 0, oy + y] = W1
            px[ox + 1, oy + y] = W3
    elif kind == 'shaft':  # trilho do elevador e parafusos
        for y in range(TS):
            px[ox + 7, oy + y] = W0
            px[ox + 8, oy + y] = W3
        px[ox + 3, oy + 4] = W3
        px[ox + 12, oy + 12] = W3
    elif kind == 'duct':  # grade de ventilação
        box(px, ox + 2, oy + 3, ox + 13, oy + 12, W1, W0)
        for y in range(5, 12, 2):
            for x in range(3, 13):
                px[ox + x, oy + y] = W3
    elif kind == 'baseboard':
        for x in range(TS):
            px[ox + x, oy + 12] = W3
            for y in range(13, TS):
                px[ox + x, oy + y] = W0


## Variações extras: (coluna, linha) -> (máscara, estilo, probabilidade)
TILESET_EXTRAS = {}
for _i, _style in enumerate(('seam', 'bolts', 'vent', 'conduit')):
    TILESET_EXTRAS[(_i, 2)] = (15, _style, 0.05)
for _i, _style in enumerate(('hazard', 'lamp', 'grate', 'scuff')):
    TILESET_EXTRAS[(_i, 3)] = (14, _style, 0.08)
GIRDERS = {
    (0, 4): (True, True, False, ()),
    (1, 4): (True, False, False, ('right_side',)),
    (2, 4): (False, False, False, ('right_side', 'left_side')),
    (3, 4): (False, True, False, ('left_side',)),
    (4, 4): (False, False, True, ('right_side', 'left_side')),
}
## Vidro: máscara m na coluna m % 8, linha 5 + m // 8.
GLASS_ROW = 5
## Paredes do fundo na linha 7 (coluna -> tipo).
BACK_ROW = 7
BACK_KINDS = ['office', 'office2', 'shaft', 'duct', 'baseboard', 'window']
SIDE_BITS = ((UP, 'top_side'), (RIGHT, 'right_side'), (DOWN, 'bottom_side'), (LEFT, 'left_side'))


def tower_tileset() -> None:
    rng = random.Random(23)
    im = Image.new('RGBA', (TS * 8, TS * 8))
    px = im.load()
    for m in range(16):
        steel_cell(px, (m % 8) * TS, (m // 8) * TS, m, rng, 'plain')
    for (cx, cy), (m, style, _p) in TILESET_EXTRAS.items():
        steel_cell(px, cx * TS, cy * TS, m, rng, style)
    for (cx, cy), (le, re, lamp, _n) in GIRDERS.items():
        girder_cell(px, cx * TS, cy * TS, le, re, lamp)
    for m in range(16):
        glass_cell(px, (m % 8) * TS, (GLASS_ROW + m // 8) * TS, m)
    for i, kind in enumerate(BACK_KINDS):
        back_cell(px, i * TS, BACK_ROW * TS, kind, rng)
    save(im, 'tilesets', 'tower_tileset.png')
    tileset_tres()


def tileset_tres() -> None:
    half = TS // 2
    full = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {half}, {-half}, {half})'
    girder = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, 4, {-half}, 4)'
    lines = []

    def tile(cx: int, cy: int, terrain: int, sides, poly: str, prob: float = 1.0) -> None:
        k = f'{cx}:{cy}/0'
        lines.append(f'{k} = 0')
        if prob != 1.0:
            lines.append(f'{k}/probability = {prob}')
        if terrain >= 0:
            lines.append(f'{k}/terrain_set = 0')
            lines.append(f'{k}/terrain = {terrain}')
        if poly:
            lines.append(f'{k}/physics_layer_0/polygon_0/points = {poly}')
        for side in sides:
            lines.append(f'{k}/terrains_peering_bit/{side} = {terrain}')

    for m in range(16):
        tile(m % 8, m // 8, 0, [n for b, n in SIDE_BITS if m & b], full)
    for (cx, cy), (m, _style, p) in TILESET_EXTRAS.items():
        tile(cx, cy, 0, [n for b, n in SIDE_BITS if m & b], full, p)
    for (cx, cy), (_le, _re, lamp, sides) in GIRDERS.items():
        tile(cx, cy, 1, sides, girder, 0.2 if lamp else 1.0)
    for m in range(16):
        tile(m % 8, GLASS_ROW + m // 8, 2, [n for b, n in SIDE_BITS if m & b], full)
    for i in range(len(BACK_KINDS)):
        tile(i, BACK_ROW, -1, [], '')
    text = '\n'.join([
        '[gd_resource type="TileSet" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://assets/tilesets/tower_tileset.png" id="1_tex"]',
        '',
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_tower"]',
        'texture = ExtResource("1_tex")',
        *lines,
        '',
        '[resource]',
        'physics_layer_0/collision_layer = 1',
        'physics_layer_0/collision_mask = 0',
        'terrain_set_0/mode = 2',
        'terrain_set_0/terrain_0/name = "Aço"',
        'terrain_set_0/terrain_0/color = Color(0.3, 0.45, 0.6, 1)',
        'terrain_set_0/terrain_1/name = "Metal"',
        'terrain_set_0/terrain_1/color = Color(0.85, 0.55, 0.2, 1)',
        'terrain_set_0/terrain_2/name = "Vidro"',
        'terrain_set_0/terrain_2/color = Color(0.35, 0.75, 0.8, 1)',
        'sources/0 = SubResource("TileSetAtlasSource_tower")',
        '',
    ])
    path = os.path.join(ROOT, 'tilesets', 'tower_tileset.tres')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


# ---------------------------------------------------------------------------
# Enfeites (todos com os pés/base na última linha, salvo dito o contrário)
# ---------------------------------------------------------------------------
def desk() -> None:
    im = Image.new('RGBA', (48, 32))
    p = im.load()
    box(p, 2, 18, 45, 21, K4)                 # tampo
    rect(p, 3, 19, 44, 19, K5)
    box(p, 4, 21, 7, 31, K2)                  # pés
    box(p, 32, 21, 43, 31, K2)                # gaveteiro
    rect(p, 33, 25, 42, 25, K1)
    rect(p, 36, 23, 39, 23, K5)
    rect(p, 36, 28, 39, 28, K5)
    box(p, 12, 4, 31, 16, K1)                 # monitor
    for y in range(5, 16):
        for x in range(13, 31):
            p[x, y] = CYAN_D if (x + y) % 5 else CYAN
    for y in (7, 10, 13):                     # linhas de texto na tela
        rect(p, 15, y, 15 + (y * 3) % 12, y, G4)
    rect(p, 20, 16, 23, 17, K0)               # pé do monitor
    rect(p, 18, 17, 25, 17, K2)
    box(p, 34, 14, 41, 17, K3)                # teclado/papéis
    save(im, 'sprites', 'props', 'tower_desk.png')


def plant() -> None:
    im = Image.new('RGBA', (20, 32))
    p = im.load()
    box(p, 5, 22, 14, 31, K3)                 # vaso
    rect(p, 6, 23, 13, 23, K5)
    rng = random.Random(5)
    for i in range(70):
        a = rng.uniform(-1.3, 1.3)
        r = rng.uniform(2, 10)
        import math
        x = int(10 + math.sin(a) * r)
        y = int(21 - math.cos(a) * r * 1.6)
        if 0 <= x < 20 and 0 <= y < 22:
            p[x, y] = LEAF if rng.random() < 0.6 else (LEAF_L if y < 12 else LEAF_D)
    save(im, 'sprites', 'props', 'tower_plant.png')


def cabinet() -> None:
    im = Image.new('RGBA', (18, 34))
    p = im.load()
    box(p, 0, 0, 17, 33, K3)
    for y0 in (2, 12, 22):
        box(p, 2, y0, 15, y0 + 8, K4, K1)
        rect(p, 6, y0 + 3, 11, y0 + 3, K6)
    save(im, 'sprites', 'props', 'tower_cabinet.png')


def server() -> None:
    """Rack de servidores (24x48) com luzes; dois quadros (piscando)."""
    im = Image.new('RGBA', (48, 48))
    for f in range(2):
        ox = f * 24
        p = im.load()
        box(p, ox + 1, 0, ox + 22, 47, K1)
        for i, y in enumerate(range(3, 44, 5)):
            box(p, ox + 3, y, ox + 20, y + 3, K3, K0)
            on = (i + f) % 3 != 0
            p[ox + 5, y + 1] = CYAN if on else CYAN_D
            p[ox + 7, y + 1] = AMBER if (i * 7 + f) % 4 == 0 else K2
            rect(p, ox + 11, y + 2, ox + 18, y + 2, K2)
    save(im, 'sprites', 'props', 'tower_server.png')


def duct() -> None:
    """Duto de ar (32x16, repete na horizontal)."""
    im = Image.new('RGBA', (32, 16))
    p = im.load()
    rect(p, 0, 1, 31, 14, K3)
    rect(p, 0, 0, 31, 0, K0)
    rect(p, 0, 15, 31, 15, K0)
    rect(p, 0, 2, 31, 3, K5)
    rect(p, 0, 12, 31, 13, K2)
    for x in (0, 1):  # junta com rebites
        rect(p, x, 1, x, 14, K1 if x == 0 else K4)
    for y in (4, 11):
        p[3, y] = K6
    save(im, 'sprites', 'props', 'tower_duct.png')


def scaffold() -> None:
    """Andaime (32x32, repete nas duas direções): tubos e travessas."""
    im = Image.new('RGBA', (32, 32))
    p = im.load()
    for y in range(32):
        for x in (1, 2):
            p[x, y] = K0 if x == 1 else K5
        p[3, y] = K2
    for x in range(32):
        p[x, 0] = K0
        p[x, 1] = K5
        p[x, 2] = K2
    for i in range(4, 31):  # diagonal
        p[i, i] = K4
        p[i, i - 1] = K0
    save(im, 'sprites', 'props', 'tower_scaffold.png')


def elevator_door() -> None:
    """Porta de elevador (40x56; a área da porta é 16x48 no meio)."""
    im = Image.new('RGBA', (40, 56))
    p = im.load()
    box(p, 0, 4, 39, 55, K4)                  # batente
    box(p, 4, 8, 35, 55, K2)
    rect(p, 19, 9, 20, 55, K0)                # vão entre as folhas
    rect(p, 5, 9, 6, 55, K3)
    rect(p, 21, 9, 22, 55, K3)
    box(p, 14, 0, 25, 5, K1)                  # indicador de andar
    rect(p, 17, 2, 22, 3, AMBER)
    p[20, 2] = AMBER_L
    save(im, 'sprites', 'props', 'tower_elevator_door.png')


def stair_door() -> None:
    """Porta corta-fogo da escada (32x56) com placa teal em cima."""
    im = Image.new('RGBA', (32, 56))
    p = im.load()
    box(p, 3, 6, 28, 55, K3)
    box(p, 6, 9, 25, 55, K2)
    box(p, 11, 14, 20, 24, G2)                # janelinha
    p[12, 15] = G4
    rect(p, 20, 34, 24, 35, K6)               # barra antipânico
    box(p, 8, 0, 23, 5, CYAN_D)               # placa de saída (seta para cima)
    for i in range(3):
        rect(p, 15 - i, 2 + i, 16 + i, 2 + i, CYAN)
    save(im, 'sprites', 'props', 'tower_stair_door.png')


def emblem() -> None:
    """Emblema da organização do vilão (48x40): hexágono com um olho
    estilizado em teal, em placa escura. Sem nome (é decisão de história)."""
    im = Image.new('RGBA', (48, 40))
    p = im.load()
    box(p, 0, 0, 47, 39, K1)
    rect(p, 1, 1, 46, 1, K4)
    cx, cy = 23.5, 19.5
    for y in range(40):
        for x in range(48):
            dx, dy = abs(x - cx), abs(y - cy)
            hexd = max(dx * 0.866 + dy * 0.5, dy)
            if 13 <= hexd < 15:
                p[x, y] = CYAN
            elif 11 <= hexd < 13:
                p[x, y] = CYAN_D
            eye = (dx / 9.0) ** 2 + (dy / 4.5) ** 2
            if 0.75 <= eye < 1.0:
                p[x, y] = CYAN
            elif dx * dx + dy * dy <= 5:
                p[x, y] = AMBER
    save(im, 'sprites', 'props', 'tower_emblem.png')


def water_tank() -> None:
    """Caixa d'água do poleiro esquerdo da arena (112x200): tanque em cima
    do deque (linha 72 = topo do poleiro) e pernas de treliça até o chão."""
    W, H, DECK = 112, 200, 72
    im = Image.new('RGBA', (W, H))
    p = im.load()
    # tanque (cilindro de lado) com cinta e escada
    for y in range(8, DECK):
        for x in range(14, 98):
            t = (x - 14) / 83.0
            c = K2 if t > 0.7 else K3 if t > 0.25 else K4
            if t < 0.12:
                c = K5
            p[x, y] = c
    for x in range(14, 98):  # tampa cônica
        for y in range(2, 9):
            if abs(x - 56) < 42 - (8 - y) * 4:
                p[x, y] = K4 if y > 4 else K5
    for y in range(2, DECK):
        for x in range(10, 102):
            if p[x, y][3] and (p[x - 1, y][3] == 0 or p[x + 1, y][3] == 0 or p[x, y - 1][3] == 0):
                p[x, y] = K0
    for y in (26, 50):
        rect(p, 14, y, 97, y, K1)
        rect(p, 14, y + 1, 97, y + 1, K5)
    for y in range(12, DECK, 4):  # escada
        rect(p, 80, y, 86, y, K1)
    rect(p, 80, 12, 80, DECK - 1, K0)
    rect(p, 86, 12, 86, DECK - 1, K0)
    rect(p, 30, 36, 46, 40, AMBER_D)        # placa
    rect(p, 32, 37, 44, 39, AMBER)
    # deque
    box(p, 0, DECK, W - 1, DECK + 9, K4)
    rect(p, 1, DECK + 1, W - 2, DECK + 1, K6)
    # pernas e travessas (deixam ver através)
    for lx in (10, W - 14):
        rect(p, lx, DECK + 10, lx + 3, H - 1, K2)
        rect(p, lx, DECK + 10, lx, H - 1, K0)
        rect(p, lx + 3, DECK + 10, lx + 3, H - 1, K0)
    for y0 in range(DECK + 14, H - 10, 38):
        for i in range(W - 28):
            y = y0 + int(i * 30 / (W - 28))
            if y < H:
                p[14 + i, y] = K1
                p[W - 15 - i, y] = K1
    save(im, 'sprites', 'props', 'tower_water_tank.png')


def antenna() -> None:
    """Torre de antena do poleiro direito (112x340): deque na linha 212,
    torre de treliça para cima até o teto e pernas para baixo; luz âmbar."""
    W, H, DECK = 112, 340, 212
    im = Image.new('RGBA', (W, H))
    p = im.load()
    top = 6
    for y in range(top, DECK):
        half = 6 + (y - top) * 26 // (DECK - top)
        for x in (56 - half, 56 + half):
            p[x, y] = K0
            p[x + (1 if x < 56 else -1), y] = K4
    for y0 in range(top + 10, DECK, 16):  # travessas em X
        half0 = 6 + (y0 - top) * 26 // (DECK - top)
        half1 = 6 + (y0 + 16 - top) * 26 // (DECK - top)
        for i in range(17):
            y = y0 + i
            if y >= DECK:
                break
            xa = 56 - half0 + (2 * half1) * i // 16
            xb = 56 + half0 - (2 * half1) * i // 16
            for x in (xa, xb):
                if 0 <= x < W:
                    p[x, y] = K2
        rect(p, 56 - half0, y0, 56 + half0, y0, K3)
    rect(p, 55, 0, 57, top, K4)                 # mastro
    rect(p, 54, 0, 58, 1, AMBER)                # luz de aviso (âmbar)
    p[56, 0] = AMBER_L
    for (dx, dy) in ((30, 60), (-34, 110)):     # parabólicas
        cx, cy = 56 + dx, dy
        for y in range(cy - 9, cy + 10):
            for x in range(cx - 6, cx + 6):
                d = ((x - cx) / 6.0) ** 2 + ((y - cy) / 9.0) ** 2
                if d <= 1.0 and ((x >= cx) == (dx > 0)):
                    p[x, y] = K0 if d > 0.7 else K5
        rect(p, min(cx, 56), cy, max(cx, 56), cy, K1)
    box(p, 0, DECK, W - 1, DECK + 9, K4)
    rect(p, 1, DECK + 1, W - 2, DECK + 1, K6)
    for i in range(0, W, 14):
        p[i + 6, DECK + 5] = AMBER
    for lx in (10, W - 14):
        rect(p, lx, DECK + 10, lx + 3, H - 1, K2)
        rect(p, lx, DECK + 10, lx, H - 1, K0)
        rect(p, lx + 3, DECK + 10, lx + 3, H - 1, K0)
    for y0 in range(DECK + 14, H - 10, 38):
        for i in range(W - 28):
            y = y0 + int(i * 30 / (W - 28))
            if y < H:
                p[14 + i, y] = K1
                p[W - 15 - i, y] = K1
    save(im, 'sprites', 'props', 'tower_antenna.png')


def hvac() -> None:
    """Máquina de ar-condicionado do telhado (48x32) com ventoinha."""
    im = Image.new('RGBA', (48, 32))
    p = im.load()
    box(p, 0, 4, 47, 31, K3)
    rect(p, 1, 5, 46, 5, K5)
    for y in range(9, 28, 3):
        rect(p, 4, y, 20, y, K1)
    cx, cy = 34, 17
    for y in range(32):
        for x in range(48):
            d = (x - cx) ** 2 + (y - cy) ** 2
            if d <= 81:
                p[x, y] = K0 if d > 64 else (K1 if (x + y) % 3 else K4)
    rect(p, 33, 16, 35, 18, K5)
    box(p, 8, 0, 18, 4, K2)
    save(im, 'sprites', 'props', 'tower_hvac.png')


def railing() -> None:
    """Guarda-corpo (32x16, repete na horizontal)."""
    im = Image.new('RGBA', (32, 16))
    p = im.load()
    rect(p, 0, 0, 31, 0, K0)
    rect(p, 0, 1, 31, 1, K5)
    rect(p, 0, 2, 31, 2, K0)
    rect(p, 0, 8, 31, 8, K2)
    for x in (2, 18):
        rect(p, x, 3, x + 1, 15, K4)
        rect(p, x, 3, x, 15, K0)
    save(im, 'sprites', 'props', 'tower_railing.png')


def windsock() -> None:
    """Biruta do heliponto (32x56), dois quadros balançando (64x56)."""
    im = Image.new('RGBA', (64, 56))
    p = im.load()
    for f in range(2):
        ox = f * 32
        rect(p, ox + 3, 4, ox + 4, 55, K4)
        rect(p, ox + 2, 4, ox + 2, 55, K0)
        for i in range(24):
            y = 6 + i // 6 + (f * (i // 8))
            h = 6 - i // 6
            for dy in range(h):
                c = AMBER if (i // 6) % 2 == 0 else (200, 196, 180, 255)
                if ox + 5 + i < ox + 32 and y + dy < 56:
                    p[ox + 5 + i, y + dy] = c
            if ox + 5 + i < ox + 32:
                p[ox + 5 + i, y] = K0
    save(im, 'sprites', 'props', 'tower_windsock.png')


def helipad_lights() -> None:
    """Luzes da borda do heliponto (16x4, repete): ponto âmbar a cada 16 px."""
    im = Image.new('RGBA', (16, 4))
    p = im.load()
    rect(p, 6, 1, 9, 3, K0)
    rect(p, 7, 1, 8, 2, AMBER)
    p[7, 1] = AMBER_L
    save(im, 'sprites', 'props', 'tower_helipad_lights.png')


def stairs() -> None:
    """Lance de escada visto de lado (128x128, enfeite do fundo): sobe da
    esquerda para a direita, com corrimão."""
    im = Image.new('RGBA', (128, 128))
    p = im.load()
    for i in range(8):  # degraus de 16x16
        x0, y0 = i * 16, 128 - (i + 1) * 16
        for y in range(y0, 128):
            for x in range(x0, x0 + 16):
                if y - y0 < 3:
                    c = W3 if y - y0 else W0
                elif x - x0 < 1:
                    c = W0
                else:
                    c = W1 if (128 - y) > (x - x0) // 2 + i * 16 - 4 else W2
                p[x, y] = c
    for x in range(128):  # corrimão
        y = 128 - 16 - int(x * 0.98) - 30
        if 0 <= y < 128:
            p[x, y] = K5
            if y + 1 < 128:
                p[x, y + 1] = K1
        if x % 16 == 8:
            for yy in range(max(y + 2, 0), min(y + 30, 128)):
                p[x, yy] = K2
    save(im, 'sprites', 'props', 'tower_stairs.png')


def cable_and_car() -> None:
    """Cabo do elevador (4x16, repete na vertical) e a cabine parada no alto
    do poço (72x64), presa pelo cabo."""
    cable = Image.new('RGBA', (4, 16))
    p = cable.load()
    for y in range(16):
        p[1, y] = K0
        p[2, y] = K4 if y % 4 else K5
    save(cable, 'sprites', 'props', 'tower_cable.png')
    im = Image.new('RGBA', (72, 64))
    p = im.load()
    box(p, 2, 8, 69, 63, K2)
    rect(p, 3, 9, 68, 10, K5)
    box(p, 8, 16, 63, 58, K1)
    rect(p, 35, 16, 36, 58, K0)
    for y in range(18, 57, 6):
        p[12, y] = K3
        p[59, y] = K3
    box(p, 28, 0, 43, 8, K3)                   # roldana
    rect(p, 30, 4, 41, 4, K0)
    rect(p, 33, 60, 38, 61, AMBER)             # luz de emergência
    save(im, 'sprites', 'props', 'tower_elevator_car.png')


def wind_streak() -> None:
    """Risco de vento (24x3), usado pelas partículas da WindZone."""
    im = Image.new('RGBA', (24, 3))
    p = im.load()
    for x in range(24):
        a = int(150 * (x / 23.0))
        p[x, 1] = (190, 220, 230, a)
        if 8 < x < 20:
            p[x, 0] = (190, 220, 230, a // 3)
    save(im, 'sprites', 'effects', 'wind_streak.png')


def catwalk() -> None:
    """Passarela fina (16x8, repete na horizontal): os degraus da arena."""
    im = Image.new('RGBA', (16, 8))
    p = im.load()
    rect(p, 0, 0, 15, 0, K0)
    rect(p, 0, 1, 15, 1, K6)
    rect(p, 0, 2, 15, 2, K5)
    for x in range(16):
        for y in (3, 4, 5):
            p[x, y] = K4 if (x + y) % 3 == 0 else K1
    rect(p, 0, 6, 15, 6, K2)
    rect(p, 0, 7, 15, 7, K0)
    p[8, 6] = CYAN
    save(im, 'sprites', 'props', 'tower_catwalk.png')


def helicopter() -> None:
    """Helicóptero da PixelLab, escurecido e azulado para ficar atrás da ação."""
    src = os.path.join(REF, 'helicopter_raw.png')
    if not os.path.exists(src):
        print('sem helicopter_raw.png; pulando')
        return
    raw = Image.open(src).convert('RGBA')
    bbox = raw.getbbox()
    raw = raw.crop(bbox)
    out = raw.copy()
    p = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = p[x, y]
            if a < 128:
                p[x, y] = CLEAR
                continue
            lum = (r * 0.3 + g * 0.59 + b * 0.11)
            amber = r > 170 and g > 100 and b < 110
            if amber:
                p[x, y] = AMBER
            else:
                k = 0.95
                p[x, y] = (int(lum * 0.55 * k + 10), int(lum * 0.7 * k + 14), int(lum * 0.85 * k + 24), 255)
    save(out, 'sprites', 'props', 'tower_helicopter.png')


BG_REF = os.path.join(os.path.dirname(__file__), '..', 'reference', 'backgrounds', 'tower')
## Camada: (saturação mantida, brilho, cor da neblina, força da neblina)
BG_LAYERS = {
    'far': (0.6, 0.62, (8, 14, 30), 0.22),
    'mid': (0.45, 0.7, (16, 24, 44), 0.45),
}


def backgrounds() -> None:
    """Camadas de fundo da PixelLab (reference/backgrounds/tower/*_raw.png):
    corta as faixas pretas de cima e de baixo, escurece, tira saturação e
    amplia 2x (como o tools/process_background.py, com valores mais escuros:
    o céu do alto do prédio não pode brigar com a ação)."""
    import colorsys
    for layer, (keep_sat, bright, fog, fog_amount) in BG_LAYERS.items():
        raw = Image.open(os.path.join(BG_REF, f'{layer}_raw.png')).convert('RGBA')
        w, h = raw.size
        rows = [y for y in range(h) if len({raw.getpixel((x, y)) for x in range(0, w, 7)}) > 1
                or raw.getpixel((0, y))[3] == 0]
        if layer == 'far':
            raw = raw.crop((0, rows[0], w, rows[-1] + 1))
        p = raw.load()
        for y in range(raw.height):
            for x in range(raw.width):
                r, g, b, a = p[x, y]
                if a < 128:
                    p[x, y] = CLEAR
                    continue
                hh, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                if 0.8 < hh or hh < 0.05:  # topos rosados viram âmbar apagado
                    hh = 0.09
                r2, g2, b2 = colorsys.hsv_to_rgb(hh, s * keep_sat, v * bright)
                rgb = [round(c * 255 + (f - c * 255) * fog_amount) for c, f in zip((r2, g2, b2), fog)]
                p[x, y] = (*rgb, 255)
        out = raw.resize((raw.width * 2, raw.height * 2), Image.NEAREST)
        save(out, 'backgrounds', f'tower_{layer}.png')
        print(f'tower_{layer}.png: {out.width}x{out.height}; cor do alto {out.getpixel((0, 0))}')


if __name__ == '__main__':
    backgrounds()
    tower_tileset()
    desk()
    plant()
    cabinet()
    server()
    duct()
    scaffold()
    elevator_door()
    stair_door()
    emblem()
    water_tank()
    antenna()
    hvac()
    railing()
    windsock()
    helipad_lights()
    stairs()
    catwalk()
    cable_and_car()
    wind_streak()
    helicopter()
    print('arte do arranha-céu gerada')
