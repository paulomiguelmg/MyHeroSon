"""Desenha por código a arte da fase de entrada.

Uso: python tools/gen_level_sprites.py
Saídas:
- my-hero-son/assets/tilesets/city_tiles.png: piso de concreto e metal da
  cidade em ruínas (células de 16x16; ver TILE_* no greybox_layout.gd).
- my-hero-son/assets/tilesets/city_tileset.png + city_tileset.tres: o
  TileSet de verdade (TileMapLayer), com bordas automáticas (terreno) e
  colisão na camada 1 (world).
- my-hero-son/assets/sprites/turret/: torre inimiga (base, cano, tiro).
- my-hero-son/assets/sprites/props/: poste de luz, entulho, placas, grade,
  barreira, poças; e o carro e a fachada de loja, que vêm da PixelLab
  (reference/props/*_raw.png, gerados por reference/props/gen_props.py) e
  aqui só são escurecidos para ficar atrás da ação.

Paleta noturna azul-arroxeada, no tom do fundo, para o Miguel (vermelho) e os
soldados (branco e ciano) se destacarem. Sem anti-aliasing.
"""
import os
import random

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets')

OUTLINE = (20, 18, 34, 255)
SHADOW = (34, 34, 54, 255)
BASE = (50, 52, 76, 255)
MID = (64, 66, 94, 255)
LIGHT = (86, 90, 122, 255)
RIM = (122, 128, 166, 255)
RUST = (112, 66, 58, 255)
MOSS = (58, 86, 78, 255)
## Torre: metal grafite com luzes laranja (perigo).
T_DARK = (40, 42, 56, 255)
T_MID = (70, 74, 92, 255)
T_LIGHT = (112, 118, 140, 255)
T_SHINE = (168, 176, 196, 255)
WARN = (255, 150, 40, 255)
WARN_CORE = (255, 236, 170, 255)
WARN_DARK = (190, 70, 24, 255)


def save(im: Image.Image, *parts: str) -> None:
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


def fill_cell(im: Image.Image, ox: int, oy: int, rng: random.Random, top: bool) -> None:
    """Concreto em placas, com rachaduras e pontinhos. `top` = borda de cima clara."""
    px = im.load()
    for y in range(16):
        for x in range(16):
            c = BASE if (x + y * 3) % 7 else MID
            # junta das placas (a cada 8 px, desencontradas)
            if y == 7 or (x == (4 if y < 8 else 12)):
                c = SHADOW
            px[ox + x, oy + y] = c
    for _ in range(rng.randint(2, 4)):
        px[ox + rng.randrange(16), oy + rng.randrange(16)] = LIGHT
    if rng.random() < 0.6:  # rachadura
        x, y = rng.randrange(2, 14), rng.randrange(4 if top else 0, 14)
        for _ in range(rng.randint(3, 6)):
            if 0 <= x < 16 and 0 <= y < 16:
                px[ox + x, oy + y] = OUTLINE
            x += rng.choice((-1, 0, 1))
            y += 1
    if top:
        for x in range(16):
            px[ox + x, oy + 0] = RIM
            px[ox + x, oy + 1] = LIGHT
            px[ox + x, oy + 2] = MID
            px[ox + x, oy + 3] = SHADOW
        for x in range(0, 16, rng.choice((5, 7))):  # musgo / ferrugem na borda
            px[ox + x, oy + 1] = MOSS if rng.random() < 0.5 else RUST


def platform_cell(im: Image.Image, ox: int, oy: int, variant: int) -> None:
    """Plataforma fina de metal (12 px de altura): viga com rebites."""
    px = im.load()
    for y in range(12):
        for x in range(16):
            if y == 0:
                c = RIM
            elif y == 1:
                c = LIGHT
            elif y in (2, 9):
                c = MID
            elif y >= 10:
                c = SHADOW
            else:
                c = BASE
            px[ox + x, oy + y] = c
    # treliça
    for i in range(6):
        px[ox + (i + variant * 3) % 16, oy + 3 + i] = SHADOW
        px[ox + (15 - i + variant * 3) % 16, oy + 3 + i] = SHADOW
    px[ox + 3, oy + 2] = T_SHINE
    px[ox + 12, oy + 2] = T_SHINE


def tiles() -> None:
    """Atlas 64x32: linha 0 = topo (2 variações) + recheio (2); linha 1 = plataforma (2)."""
    rng = random.Random(7)
    im = Image.new('RGBA', (64, 32))
    fill_cell(im, 0, 0, rng, True)
    fill_cell(im, 16, 0, rng, True)
    fill_cell(im, 32, 0, rng, False)
    fill_cell(im, 48, 0, rng, False)
    platform_cell(im, 0, 16, 0)
    platform_cell(im, 16, 16, 1)
    save(im, 'tilesets', 'city_tiles.png')


# ---------------------------------------------------------------------------
# Tileset da cidade (TileMapLayer): city_tileset.png + city_tileset.tres
#
# Atlas de 8 colunas x 5 linhas, células de 16x16:
# - linhas 0-1: concreto, uma célula para cada combinação de vizinhos
#   (máscara: 1 = cima, 2 = direita, 4 = baixo, 8 = esquerda; célula
#   (m % 8, m // 8)). Lado sem vizinho ganha borda: topo claro (luz da lua),
#   lateral com contorno e baixo escuro.
# - linha 2: recheio (todos os vizinhos) com detalhe: emenda, rachadura,
#   vergalhão, cano.
# - linha 3: topo exposto com vizinhos dos lados (variações com musgo,
#   ferrugem, lascas).
# - linha 4: viga de metal (plataforma fina, 12 px): sozinha, ponta
#   esquerda, meio, ponta direita, meio com luz.
# ---------------------------------------------------------------------------
TS = 16
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8
K0 = (16, 14, 30, 255)     # contorno
K1 = (28, 27, 46, 255)     # juntas / sombra funda
K2 = (38, 38, 60, 255)     # concreto escuro
K3 = (49, 50, 76, 255)     # concreto
K4 = (62, 64, 94, 255)     # concreto claro
K5 = (86, 90, 126, 255)    # luz
K6 = (132, 138, 180, 255)  # borda iluminada (lua)
DEEP0 = (24, 23, 40, 255)
DEEP1 = (30, 30, 50, 255)
REBAR = (126, 72, 58, 255)
REBAR_L = (164, 104, 76, 255)
MOSS_D = (44, 72, 70, 255)
MOSS_L = (70, 104, 92, 255)


def concrete_fill(px, ox: int, oy: int, rng: random.Random, style: str) -> None:
    """Recheio de concreto, pouco contraste para não virar "chuvisco".
    `seam` tem uma emenda horizontal; o sorteio entre variações quebra a grade.
    O escurecimento para baixo é um degradê por cima do TileMap (na sala)."""
    for y in range(TS):
        for x in range(TS):
            c = K3
            r = rng.random()
            if r < 0.06:
                c = K2
            elif r < 0.10 and (x + y) % 2 == 0:
                c = K4
            px[ox + x, oy + y] = c
    if style == 'seam':
        for x in range(TS):
            px[ox + x, oy + 9] = K2
            px[ox + x, oy + 10] = K4 if x % 5 else K3


def crack(px, ox: int, oy: int, rng: random.Random, y0: int = 2) -> None:
    x, y = rng.randrange(3, 12), y0
    for _ in range(rng.randint(5, 9)):
        if 0 <= x < TS - 2 and 0 <= y < TS - 2:
            px[ox + x, oy + y] = K0
            if x + 1 < TS - 2:
                px[ox + x + 1, oy + y] = K4 if rng.random() < 0.4 else px[ox + x + 1, oy + y]
        x += rng.choice((-1, 0, 1))
        y += 1


def rebar(px, ox: int, oy: int, y: int) -> None:
    """Buraco no concreto com vergalhão enferrujado aparecendo."""
    for x in range(4, 11):
        px[ox + x, oy + y] = K0
        px[ox + x, oy + y + 1] = K1
    for x in range(5, 10):
        px[ox + x, oy + y] = REBAR_L if x % 2 else REBAR
    px[ox + 7, oy + y + 2] = REBAR


def concrete_cell(px, ox: int, oy: int, mask: int, rng: random.Random, style: str = '') -> None:
    """Uma célula de concreto com bordas onde não há vizinho."""
    concrete_fill(px, ox, oy, rng, style)
    if style == 'crack':
        crack(px, ox, oy, rng)
    elif style == 'rebar':
        rebar(px, ox, oy, 7)
    elif style == 'pipe':  # boca de cano
        for y in range(5, 11):
            for x in range(4, 10):
                d = (x - 6.5) ** 2 + (y - 7.5) ** 2
                if d <= 9:
                    px[ox + x, oy + y] = K0 if d <= 4 else K5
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
            px[ox + x, oy + 4] = K3
            px[ox + x, oy + 5] = K1
        for x in range(1, TS - 1, 4):  # pedrinhas do meio-fio
            px[ox + x, oy + 3] = K5
        if style == 'moss':
            for x in range(2, 13):
                if rng.random() < 0.7:
                    px[ox + x, oy + 1] = MOSS_L if rng.random() < 0.5 else MOSS_D
                if rng.random() < 0.4:
                    px[ox + x, oy + 2] = MOSS_D
        elif style == 'rust':
            for x in range(3, 12):
                px[ox + x, oy + 4] = REBAR if x % 3 else REBAR_L
            px[ox + 6, oy + 6] = REBAR
            px[ox + 6, oy + 7] = REBAR
        elif style == 'chip':  # lasca: pedaço que caiu da borda
            for x in range(6, 11):
                px[ox + x, oy + 0] = (0, 0, 0, 0)
                px[ox + x, oy + 1] = K0
                px[ox + x, oy + 2] = K5 if x in (7, 8) else K4
            px[ox + 6, oy + 1] = (0, 0, 0, 0)
            px[ox + 10, oy + 1] = (0, 0, 0, 0)
            px[ox + 5, oy + 1] = K0
            px[ox + 11, oy + 1] = K0
            px[ox + 6, oy + 2] = K0
            px[ox + 10, oy + 2] = K0
        elif style == 'crack':
            crack(px, ox, oy, rng, 4)
    if left:
        for y in range(TS):
            if px[ox + 0, oy + y][3] == 0:
                continue
            px[ox + 0, oy + y] = K0
            if not (top and y < 1):
                px[ox + 1, oy + y] = K5 if (top and y < 5) else K4
                px[ox + 2, oy + y] = px[ox + 2, oy + y] if y < 6 and top else K3
    if right:
        for y in range(TS):
            px[ox + TS - 1, oy + y] = K0
            if not (top and y < 1):
                px[ox + TS - 2, oy + y] = K2 if not (top and y < 3) else K4
                px[ox + TS - 3, oy + y] = K1 if not (top and y < 6) else px[ox + TS - 3, oy + y]
    if bottom:
        for x in range(TS):
            px[ox + x, oy + TS - 1] = K0
            px[ox + x, oy + TS - 2] = K1
            px[ox + x, oy + TS - 3] = K2 if px[ox + x, oy + TS - 3] != K0 else K0
        for x in (3, 10):  # gotejado / pontas de ferro por baixo
            px[ox + x, oy + TS - 2] = REBAR
    # cantos arredondados (um pixel transparente)
    if top and left:
        px[ox + 0, oy + 0] = (0, 0, 0, 0)
        px[ox + 1, oy + 0] = K0
        px[ox + 1, oy + 1] = K5
    if top and right:
        px[ox + TS - 1, oy + 0] = (0, 0, 0, 0)
    if bottom and left:
        px[ox + 0, oy + TS - 1] = (0, 0, 0, 0)
    if bottom and right:
        px[ox + TS - 1, oy + TS - 1] = (0, 0, 0, 0)


def girder_cell(px, ox: int, oy: int, left_end: bool, right_end: bool, lamp: bool) -> None:
    """Viga de metal de 12 px de altura (topo da célula); o resto é transparente."""
    H = 12
    for y in range(H):
        for x in range(TS):
            if y == 0:
                c = K0
            elif y == 1:
                c = T_SHINE
            elif y == 2:
                c = T_LIGHT
            elif y in (3, 9):
                c = T_MID
            elif y == 10:
                c = T_DARK
            elif y == H - 1:
                c = K0
            else:
                c = K1  # vão da treliça
            px[ox + x, oy + y] = c
    # treliça em "N" entre as duas mesas
    for i in range(5):
        px[ox + (i * 2) % TS, oy + 4 + i] = T_MID
        px[ox + (i * 2 + 1) % TS, oy + 4 + i] = T_DARK
        px[ox + (8 + i * 2) % TS, oy + 4 + i] = T_MID
        px[ox + (9 + i * 2) % TS, oy + 4 + i] = T_DARK
    for x in (3, 12):  # rebites
        px[ox + x, oy + 2] = T_SHINE
        px[ox + x, oy + 9] = T_LIGHT
    if lamp:  # luzinha de sinalização âmbar
        px[ox + 7, oy + 10] = WARN
        px[ox + 8, oy + 10] = WARN_CORE
    if left_end:
        for y in range(H):
            px[ox + 0, oy + y] = K0
            if 0 < y < H - 1:
                px[ox + 1, oy + y] = T_LIGHT
        px[ox + 0, oy + 0] = (0, 0, 0, 0)
    if right_end:
        for y in range(H):
            px[ox + TS - 1, oy + y] = K0
            if 0 < y < H - 1:
                px[ox + TS - 2, oy + y] = T_DARK
        px[ox + TS - 1, oy + 0] = (0, 0, 0, 0)


## Variações extras: (coluna, linha) -> (máscara, estilo, probabilidade)
TILESET_EXTRAS = {}
for _i, _style in enumerate(('seam', 'crack', 'rebar', 'pipe')):
    TILESET_EXTRAS[(_i, 2)] = (15, _style, 0.05)
for _i, _style in enumerate(('moss', 'rust', 'chip', 'crack')):
    TILESET_EXTRAS[(_i, 3)] = (14, _style, 0.08)
## Viga de metal: (coluna, linha 4) -> (ponta esq., ponta dir., luz, lados com vizinho)
GIRDERS = {
    (0, 4): (True, True, False, ()),
    (1, 4): (True, False, False, ('right_side',)),
    (2, 4): (False, False, False, ('right_side', 'left_side')),
    (3, 4): (False, True, False, ('left_side',)),
    (4, 4): (False, False, True, ('right_side', 'left_side')),
}
SIDE_BITS = ((UP, 'top_side'), (RIGHT, 'right_side'), (DOWN, 'bottom_side'), (LEFT, 'left_side'))


def city_tileset() -> None:
    rng = random.Random(11)
    im = Image.new('RGBA', (TS * 8, TS * 5))
    px = im.load()
    for m in range(16):
        concrete_cell(px, (m % 8) * TS, (m // 8) * TS, m, rng, 'plain')
    for (cx, cy), (m, style, _p) in TILESET_EXTRAS.items():
        concrete_cell(px, cx * TS, cy * TS, m, rng, style)
    for (cx, cy), (le, re, lamp, _n) in GIRDERS.items():
        girder_cell(px, cx * TS, cy * TS, le, re, lamp)
    save(im, 'tilesets', 'city_tileset.png')
    tileset_tres()


def tileset_tres() -> None:
    """Escreve o TileSet (city_tileset.tres): colisão na camada 1 (world) e
    terreno "Concreto"/"Metal" (modo lados) para pintar no editor."""
    half = TS // 2
    full = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {half}, {-half}, {half})'
    girder = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, 4, {-half}, 4)'
    lines = []

    def tile(cx: int, cy: int, terrain: int, sides, poly: str, prob: float = 1.0) -> None:
        k = f'{cx}:{cy}/0'
        lines.append(f'{k} = 0')
        if prob != 1.0:
            lines.append(f'{k}/probability = {prob}')
        lines.append(f'{k}/terrain_set = 0')
        lines.append(f'{k}/terrain = {terrain}')
        lines.append(f'{k}/physics_layer_0/polygon_0/points = {poly}')
        for side in sides:
            lines.append(f'{k}/terrains_peering_bit/{side} = {terrain}')

    for m in range(16):
        tile(m % 8, m // 8, 0, [n for b, n in SIDE_BITS if m & b], full)
    for (cx, cy), (m, _style, p) in TILESET_EXTRAS.items():
        tile(cx, cy, 0, [n for b, n in SIDE_BITS if m & b], full, p)
    for (cx, cy), (_le, _re, lamp, sides) in GIRDERS.items():
        tile(cx, cy, 1, sides, girder, 0.2 if lamp else 1.0)
    text = '\n'.join([
        '[gd_resource type="TileSet" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://assets/tilesets/city_tileset.png" id="1_tex"]',
        '',
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_city"]',
        'texture = ExtResource("1_tex")',
        *lines,
        '',
        '[resource]',
        'physics_layer_0/collision_layer = 1',
        'physics_layer_0/collision_mask = 0',
        'terrain_set_0/mode = 2',
        'terrain_set_0/terrain_0/name = "Concreto"',
        'terrain_set_0/terrain_0/color = Color(0.45, 0.47, 0.7, 1)',
        'terrain_set_0/terrain_1/name = "Metal"',
        'terrain_set_0/terrain_1/color = Color(0.85, 0.55, 0.2, 1)',
        'sources/0 = SubResource("TileSetAtlasSource_city")',
        '',
    ])
    path = os.path.join(ROOT, 'tilesets', 'city_tileset.tres')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


def outline(im: Image.Image) -> None:
    """Contorno de 1 px em volta de tudo que não é transparente."""
    src = im.copy()
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3]:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3]:
                    px[x, y] = OUTLINE
                    break


def turret() -> None:
    # Torre: pé largo, coluna com faixas de perigo e cúpula em cima
    # (40x56, pés na última linha; o cano gira no centro da cúpula, linha 13).
    W, H = 40, 56
    base = Image.new('RGBA', (W, H))
    px = base.load()
    cx = W / 2 - 0.5
    for y in range(H):
        for x in range(W):
            c = None
            if y >= 49 and 3 <= x <= 36:  # pé
                c = T_LIGHT if y == 49 else (T_MID if y < 54 else T_DARK)
            elif 24 <= y < 49 and 12 <= x <= 27:  # coluna
                c = T_MID
                if x <= 13:
                    c = T_LIGHT
                elif x >= 26:
                    c = T_DARK
                if y in (30, 42):
                    c = T_DARK
                if 33 <= y <= 39 and 15 <= x <= 24:  # faixa de perigo
                    c = WARN_DARK if ((x + y) // 3) % 2 else (36, 30, 30, 255)
            elif 20 <= y < 24 and 9 <= x <= 30:  # anel do pescoço
                c = T_DARK if y > 21 else T_MID
            else:
                dx = (x - cx) / 14.0
                if abs(dx) <= 1:
                    top = 20 - (1 - dx * dx) ** 0.5 * 16
                    if top <= y < 20:
                        c = T_MID
                        if x < cx - 2 and y < 12:
                            c = T_LIGHT
                        if x < cx - 6 and y < 9:
                            c = T_SHINE
            if c:
                px[x, y] = c
    outline(base)
    for x in (7, 12, 27, 32):  # luzes do pé
        px[x, 51] = WARN
    # olho (sensor) na cúpula
    for x in range(22, 27):
        px[x, 14] = WARN
    px[24, 14] = WARN_CORE
    save(base, 'sprites', 'turret', 'turret_base.png')

    # Cano: 2 quadros (normal e aceso para o aviso), 24x10, giro no pixel (2, 5).
    frames = []
    for lit in (False, True):
        b = Image.new('RGBA', (24, 10))
        p = b.load()
        for y in range(2, 8):
            for x in range(0, 22):
                c = T_MID
                if y == 2:
                    c = OUTLINE
                elif y == 3:
                    c = T_LIGHT
                elif y == 7:
                    c = OUTLINE
                elif y == 6:
                    c = T_DARK
                p[x, y] = c
        for y in range(1, 9):  # boca mais larga
            for x in range(18, 23):
                p[x, y] = OUTLINE if y in (1, 8) or x == 22 else (T_LIGHT if y < 5 else T_MID)
        for y in range(0, 10):  # anel no giro
            for x in range(0, 5):
                if (x - 2) ** 2 + (y - 5) ** 2 <= 9:
                    p[x, y] = T_DARK if (x - 2) ** 2 + (y - 5) ** 2 > 4 else T_MID
        glow = WARN_CORE if lit else WARN
        for y in range(4, 6):
            p[23 if lit else 22, y] = glow
            p[21, y] = glow if lit else WARN_DARK
        if lit:
            for y in range(3, 7):
                p[23, y] = WARN
        frames.append(b)
    strip = Image.new('RGBA', (48, 10))
    strip.alpha_composite(frames[0], (0, 0))
    strip.alpha_composite(frames[1], (24, 0))
    save(strip, 'sprites', 'turret', 'turret_barrel.png')

    # Tiro: bolinha laranja 10x10, 2 quadros.
    shot = Image.new('RGBA', (20, 10))
    p = shot.load()
    for i, (core, edge) in enumerate(((WARN_CORE, WARN), (WARN, WARN_DARK))):
        for y in range(10):
            for x in range(10):
                d = ((x - 4.5) ** 2 + (y - 4.5) ** 2) ** 0.5
                if d <= 2.0:
                    p[i * 10 + x, y] = core
                elif d <= 3.4:
                    p[i * 10 + x, y] = edge
                elif d <= 4.4 and (x + y + i) % 2 == 0:
                    p[i * 10 + x, y] = WARN_DARK
    save(shot, 'sprites', 'turret', 'turret_shot.png')


def props() -> None:
    # Poste de luz quebrado-mas-aceso (16x80, pé na última linha).
    lamp = Image.new('RGBA', (24, 80))
    p = lamp.load()
    for y in range(10, 80):
        for x in range(10, 13):
            p[x, y] = OUTLINE if x in (10, 12) else MID
    for y in range(74, 80):
        for x in range(7, 16):
            p[x, y] = OUTLINE if y in (74, 79) or x in (7, 15) else BASE
    for x in range(10, 21):  # braço
        p[x, 9] = OUTLINE
        p[x, 10] = MID
        p[x, 11] = OUTLINE
    for y in range(11, 15):  # luminária
        for x in range(16, 23):
            p[x, y] = OUTLINE if y == 14 and x in (16, 22) else T_DARK
    for x in range(17, 22):
        p[x, 14] = (255, 226, 150, 255)
    save(lamp, 'sprites', 'props', 'street_lamp.png')
    # Brilho da luz (cone amarelado translúcido 48x64).
    glow = Image.new('RGBA', (48, 64))
    p = glow.load()
    for y in range(64):
        half = 3 + y * 0.32
        for x in range(48):
            if abs(x - 23.5) <= half:
                a = int(70 * (1 - y / 64) * (1 - abs(x - 23.5) / (half + 1)) ** 0.5)
                if a > 4 and (x + y) % 2 == 0 or a > 30:
                    p[x, y] = (255, 214, 130, max(a, 0))
    save(glow, 'sprites', 'props', 'lamp_glow.png')
    # Entulho (32x14): pedaços de concreto e um vergalhão.
    rng = random.Random(3)
    rubble = Image.new('RGBA', (32, 14))
    p = rubble.load()
    for cx, cy, r in ((7, 10, 6), (18, 9, 7), (27, 11, 4)):
        for y in range(14):
            for x in range(32):
                if (x - cx) ** 2 + ((y - cy) * 1.3) ** 2 <= r * r and y < 14:
                    edge = (x - cx) ** 2 + ((y - cy) * 1.3) ** 2 > (r - 1.2) ** 2
                    p[x, y] = OUTLINE if edge else (LIGHT if y < cy - 2 else (BASE if rng.random() < 0.8 else MID))
    for i in range(8):
        p[14 + i, 2 + i // 2] = RUST
    save(rubble, 'sprites', 'props', 'rubble.png')


REF = os.path.join(os.path.dirname(__file__), '..', 'reference', 'props')
SIGN_BLUE = (52, 78, 150, 255)
SIGN_BLUE_L = (86, 116, 190, 255)
SIGN_WHITE = (206, 212, 230, 255)
AMBER = (232, 162, 60, 255)
AMBER_D = (150, 92, 40, 255)


def darken_raw(src: Image.Image, keep: float, tint=(30, 28, 62)) -> Image.Image:
    """Escurece e puxa para o azul da noite (fica atrás da ação). Luz
    amarela forte vira âmbar quente (janelas acesas), sem escurecer."""
    im = src.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            if r > 150 and g > 130 and b < 110:  # luz amarela
                lum = (r + g) / 510
                px[x, y] = (int(200 + 55 * lum), int(140 + 70 * lum), int(70 + 40 * lum), a)
                continue
            if r > g + 30 and r > b:  # ferrugem/vermelho: menos saturado (não brigar com o Miguel)
                m = (r + g + b) // 3
                r, g, b = (r + m) // 2, (g + m) // 2, (b + m) // 2 + 6
            px[x, y] = (int(r * keep + tint[0] * (1 - keep)), int(g * keep + tint[1] * (1 - keep)),
                        int(b * keep + tint[2] * (1 - keep)), a)
    return im


def pixellab_props() -> None:
    car = Image.open(os.path.join(REF, 'car_wreck_raw.png')).convert('RGBA')
    car = darken_raw(car.crop(car.getbbox()), 0.72)
    save(car, 'sprites', 'props', 'car_wreck.png')
    shop = Image.open(os.path.join(REF, 'shop_facade_raw.png')).convert('RGBA')
    bbox = shop.getbbox()
    shop = shop.crop((bbox[0], bbox[1], bbox[2], 142))  # sem a calçada (o chão é o TileMap)
    save(darken_raw(shop, 0.62), 'sprites', 'props', 'shop_facade.png')
    # variação: janelas apagadas, só uma acesa
    dark = darken_raw(shop, 0.62)
    px = dark.load()
    for y in range(dark.height):
        for x in range(dark.width):
            r, g, b, a = px[x, y]
            if a and r > 180 and b < 140 and x < dark.width // 2:
                px[x, y] = (40, 40, 70, a) if (x + y) % 5 else (60, 62, 96, a)
    save(dark, 'sprites', 'props', 'shop_facade_dark.png')


def small_props() -> None:
    # Placa de perigo (losango âmbar com "!") num poste: 20x44, pé na última linha.
    sign = Image.new('RGBA', (20, 44))
    p = sign.load()
    for y in range(14, 44):
        p[9, y] = OUTLINE
        p[10, y] = MID
        p[11, y] = OUTLINE
    for y in range(0, 19):
        for x in range(20):
            d = abs(x - 9.5) + abs(y - 9)
            if d <= 9.5:
                p[x, y] = OUTLINE if d > 8.3 else AMBER
    for y in range(4, 11):
        p[9, y] = OUTLINE
        p[10, y] = OUTLINE
    p[9, 13] = OUTLINE
    p[10, 13] = OUTLINE
    for y in range(2, 9):  # sombra/ferrugem no canto
        p[14 + (y - 2) // 3, y + 3] = AMBER_D
    save(sign, 'sprites', 'props', 'sign_danger.png')

    # Placa de rua azul com seta (indica o caminho): 28x48.
    arrow = Image.new('RGBA', (28, 48))
    p = arrow.load()
    for y in range(14, 48):
        p[13, y] = OUTLINE
        p[14, y] = MID
        p[15, y] = OUTLINE
    for y in range(0, 16):
        for x in range(28):
            edge = x in (0, 27) or y in (0, 15)
            p[x, y] = OUTLINE if edge else (SIGN_BLUE_L if y == 1 else SIGN_BLUE)
    for x in range(5, 19):  # seta para a direita
        p[x, 7] = SIGN_WHITE
        p[x, 8] = SIGN_WHITE
    for i in range(5):
        p[18 + i, 3 + i] = SIGN_WHITE
        p[18 + i, 12 - i] = SIGN_WHITE
        p[17 + i, 3 + i] = SIGN_WHITE
        p[17 + i, 12 - i] = SIGN_WHITE
    p[24, 2] = OUTLINE  # placa torta: canto amassado
    p[25, 2] = OUTLINE
    p[26, 1] = (0, 0, 0, 0)
    save(arrow, 'sprites', 'props', 'sign_arrow.png')

    # Grade de arame (alambrado) que repete na horizontal: 32x32.
    fence = Image.new('RGBA', (32, 32))
    p = fence.load()
    for y in range(3, 32):
        for x in range(32):
            if (x + y) % 6 == 0 or (x - y) % 6 == 0:
                p[x, y] = (72, 76, 108, 200)
    for y in range(0, 32):  # poste
        p[0, y] = OUTLINE
        p[1, y] = LIGHT
        p[2, y] = OUTLINE
    for x in range(32):  # cano de cima
        p[x, 2] = OUTLINE
        p[x, 3] = LIGHT
        p[x, 4] = OUTLINE
    for x in (9, 10, 21):  # buraco no arame
        for y in range(14, 22):
            p[x + (y % 3), y] = (0, 0, 0, 0)
    save(fence, 'sprites', 'props', 'fence.png')

    # Barreira listrada (âmbar e grafite): 32x20.
    bar = Image.new('RGBA', (32, 20))
    p = bar.load()
    for y in range(2, 9):
        for x in range(32):
            edge = y in (2, 8) or x in (0, 31)
            p[x, y] = OUTLINE if edge else (AMBER if ((x + y) // 4) % 2 else T_DARK)
    for lx in (4, 26):
        for y in range(8, 20):
            p[lx, y] = OUTLINE
            p[lx + 1, y] = MID
            p[lx + 2, y] = OUTLINE
        for x in range(lx - 2, lx + 5):
            p[x, 19] = OUTLINE
    save(bar, 'sprites', 'props', 'barricade.png')

    # Poças (sobre o piso): escura com reflexo azul, e uma com o reflexo
    # amarelo do poste. 40x5, a linha de cima fica na altura do piso.
    for name, streak in (('puddle', SIGN_BLUE_L), ('puddle_lit', (255, 214, 140, 255))):
        pud = Image.new('RGBA', (40, 5))
        p = pud.load()
        for y in range(5):
            half = 19.5 - (y * y) * 0.9
            for x in range(40):
                if abs(x - 19.5) <= half:
                    p[x, y] = (22, 24, 50, 255) if y else (40, 44, 80, 255)
        for x in range(12, 26, 2):
            p[x, 1] = streak
        for x in range(16, 22):
            p[x, 2] = streak if x % 2 else (22, 24, 50, 255)
        p[8, 1] = LIGHT
        p[30, 2] = LIGHT
        save(pud, 'sprites', 'props', name + '.png')


if __name__ == '__main__':
    tiles()
    city_tileset()
    turret()
    props()
    pixellab_props()
    small_props()
    print('arte da fase gerada em', os.path.normpath(ROOT))
