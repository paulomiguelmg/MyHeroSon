"""Desenha por código a arte da área "cidade tomada pela selva".

Uso: python tools/gen_jungle_sprites.py
Saídas (em my-hero-son/assets/):
- tilesets/jungle_tileset.png + jungle_tileset.tres: TileSet 16x16 com
  quatro terrenos (modo lados, bordas automáticas no editor) e colisão na
  camada 1 (world):
    0 "Concreto" (concreto rachado com musgo), 1 "Terra" (terra com raízes
    e grama por cima), 2 "Tronco" (casca de árvore, paredes e troncos) e
    3 "Galho" (plataforma fina de mão única: dá para subir por baixo).
- tilesets/jungle_tiles.png: atlas pequeno no formato do GreyboxLayout
  (topo, recheio, plataforma), usado pela arena do Tigre.
- sprites/props/jungle_*: cipós (repetem na vertical), folhagem da frente,
  samambaia, raízes, placa torta, carro tomado por plantas, cogumelos que
  brilham, vaga-lume e a árvore gigante (da PixelLab, escurecida).

Paleta: verdes e azul-petróleo escuros e pouco saturados, para o Miguel
(vermelho) e o Tigre (laranja/âmbar) se destacarem. Sem anti-aliasing.
"""
import math
import os
import random

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets')
REF = os.path.join(os.path.dirname(__file__), '..', 'reference', 'backgrounds', 'jungle_ruins')

TS = 16
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8
CLEAR = (0, 0, 0, 0)

OUTLINE = (10, 18, 20, 255)
## Musgo e grama (borda de cima de concreto e terra).
G0 = (22, 46, 38, 255)
G1 = (34, 68, 50, 255)
G2 = (52, 92, 60, 255)
G3 = (78, 120, 72, 255)
G4 = (112, 150, 88, 255)

## Cada terreno: sombra funda, escuro, base, claro, luz.
PALETTES = {
    'concrete': ((22, 30, 34, 255), (34, 44, 48, 255), (46, 58, 60, 255),
                 (60, 74, 74, 255), (80, 96, 92, 255)),
    'earth': ((22, 22, 20, 255), (32, 30, 26, 255), (42, 38, 32, 255),
              (54, 50, 40, 255), (70, 64, 50, 255)),
    'bark': ((16, 24, 22, 255), (26, 36, 30, 255), (36, 48, 38, 255),
             (48, 62, 46, 255), (64, 80, 56, 255)),
}
ROOT_D = (52, 44, 34, 255)
ROOT_L = (78, 66, 48, 255)
REBAR = (86, 70, 60, 255)
GLOW = (150, 220, 170, 255)
GLOW_CORE = (220, 255, 220, 255)


def save(im: Image.Image, *parts: str) -> None:
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


# ---------------------------------------------------------------------------
# Recheios
# ---------------------------------------------------------------------------
def fill(px, ox: int, oy: int, rng: random.Random, kind: str, style: str) -> None:
    deep, dark, base, light, shine = PALETTES[kind]
    for y in range(TS):
        for x in range(TS):
            c = base
            r = rng.random()
            if kind == 'bark':
                # veios verticais da casca, ondulando devagar (sulco escuro,
                # sombra, base, luz); 6 px por veio, emenda na vertical
                wave = int(round(1.2 * math.sin((y + ox) * math.pi / 8)))
                col = (x + wave) % 6
                c = deep if col == 0 else dark if col == 1 else light if col == 3 else \
                    shine if col == 4 and r < 0.25 else base
            elif r < 0.07:
                c = dark
            elif r < 0.11 and (x + y) % 2 == 0:
                c = light
            px[ox + x, oy + y] = c
    if kind == 'concrete':
        # placas de concreto desencontradas
        for x in range(TS):
            px[ox + x, oy + 11] = dark
        px[ox + 6, oy + 2] = dark
        for y in range(11):
            if y % 3:
                px[ox + 6, oy + y] = dark
    elif kind == 'earth':
        for _ in range(3):  # pedrinhas
            x, y = rng.randrange(1, 14), rng.randrange(1, 14)
            px[ox + x, oy + y] = light
            px[ox + x + 1, oy + y] = shine
            px[ox + x, oy + y + 1] = dark
    if style == 'crack':
        x, y = rng.randrange(3, 12), 1
        for _ in range(rng.randint(6, 10)):
            if 0 <= x < TS and y < TS:
                px[ox + x, oy + y] = deep
            x += rng.choice((-1, 0, 1))
            y += 1
    elif style == 'root':  # raiz atravessando
        y = rng.randrange(4, 11)
        for x in range(TS):
            px[ox + x, oy + y] = ROOT_D
            px[ox + x, oy + y - 1] = ROOT_L if x % 4 else ROOT_D
            if x % 5 == 2:
                y += rng.choice((-1, 1))
                y = max(3, min(12, y))
    elif style == 'moss':
        for _ in range(12):
            x, y = rng.randrange(0, TS), rng.randrange(0, TS)
            px[ox + x, oy + y] = G1 if rng.random() < 0.6 else G2
    elif style == 'rebar':
        for x in range(4, 12):
            px[ox + x, oy + 7] = deep
            px[ox + x, oy + 8] = REBAR if x % 2 else deep
    elif style == 'knot':  # nó da casca
        for y in range(5, 11):
            for x in range(5, 11):
                d = (x - 7.5) ** 2 + (y - 7.5) ** 2
                if d <= 9:
                    px[ox + x, oy + y] = deep if d <= 3 else light if d >= 7 else dark
    elif style == 'mushroom':  # cogumelinhos que brilham
        for x0 in (4, 9):
            px[ox + x0, oy + 9] = GLOW
            px[ox + x0 + 1, oy + 9] = GLOW_CORE
            px[ox + x0, oy + 10] = deep
            px[ox + x0 + 1, oy + 10] = deep


# ---------------------------------------------------------------------------
# Bordas
# ---------------------------------------------------------------------------
def edges(px, ox: int, oy: int, mask: int, rng: random.Random, kind: str, style: str) -> None:
    deep, dark, base, light, shine = PALETTES[kind]
    top = not mask & UP
    right = not mask & RIGHT
    bottom = not mask & DOWN
    left = not mask & LEFT
    if top:
        if kind == 'bark':
            # topo de tronco cortado: anéis claros
            for x in range(TS):
                px[ox + x, oy + 0] = OUTLINE
                px[ox + x, oy + 1] = shine if x % 3 else light
                px[ox + x, oy + 2] = light
                px[ox + x, oy + 3] = dark
        else:
            # tapete de grama/musgo, com fiapos irregulares em cima
            for x in range(TS):
                h = 1 + int(rng.random() < 0.35)
                for y in range(0, 6):
                    c = None
                    if y < 2 - h + 1:
                        c = CLEAR
                    elif y == 2 - h + 1:
                        c = OUTLINE
                    elif y == 2:
                        c = G4 if rng.random() < 0.5 else G3
                    elif y == 3:
                        c = G3 if rng.random() < 0.6 else G2
                    elif y == 4:
                        c = G2 if kind == 'earth' or rng.random() < 0.5 else G1
                    else:
                        c = G1 if rng.random() < 0.5 else dark
                    px[ox + x, oy + y] = c
            # gotas de musgo escorrendo
            for x in range(1, TS - 1, 5 + rng.randrange(0, 3)):
                for y in range(6, 6 + rng.randrange(1, 4)):
                    px[ox + x, oy + y] = G1
            if style == 'tuft':  # tufo de capim mais alto
                for x, y in ((5, 1), (6, 0), (7, 1), (9, 0), (10, 1)):
                    px[ox + x, oy + y] = G3
                    px[ox + x, oy + y + 1] = G2
            elif style == 'flower':  # florzinha azul-clara
                px[ox + 8, oy + 0] = (150, 190, 220, 255)
                px[ox + 8, oy + 1] = G2
                px[ox + 3, oy + 1] = (190, 210, 230, 255)
    if left:
        for y in range(TS):
            if px[ox + 0, oy + y][3] == 0 or px[ox + 1, oy + y] == OUTLINE:
                continue
            px[ox + 0, oy + y] = OUTLINE
            if y > 5 or not top:
                px[ox + 1, oy + y] = light if kind != 'bark' else dark
        if kind != 'bark':  # musgo descendo pela lateral
            for y in range(4, 4 + rng.randrange(3, 9)):
                px[ox + 1, oy + y] = G1 if y % 2 else G2
    if right:
        for y in range(TS):
            if px[ox + TS - 1, oy + y][3] == 0 or px[ox + TS - 2, oy + y] == OUTLINE:
                continue
            px[ox + TS - 1, oy + y] = OUTLINE
            if y > 5 or not top:
                px[ox + TS - 2, oy + y] = deep
                px[ox + TS - 3, oy + y] = dark
    if bottom:
        for x in range(TS):
            px[ox + x, oy + TS - 1] = OUTLINE
            px[ox + x, oy + TS - 2] = deep
        # raízes e fiapos de musgo pendurados por baixo
        for x in (3, 11):
            px[ox + x, oy + TS - 1] = ROOT_D if kind != 'concrete' else G1
    # cantos arredondados
    if top and left:
        px[ox + 0, oy + 2] = CLEAR
        px[ox + 0, oy + 3] = OUTLINE
    if top and right:
        px[ox + TS - 1, oy + 2] = CLEAR
        px[ox + TS - 1, oy + 3] = OUTLINE
    if bottom and left:
        px[ox + 0, oy + TS - 1] = CLEAR
    if bottom and right:
        px[ox + TS - 1, oy + TS - 1] = CLEAR


def solid_cell(px, ox: int, oy: int, mask: int, rng: random.Random, kind: str, style: str = '') -> None:
    fill(px, ox, oy, rng, kind, style)
    edges(px, ox, oy, mask, rng, kind, style)


def branch_cell(px, ox: int, oy: int, left_end: bool, right_end: bool, leaves: bool,
                rng: random.Random) -> None:
    """Galho grosso de 9 px (topo da célula), com musgo em cima; o resto é
    transparente. As pontas afinam."""
    deep, dark, base, light, shine = PALETTES['earth']
    for x in range(TS):
        y0, y1 = 0, 9
        if left_end and x < 4:
            y0, y1 = 1 + (3 - x) // 2, 8 - (3 - x) // 2
        if right_end and x > 11:
            y0, y1 = 1 + (x - 12) // 2, 8 - (x - 12) // 2
        for y in range(y0, y1):
            if y == y0:
                c = OUTLINE
            elif y == y0 + 1:
                c = G3 if rng.random() < 0.55 else G2
            elif y == y0 + 2:
                c = light
            elif y == y1 - 1:
                c = OUTLINE
            elif y == y1 - 2:
                c = deep
            else:
                c = base if (x + y) % 4 else dark
            px[ox + x, oy + y] = c
    if leaves:  # tufo de folhas pendurado
        for x, y in ((5, 9), (6, 9), (7, 9), (6, 10), (9, 9), (10, 9), (10, 10), (10, 11), (6, 11)):
            px[ox + x, oy + y] = G2 if (x + y) % 2 else G1
        px[ox + 6, oy + 12] = OUTLINE
        px[ox + 10, oy + 12] = OUTLINE


# ---------------------------------------------------------------------------
# TileSet
# ---------------------------------------------------------------------------
## Terrenos sólidos: nome -> (índice do terreno, linha das 16 máscaras,
## linha das variações). As variações ocupam (0..3, linha) para o recheio
## (máscara 15) e (4..7, linha) para o topo exposto (máscara 14).
TERRAINS = {
    'concrete': (0, 0, 2),
    'earth': (1, 3, 5),
    'bark': (2, 6, 8),
}
FILL_STYLES = {
    'concrete': ('crack', 'rebar', 'root', 'moss'),
    'earth': ('root', 'root', 'crack', 'moss'),
    'bark': ('knot', 'moss', 'knot', 'crack'),
}
TOP_STYLES = {
    'concrete': ('tuft', 'flower', 'crack', 'tuft'),
    'earth': ('tuft', 'flower', 'tuft', 'mushroom'),
    'bark': ('moss', 'knot', 'moss', 'crack'),
}
BRANCH_ROW = 9
BRANCH_TERRAIN = 3
## (coluna, linha do galho) -> (ponta esq., ponta dir., folhas, lados com vizinho)
BRANCHES = {
    (0, BRANCH_ROW): (True, True, False, ()),
    (1, BRANCH_ROW): (True, False, False, ('right_side',)),
    (2, BRANCH_ROW): (False, False, False, ('right_side', 'left_side')),
    (3, BRANCH_ROW): (False, True, False, ('left_side',)),
    (4, BRANCH_ROW): (False, False, True, ('right_side', 'left_side')),
}
VARIANT_PROBABILITY = 0.06
LEAVES_PROBABILITY = 0.25
SIDE_BITS = ((UP, 'top_side'), (RIGHT, 'right_side'), (DOWN, 'bottom_side'), (LEFT, 'left_side'))


def jungle_tileset() -> None:
    rng = random.Random(23)
    im = Image.new('RGBA', (TS * 8, TS * (BRANCH_ROW + 1)))
    px = im.load()
    for kind, (_t, row, var_row) in TERRAINS.items():
        for m in range(16):
            solid_cell(px, (m % 8) * TS, (row + m // 8) * TS, m, rng, kind)
        for i, style in enumerate(FILL_STYLES[kind]):
            solid_cell(px, i * TS, var_row * TS, 15, rng, kind, style)
        for i, style in enumerate(TOP_STYLES[kind]):
            solid_cell(px, (4 + i) * TS, var_row * TS, 14, rng, kind, style)
    for (cx, cy), (le, re, leaves, _n) in BRANCHES.items():
        branch_cell(px, cx * TS, cy * TS, le, re, leaves, rng)
    save(im, 'tilesets', 'jungle_tileset.png')
    jungle_tileset_tres()
    arena_tiles(im)


def jungle_tileset_tres() -> None:
    half = TS // 2
    full = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {half}, {-half}, {half})'
    branch = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, 0, {-half}, 0)'
    lines = []

    def tile(cx: int, cy: int, terrain: int, sides, poly: str, prob: float = 1.0,
             one_way: bool = False) -> None:
        k = f'{cx}:{cy}/0'
        lines.append(f'{k} = 0')
        if prob != 1.0:
            lines.append(f'{k}/probability = {prob}')
        lines.append(f'{k}/terrain_set = 0')
        lines.append(f'{k}/terrain = {terrain}')
        lines.append(f'{k}/physics_layer_0/polygon_0/points = {poly}')
        if one_way:
            lines.append(f'{k}/physics_layer_0/polygon_0/one_way = true')
        for side in sides:
            lines.append(f'{k}/terrains_peering_bit/{side} = {terrain}')

    for kind, (terrain, row, var_row) in TERRAINS.items():
        for m in range(16):
            tile(m % 8, row + m // 8, terrain, [n for b, n in SIDE_BITS if m & b], full)
        for i in range(4):
            tile(i, var_row, terrain, [n for b, n in SIDE_BITS if 15 & b], full, VARIANT_PROBABILITY)
            tile(4 + i, var_row, terrain, [n for b, n in SIDE_BITS if 14 & b], full, VARIANT_PROBABILITY)
    for (cx, cy), (_le, _re, leaves, sides) in BRANCHES.items():
        tile(cx, cy, BRANCH_TERRAIN, sides, branch, LEAVES_PROBABILITY if leaves else 1.0, True)
    text = '\n'.join([
        '[gd_resource type="TileSet" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://assets/tilesets/jungle_tileset.png" id="1_tex"]',
        '',
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_jungle"]',
        'texture = ExtResource("1_tex")',
        *lines,
        '',
        '[resource]',
        'physics_layer_0/collision_layer = 1',
        'physics_layer_0/collision_mask = 0',
        'terrain_set_0/mode = 2',
        'terrain_set_0/terrain_0/name = "Concreto"',
        'terrain_set_0/terrain_0/color = Color(0.4, 0.5, 0.5, 1)',
        'terrain_set_0/terrain_1/name = "Terra"',
        'terrain_set_0/terrain_1/color = Color(0.5, 0.4, 0.25, 1)',
        'terrain_set_0/terrain_2/name = "Tronco"',
        'terrain_set_0/terrain_2/color = Color(0.25, 0.45, 0.3, 1)',
        'terrain_set_0/terrain_3/name = "Galho"',
        'terrain_set_0/terrain_3/color = Color(0.6, 0.75, 0.35, 1)',
        'sources/0 = SubResource("TileSetAtlasSource_jungle")',
        '',
    ])
    path = os.path.join(ROOT, 'tilesets', 'jungle_tileset.tres')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


def arena_tiles(atlas: Image.Image) -> None:
    """Atlas 64x32 no formato do GreyboxLayout: linha 0 = topo, topo,
    recheio, recheio; linha 1 = plataforma fina, plataforma fina."""
    im = Image.new('RGBA', (64, 32))
    earth_row = TERRAINS['earth'][1]

    def cell(cx: int, cy: int) -> Image.Image:
        return atlas.crop((cx * TS, cy * TS, cx * TS + TS, cy * TS + TS))
    # topo: terra com grama, vizinhos dos lados (máscara 14 = 6,1)
    im.paste(cell(14 % 8, earth_row + 14 // 8), (0, 0))
    im.paste(cell(4, TERRAINS['earth'][2]), (16, 0))
    im.paste(cell(15 % 8, earth_row + 1), (32, 0))
    im.paste(cell(0, TERRAINS['earth'][2]), (48, 0))
    im.paste(cell(2, BRANCH_ROW), (0, 16))
    im.paste(cell(4, BRANCH_ROW), (16, 16))
    save(im, 'tilesets', 'jungle_tiles.png')


# ---------------------------------------------------------------------------
# Enfeites
# ---------------------------------------------------------------------------
def outline(im: Image.Image, color=OUTLINE) -> None:
    src = im.copy()
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3]:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3]:
                    px[x, y] = color
                    break


def leaf_blob(px, w: int, h: int, cx: float, cy: float, rx: float, ry: float,
              rng: random.Random, colors) -> None:
    for y in range(h):
        for x in range(w):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d <= 1.0 and rng.random() < 1.15 - d * 0.4:
                shade = 0 if y > cy + ry * 0.3 else 1 if y > cy - ry * 0.2 else 2
                if rng.random() < 0.15:
                    shade = max(0, shade - 1)
                px[x, y] = colors[shade]


def vines() -> None:
    """Cipós de 12 px de largura que repetem na vertical (64 px por volta):
    duas cordas que se trançam, cheias de folhas. Três variações lado a lado."""
    import math
    rng = random.Random(5)
    w, h = 12, 64
    im = Image.new('RGBA', (w * 3, h))
    px = im.load()
    for v in range(3):
        ox = v * w
        phase = v * 1.7
        turns = 1 + v % 2
        for y in range(h):
            for strand in (0, 1):
                x = 5.0 + 2.5 * math.sin(y / h * math.pi * 2 * turns + phase + strand * math.pi)
                xi = int(round(x))
                px[ox + xi, y] = G1 if strand else ROOT_D
                px[ox + xi + 1, y] = G0 if strand else (36, 32, 26, 255)
        for y in range(1, h - 2, 5):  # folhas alternadas
            side = 1 if (y // 5 + v) % 2 else -1
            stem = 5.5 + 2.5 * math.sin(y / h * math.pi * 2 * turns + phase)
            bx = int(round(stem)) + (2 if side > 0 else -1)
            for dx, dy, c in ((0, 0, G2), (side, 0, G3), (2 * side, 0, G3), (side, 1, G2),
                              (2 * side, 1, G1), (3 * side, 0, G2)):
                lx = bx + dx
                if 0 <= lx < w:
                    px[ox + lx, y + dy] = c
    save(im, 'sprites', 'props', 'jungle_vine.png')
    # ponta do cipó (12x16): termina num tufo
    tip = Image.new('RGBA', (w * 3, 16))
    tp = tip.load()
    for v in range(3):
        leaf_blob(tp, w * 3, 16, v * w + 6, 5, 3, 4, rng, (G1, G2, G3))
        tp[v * w + 6, 10] = G1
        tp[v * w + 6, 11] = G2
    outline(tip)
    save(tip, 'sprites', 'props', 'jungle_vine_tip.png')


def foliage() -> None:
    """Folhagem da frente (64x40, passa na frente do herói, embaixo da tela)
    e samambaia de chão (32x24, atrás). Folhas largas, escuras na frente."""
    rng = random.Random(8)
    front = Image.new('RGBA', (64, 40))
    p = front.load()
    dark = ((8, 22, 20, 255), (14, 34, 28, 255), (22, 48, 36, 255))
    for cx, cy, rx, ry in ((14, 30, 14, 14), (34, 24, 16, 17), (52, 30, 12, 12), (26, 36, 18, 8)):
        leaf_blob(p, 64, 40, cx, cy, rx, ry, rng, dark)
    for y in range(36, 40):
        for x in range(64):
            p[x, y] = dark[0]
    outline(front, (6, 14, 14, 255))
    save(front, 'sprites', 'props', 'jungle_foliage_front.png')

    fern = Image.new('RGBA', (32, 24))
    f = fern.load()
    import math
    for i, ang in enumerate((-1.25, -0.8, -0.35, 0.35, 0.8, 1.25)):
        length = 13 + (i % 3) * 3
        for t in range(length):
            x = 16 + math.sin(ang) * t + (t * t * 0.02 * (1 if ang > 0 else -1))
            y = 23 - math.cos(ang) * t + t * t * 0.03
            xi, yi = int(round(x)), int(round(y))
            if 0 <= xi < 32 and 0 <= yi < 24:
                f[xi, yi] = G2
                if t % 2 == 0:
                    for d in (-1, 1):
                        if 0 <= xi + d < 32 and 0 <= yi - 1 < 24:
                            f[xi + d, yi - 1] = G3 if t < length - 3 else G2
    outline(fern)
    save(fern, 'sprites', 'props', 'jungle_fern.png')


def roots() -> None:
    """Raízes grossas saindo do chão (48x14, pés na última linha)."""
    im = Image.new('RGBA', (48, 14))
    p = im.load()
    import math
    for x0, amp, length in ((4, 9, 22), (20, 12, 26), (30, 7, 16)):
        for t in range(length):
            x = x0 + t
            y = 13 - int(amp * math.sin(t / length * math.pi))
            for dy in range(3):
                if 0 <= y + dy < 14 and x < 48:
                    p[x, y + dy] = ROOT_L if dy == 0 else ROOT_D
    for x in range(48):
        if p[x, 13][3]:
            p[x, 13] = ROOT_D
    outline(im)
    save(im, 'sprites', 'props', 'jungle_roots.png')


def sign_tilted() -> None:
    """Placa de rua torta e tomada por musgo (28x44, pé na última linha)."""
    im = Image.new('RGBA', (28, 44))
    p = im.load()
    import math
    tilt = 0.22
    for t in range(40):  # poste inclinado
        x = int(round(13 + math.sin(tilt) * (40 - t) - math.sin(tilt) * 40 * 0.0))
        y = t + 3
        x = int(round(13 + (43 - y) * tilt))
        p[x, y] = (70, 82, 84, 255)
        p[x + 1, y] = (44, 54, 56, 255)
    for y in range(4, 16):  # placa (verde de rua, apagada)
        for x in range(4, 26):
            xx = x - int((16 - y) * tilt)
            if 0 <= xx < 28:
                p[xx, y] = (40, 78, 70, 255) if 5 < y < 15 and 5 < x < 25 else (90, 120, 110, 255)
    for x in range(7, 22, 3):  # "letras"
        p[x - 2, 9] = (150, 176, 160, 255)
        p[x - 2, 10] = (150, 176, 160, 255)
    rng = random.Random(3)
    for _ in range(26):  # musgo
        x, y = rng.randrange(2, 26), rng.randrange(3, 44)
        if p[x, y][3]:
            p[x, y] = G2 if rng.random() < 0.5 else G1
    outline(im)
    save(im, 'sprites', 'props', 'jungle_sign.png')


def car_overgrown() -> None:
    """Carro destruído da cidade, tomado por plantas: verde por cima,
    cipós pendurados, grama nas rodas."""
    car = Image.open(os.path.join(ROOT, 'sprites', 'props', 'car_wreck.png')).convert('RGBA')
    w, h = car.size
    im = Image.new('RGBA', (w, h + 6))
    im.paste(car, (0, 6))
    p = im.load()
    rng = random.Random(4)
    # esverdeia e escurece a lataria (vira azul-petróleo, como a selva)
    for y in range(im.height):
        for x in range(w):
            r, g, b, a = p[x, y]
            if a:
                m = (r + g + b) / 3
                p[x, y] = (int(m * 0.5 + 6), int(m * 0.72 + 14), int(m * 0.7 + 12), a)
    # musgo no teto e no capô (primeiro pixel opaco de cada coluna)
    for x in range(w):
        for y in range(im.height):
            if p[x, y][3]:
                for dy in range(rng.randrange(2, 5)):
                    if y + dy < im.height:
                        p[x, y + dy] = G3 if dy == 0 else G2 if dy == 1 else G1
                if rng.random() < 0.25 and y > 0:  # folhinhas por cima
                    p[x, y - 1] = G3
                break
    # cipós descendo pela lateral
    for x0 in (18, 47, 71, 96):
        top = next((y for y in range(im.height) if p[x0, y][3]), None)
        if top is None:
            continue
        for y in range(top, min(im.height, top + rng.randrange(10, 22))):
            p[x0, y] = G1 if y % 3 else G2
    # grama na base
    for x in range(w):
        for y in range(im.height - 3, im.height):
            if rng.random() < 0.6:
                p[x, y] = G2 if rng.random() < 0.5 else G1
    outline(im)
    save(im, 'sprites', 'props', 'jungle_car.png')


def mushrooms_and_firefly() -> None:
    """Cogumelos que brilham (20x12, pés na última linha) e o vaga-lume
    (4x4) das partículas."""
    im = Image.new('RGBA', (20, 12))
    p = im.load()
    for cx, h, r in ((4, 6, 3), (11, 9, 4), (16, 5, 2)):
        for y in range(12 - h, 12):
            p[cx, y] = (180, 200, 190, 255)
        for dy in range(-r // 2 - 1, 1):
            for dx in range(-r, r + 1):
                if abs(dx) <= r - (0 if dy == 0 else 1):
                    y = 12 - h + dy
                    if 0 <= y < 12 and 0 <= cx + dx < 20:
                        p[cx + dx, y] = GLOW_CORE if dy == -1 and abs(dx) < 2 else GLOW
    outline(im)
    save(im, 'sprites', 'props', 'jungle_mushrooms.png')
    fly = Image.new('RGBA', (4, 4))
    f = fly.load()
    for x, y in ((1, 1), (2, 1), (1, 2), (2, 2)):
        f[x, y] = (230, 255, 170, 255)
    for x, y in ((0, 1), (3, 2), (1, 0), (2, 3)):
        f[x, y] = (140, 220, 120, 140)
    save(fly, 'sprites', 'props', 'jungle_firefly.png')


def canopy() -> None:
    """Copa de folhas (112x56) para pôr em cima de troncos: massa de folhas
    escura com borda recortada e alguns fiapos pendurados."""
    rng = random.Random(12)
    w, h = 112, 56
    im = Image.new('RGBA', (w, h))
    p = im.load()
    colors = ((12, 30, 26, 255), (20, 44, 34, 255), (32, 62, 44, 255))
    for cx, cy, rx, ry in ((22, 30, 20, 16), (52, 22, 28, 18), (86, 30, 22, 16),
                           (40, 38, 26, 12), (72, 40, 24, 11)):
        leaf_blob(p, w, h, cx, cy, rx, ry, rng, colors)
    for x in range(6, w - 6, 7):  # fiapos
        bottom = max((y for y in range(h) if p[x, y][3]), default=0)
        for y in range(bottom, min(h, bottom + rng.randrange(2, 8))):
            p[x, y] = colors[1]
    outline(im)
    save(im, 'sprites', 'props', 'jungle_canopy.png')


## Árvore gigante: recorte em tufos na copa cortada pela borda da imagem.
TREE_RAGGED_ROWS = 80
TREE_RAGGED_DEPTH = 9


def giant_tree() -> None:
    """Árvore gigante da PixelLab escurecida e azulada (fica atrás da ação).
    A copa vinha cortada reto nas bordas da imagem: vira borda em tufos."""
    import zlib
    raw = Image.open(os.path.join(REF, 'tree_raw.png')).convert('RGBA')
    im = raw.crop(raw.getbbox())
    p = im.load()
    for y in range(min(TREE_RAGGED_ROWS, im.height)):
        for x in range(im.width):
            d = min(x, im.width - 1 - x, y)
            noise = zlib.crc32(f'{x // 3},{y // 3}'.encode()) % 1000 / 1000
            if d < TREE_RAGGED_DEPTH * (0.4 + 0.6 * noise):
                p[x, y] = CLEAR
    tint = (14, 30, 34)
    keep = 0.62
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a < 128:
                p[x, y] = CLEAR
                continue
            p[x, y] = (int(r * keep + tint[0] * (1 - keep)), int(g * keep + tint[1] * (1 - keep)),
                       int(b * keep + tint[2] * (1 - keep)), 255)
    save(im, 'sprites', 'props', 'jungle_tree.png')


if __name__ == '__main__':
    jungle_tileset()
    vines()
    foliage()
    roots()
    sign_tilted()
    car_overgrown()
    mushrooms_and_firefly()
    giant_tree()
    canopy()
    print('arte da selva gerada em', os.path.normpath(ROOT))
