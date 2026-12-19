"""Desenha por código a arte da Central da Polícia (área da dupla Porco + Macaco).

Uso: python tools/gen_police_sprites.py
Saídas:
- my-hero-son/assets/tilesets/police_tileset.png + police_tileset.tres: o
  TileSet 16x16 da delegacia. As linhas 0 a 4 seguem **o mesmo atlas e a
  mesma colisão** do city_tileset (16 máscaras de "Concreto", recheios,
  topos e as vigas "Metal" de 12 px), então as salas trocam de tileset sem
  mudar nada da geometria. O topo do concreto é piso de ladrilho; as vigas
  são trilhos de luminária com uma luz âmbar embaixo. A linha 5 tem as
  paredes do fundo (sem colisão nem terreno): azulejo, azulejo rachado,
  faixa azul da polícia, rodapé de lambri, grade de cela, janela gradeada
  (vidro transparente: o fundo aparece), pedra da fachada e pedra com
  emblema.
- my-hero-son/assets/sprites/props/police_*.png: enfeites. Os "de cobrir"
  (viatura tombada, barricada, cavalete, balcão, divisória, mesa, posto do
  guarda, estantes, viatura e furgão) têm o tamanho exato de um bloco de
  colisão da sala e ficam por cima dele, com o topo na linha do topo do
  bloco. Os outros ficam atrás do herói: arquivo, armário, quadro de avisos,
  cartazes, banco, bebedouro, cone, câmera, sirene (giroflex) e brilhos
  somados (luz da luminária e da sirene), luminária pendurada e passarela
  da arena.
- my-hero-son/assets/backgrounds/police_far.png e police_mid.png: as
  camadas da PixelLab (reference/backgrounds/police/) ajustadas: sem as
  faixas pretas, 2x, um pouco mais escuras; luzes vermelhas fortes viram
  âmbar; o céu da camada do meio é apagado.

Paleta: azul-marinho e cinza à noite, luzes âmbar, sirene vermelha/azul
discreta. Nada de vermelho forte (o Miguel é vermelho).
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

# Concreto azul-acinzentado
K0 = (12, 14, 24, 255)     # contorno
K1 = (24, 28, 42, 255)
K2 = (34, 40, 56, 255)
K3 = (44, 50, 68, 255)     # recheio
K4 = (56, 64, 84, 255)
K5 = (76, 86, 108, 255)
K6 = (104, 116, 140, 255)  # brilho da borda
# Piso de ladrilho
F0 = (62, 70, 92, 255)
F1 = (82, 92, 116, 255)
F2 = (120, 132, 156, 255)
# Aço (vigas, grades, móveis de metal)
S0 = (14, 16, 26, 255)
S1 = (40, 46, 62, 255)
S2 = (66, 74, 94, 255)
S3 = (96, 106, 128, 255)
S4 = (140, 150, 172, 255)
# Azulejo e lambri
A0 = (22, 28, 42, 255)     # rejunte
A1 = (34, 44, 64, 255)
A2 = (42, 54, 78, 255)
A3 = (54, 68, 96, 255)
W0 = (18, 22, 34, 255)
W1 = (28, 34, 50, 255)
W2 = (38, 46, 66, 255)
# Azul da polícia
P0 = (22, 38, 84, 255)
P1 = (36, 64, 130, 255)
P2 = (62, 98, 172, 255)
P3 = (150, 176, 226, 255)
# Pedra da fachada
T0 = (26, 28, 40, 255)
T1 = (44, 48, 64, 255)
T2 = (54, 58, 76, 255)
T3 = (70, 76, 96, 255)
# Cela
C0 = (8, 10, 16, 255)
C1 = (14, 16, 26, 255)
# Madeira escura (balcão, quadro)
D0 = (30, 22, 24, 255)
D1 = (58, 42, 38, 255)
D2 = (82, 62, 52, 255)
D3 = (108, 84, 66, 255)
# Papel
PA = (176, 172, 152, 255)
PB = (140, 140, 150, 255)
# Luzes
AMBER = (240, 168, 56, 255)
AMBER_L = (255, 226, 150, 255)
AMBER_D = (150, 94, 36, 255)
LAMP = (226, 230, 210, 255)
SIREN_B = (70, 120, 255, 255)
SIREN_BL = (170, 200, 255, 255)
SIREN_R = (200, 64, 76, 255)
SIREN_RL = (255, 170, 170, 255)
WHITE = (196, 204, 220, 255)
SCREEN = (60, 150, 160, 255)
SCREEN_L = (150, 220, 220, 255)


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
def concrete_fill(px, ox: int, oy: int, rng: random.Random, style: str) -> None:
    """Recheio: blocos de concreto com junta, manchas, ralo ou cano."""
    for y in range(TS):
        for x in range(TS):
            r = rng.random()
            c = K3
            if r < 0.07:
                c = K2
            elif r < 0.11:
                c = K4
            px[ox + x, oy + y] = c
    if style == 'seam':        # junta entre blocos (discreta)
        for x in range(2, 14):
            px[ox + x, oy + 7] = K2
    elif style == 'rivets':
        for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)):
            px[ox + x, oy + y] = K5
            px[ox + x + 1, oy + y + 1] = K1
    elif style == 'pipe':      # cano embutido (discreto)
        rect(px, ox, oy + 7, ox + TS - 1, oy + 8, K2)
        rect(px, ox, oy + 7, ox + TS - 1, oy + 7, K4)
    elif style == 'stain':     # mancha de umidade
        for y in range(TS):
            for x in range(TS):
                if math.hypot((x - 8) / 6.0, (y - 9) / 4.0) < 1.0 and rng.random() < 0.8:
                    px[ox + x, oy + y] = K2


def concrete_cell(px, ox: int, oy: int, mask: int, rng: random.Random, style: str = '') -> None:
    """Célula de concreto; o topo exposto é piso de ladrilho."""
    concrete_fill(px, ox, oy, rng, style if style in ('seam', 'rivets', 'pipe', 'stain') else '')
    top = not mask & UP
    right = not mask & RIGHT
    bottom = not mask & DOWN
    left = not mask & LEFT
    if top:
        for x in range(TS):
            px[ox + x, oy + 0] = K0
            px[ox + x, oy + 1] = F2
            px[ox + x, oy + 2] = F1 if (x // 4) % 2 == 0 else F0
            px[ox + x, oy + 3] = F1 if (x // 4) % 2 == 0 else F0
            px[ox + x, oy + 4] = K1
            px[ox + x, oy + 5] = K4
        for x in (0, 8):  # rejunte do ladrilho
            px[ox + x, oy + 2] = K2
            px[ox + x, oy + 3] = K2
        if style == 'stripe':  # faixa âmbar de sinalização no piso
            for x in range(TS):
                c = AMBER_D if (x // 2) % 2 == 0 else K1
                px[ox + x, oy + 2] = c
                px[ox + x, oy + 3] = c
        elif style == 'drain':
            rect(px, ox + 4, oy + 2, ox + 11, oy + 3, S0)
            for x in range(5, 11, 2):
                px[ox + x, oy + 2] = S2
        elif style == 'crack':
            for x, y in ((3, 2), (4, 3), (5, 3), (6, 2), (10, 3), (11, 2)):
                px[ox + x, oy + y] = K1
        elif style == 'mark':  # marca azul (piso da delegacia)
            rect(px, ox + 3, oy + 2, ox + 12, oy + 3, P1)
            rect(px, ox + 3, oy + 2, ox + 12, oy + 2, P2)
    if left:
        for y in range(TS):
            px[ox + 0, oy + y] = K0
            if not (top and y < 1):
                px[ox + 1, oy + y] = K5 if (top and y < 6) else K4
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


GIRDER_H = 12


def girder_cell(px, ox: int, oy: int, left_end: bool, right_end: bool, lamp: bool) -> None:
    """Trilho de luminária (viga de aço de 12 px, colisão cheia como a viga
    da cidade); a variação `lamp` tem uma lâmpada âmbar embaixo."""
    for x in range(TS):
        px[ox + x, oy + 0] = S0
        px[ox + x, oy + 1] = S4
        px[ox + x, oy + 2] = S3
        for y in range(3, GIRDER_H - 2):
            px[ox + x, oy + y] = S1
        px[ox + x, oy + GIRDER_H - 2] = S2
        px[ox + x, oy + GIRDER_H - 1] = S0
    for x in (2, 13):  # parafusos
        px[ox + x, oy + 5] = S3
        px[ox + x, oy + 6] = S0
    for x in range(5, 11):  # luz branca fria da calha
        px[ox + x, oy + GIRDER_H - 3] = S3
    if lamp:
        rect(px, ox + 5, oy + GIRDER_H - 1, ox + 10, oy + GIRDER_H - 1, S0)
        rect(px, ox + 6, oy + GIRDER_H, ox + 9, oy + GIRDER_H + 1, AMBER)
        px[ox + 7, oy + GIRDER_H] = AMBER_L
        px[ox + 8, oy + GIRDER_H] = AMBER_L
        rect(px, ox + 6, oy + GIRDER_H + 2, ox + 9, oy + GIRDER_H + 2, AMBER_D)
    if left_end:
        for y in range(GIRDER_H):
            px[ox + 0, oy + y] = S0
        px[ox + 0, oy + 0] = CLEAR
    if right_end:
        for y in range(GIRDER_H):
            px[ox + TS - 1, oy + y] = S0
        px[ox + TS - 1, oy + 0] = CLEAR


def back_cell(px, ox: int, oy: int, kind: str, rng: random.Random) -> None:
    """Paredes do fundo (sem colisão)."""
    if kind in ('tile', 'tile2'):  # azulejo 4x4 com rejunte
        for y in range(TS):
            for x in range(TS):
                c = A2
                if x % 4 == 0 or y % 4 == 0:
                    c = A0
                elif x % 4 == 1 and y % 4 == 1:
                    c = A3
                px[ox + x, oy + y] = c
        if kind == 'tile2':  # azulejo caído e rachadura
            rect(px, ox + 5, oy + 9, ox + 7, oy + 11, A0)
            for x, y in ((9, 2), (10, 3), (10, 4), (11, 5), (12, 6)):
                px[ox + x, oy + y] = A0
        else:
            for _ in range(2):
                tx, ty = rng.randrange(4), rng.randrange(4)
                rect(px, ox + tx * 4 + 1, oy + ty * 4 + 1, ox + tx * 4 + 3, oy + ty * 4 + 3, A1)
    elif kind == 'stripe':  # faixa azul da polícia em cima do lambri
        for y in range(TS):
            for x in range(TS):
                px[ox + x, oy + y] = A2 if (x % 4 and y % 4) else A0
        rect(px, ox, oy + 6, ox + TS - 1, oy + 12, P1)
        rect(px, ox, oy + 6, ox + TS - 1, oy + 6, P2)
        rect(px, ox, oy + 12, ox + TS - 1, oy + 12, P0)
        rect(px, ox, oy + 13, ox + TS - 1, oy + 13, W0)
    elif kind == 'wainscot':  # lambri (painéis escuros)
        rect(px, ox, oy, ox + TS - 1, oy + TS - 1, W1)
        box(px, ox + 1, oy + 2, ox + 14, oy + 13, W1, W0)
        rect(px, ox + 2, oy + 3, ox + 13, oy + 3, W2)
        rect(px, ox + 2, oy + 3, ox + 2, oy + 12, W2)
    elif kind == 'bars':  # cela: fundo escuro e grade a cada 8 px
        rect(px, ox, oy, ox + TS - 1, oy + TS - 1, C0)
        for y in range(TS):
            for x in range(TS):
                if rng.random() < 0.05:
                    px[ox + x, oy + y] = C1
        for bx in (2, 10):
            rect(px, ox + bx, oy, ox + bx + 2, oy + TS - 1, S2)
            rect(px, ox + bx, oy, ox + bx, oy + TS - 1, S4)
            rect(px, ox + bx + 2, oy, ox + bx + 2, oy + TS - 1, S1)
        rect(px, ox, oy + 7, ox + TS - 1, oy + 8, S2)  # travessa
        rect(px, ox, oy + 7, ox + TS - 1, oy + 7, S3)
    elif kind == 'window':  # janela gradeada: vidro transparente (o fundo aparece)
        for y in range(TS):
            for x in range(TS):
                px[ox + x, oy + y] = (40, 60, 100, 40)
        for y in range(TS):
            for x in range(TS):
                if (x - y) % 13 == 0 and 2 < x < 13:
                    px[ox + x, oy + y] = (120, 150, 200, 70)
        rect(px, ox, oy, ox + TS - 1, oy + 1, S1)       # moldura em cima
        rect(px, ox, oy, ox + 1, oy + TS - 1, S1)       # e à esquerda
        rect(px, ox, oy, ox + TS - 1, oy, S3)
        for bx in (7,):  # grade
            rect(px, ox + bx, oy, ox + bx + 1, oy + TS - 1, S2)
            rect(px, ox + bx, oy, ox + bx, oy + TS - 1, S3)
    elif kind in ('stone', 'stone2'):  # pedra da fachada em fiadas
        for y in range(TS):
            for x in range(TS):
                c = T2 if rng.random() > 0.08 else T1
                px[ox + x, oy + y] = c
        for y in (0, 8):
            rect(px, ox, oy + y, ox + TS - 1, oy + y, T0)
            rect(px, ox, oy + y + 1, ox + TS - 1, oy + y + 1, T3)
        for y in range(1, 8):
            px[ox + 0, oy + y] = T0
        for y in range(9, TS):
            px[ox + 8, oy + y] = T0
        if kind == 'stone2':  # pedra com a marca azul da polícia (faixa)
            rect(px, ox, oy + 11, ox + TS - 1, oy + 13, P1)
            rect(px, ox, oy + 11, ox + TS - 1, oy + 11, P2)


## Variações: (coluna, linha) -> (máscara, estilo, probabilidade). Mesmas
## células do city_tileset (linha 2 recheio, linha 3 topo).
TILESET_EXTRAS = {}
for _i, _style in enumerate(('seam', 'rivets', 'pipe', 'stain')):
    TILESET_EXTRAS[(_i, 2)] = (15, _style, 0.05)
for _i, _style in enumerate(('stripe', 'drain', 'crack', 'mark')):
    TILESET_EXTRAS[(_i, 3)] = (14, _style, 0.08)
GIRDERS = {
    (0, 4): (True, True, False, ()),
    (1, 4): (True, False, False, ('right_side',)),
    (2, 4): (False, False, False, ('right_side', 'left_side')),
    (3, 4): (False, True, False, ('left_side',)),
    (4, 4): (False, False, True, ('right_side', 'left_side')),
}
BACK_ROW = 5
BACK_KINDS = ['tile', 'tile2', 'stripe', 'wainscot', 'bars', 'window', 'stone', 'stone2']
SIDE_BITS = ((UP, 'top_side'), (RIGHT, 'right_side'), (DOWN, 'bottom_side'), (LEFT, 'left_side'))


def police_tileset() -> None:
    rng = random.Random(31)
    im = Image.new('RGBA', (TS * 8, TS * 6))
    px = im.load()
    for m in range(16):
        concrete_cell(px, (m % 8) * TS, (m // 8) * TS, m, rng)
    for (cx, cy), (m, style, _p) in TILESET_EXTRAS.items():
        concrete_cell(px, cx * TS, cy * TS, m, rng, style)
    for (cx, cy), (le, re, lamp, _n) in GIRDERS.items():
        girder_cell(px, cx * TS, cy * TS, le, re, lamp)
    for i, kind in enumerate(BACK_KINDS):
        back_cell(px, i * TS, BACK_ROW * TS, kind, rng)
    save(im, 'tilesets', 'police_tileset.png')
    tileset_tres()


def tileset_tres() -> None:
    """Mesma colisão do city_tileset: concreto cheio e viga de 12 px."""
    half = TS // 2
    full = f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {half}, {-half}, {half})'
    beam = (f'PackedVector2Array({-half}, {-half}, {half}, {-half}, {half}, {-half + GIRDER_H}, '
            f'{-half}, {-half + GIRDER_H})')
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
        tile(cx, cy, 1, sides, beam, 0.2 if lamp else 1.0)
    for i in range(len(BACK_KINDS)):
        tile(i, BACK_ROW, -1, [], '')
    text = '\n'.join([
        '[gd_resource type="TileSet" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://assets/tilesets/police_tileset.png" id="1_tex"]',
        '',
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_police"]',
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
        'sources/0 = SubResource("TileSetAtlasSource_police")',
        '',
    ])
    path = os.path.join(ROOT, 'tilesets', 'police_tileset.tres')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


# ---------------------------------------------------------------------------
# Enfeites de cobrir (tamanho exato do bloco de colisão)
# ---------------------------------------------------------------------------
def prop(name: str, im: Image.Image) -> None:
    save(im, 'sprites', 'props', f'police_{name}.png')


def wheel(px, cx: int, cy: int, r: int) -> None:
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            d = math.hypot(x, y)
            if d <= r + 0.3:
                px[cx + x, cy + y] = S0 if d > r - 1.2 else (S1 if d > r * 0.5 else S3)
    px[cx, cy] = S0


def car_body(px, w: int, h: int, y_top: int, flipped: bool) -> None:
    """Viatura de lado (frente à esquerda): metade de baixo azul-marinho,
    portas brancas gastas, giroflex no teto. `flipped` = de rodas para cima."""
    def Y(y: int) -> int:  # espelha na vertical para a tombada
        return (h - 1 - y) if flipped else y
    body_top = y_top + 9
    # cabine (teto e vidros)
    for y in range(y_top + 2, body_top):
        k = y - (y_top + 2)
        x0 = 10 - k
        x1 = w - 10 + k
        for x in range(max(x0, 6), min(x1, w - 6)):
            px[x, Y(y)] = S0 if y == y_top + 2 or x in (max(x0, 6), min(x1, w - 6) - 1) else (
                (40, 60, 92, 255) if (x - y) % 9 else (90, 120, 160, 255))
    for y in range(y_top + 3, body_top):  # coluna entre os vidros
        px[w // 2, Y(y)] = S0
        px[w // 2 + 1, Y(y)] = S2
    # giroflex
    gx = w // 2 - 6
    rect_y = y_top
    for x in range(gx, gx + 12):
        px[x, Y(rect_y)] = S0
        px[x, Y(rect_y + 1)] = SIREN_B if x < gx + 6 else SIREN_R
    px[gx + 2, Y(rect_y + 1)] = SIREN_BL
    px[gx + 9, Y(rect_y + 1)] = SIREN_RL
    # carroceria
    for y in range(body_top, h - 4):
        for x in range(2, w - 2):
            c = WHITE if y < body_top + 6 else P0
            if y == body_top + 6:
                c = P1
            px[x, Y(y)] = c
        px[2, Y(y)] = S0
        px[w - 3, Y(y)] = S0
    for x in range(2, w - 2):
        px[x, Y(body_top)] = S0
        px[x, Y(h - 5)] = S0
    for x in (w // 2 - 14, w // 2 + 10):  # portas
        for y in range(body_top + 1, h - 6):
            px[x, Y(y)] = S1
    px[4, Y(body_top + 3)] = AMBER       # farol
    px[w - 5, Y(body_top + 3)] = SIREN_R  # lanterna
    # amassados (tombada) e rodas
    if flipped:
        for x, y in ((14, body_top + 2), (15, body_top + 3), (40, body_top + 4), (41, body_top + 4)):
            px[x, Y(y)] = S1
    if flipped:  # assoalho (fica em cima, onde se pisa)
        rect(px, 2, 0, w - 3, 0, S0)
        rect(px, 2, 1, w - 3, 1, S3)
        rect(px, 2, 2, w - 3, 3, S1)
        rect(px, 2, 4, w - 3, 4, S0)
        rect(px, 24, 2, 56, 2, S2)   # escapamento
    for wx in (14, w - 16):
        wheel(px, wx, Y(h - 6), 5)


def car_flipped() -> None:
    """Viatura tombada de rodas para cima (bloco de 80x32 da fachada)."""
    w, h = 80, 32
    im = Image.new('RGBA', (w, h))
    px = im.load()
    car_body(px, w, h, 0, True)
    # o teto amassado encosta no chão: faixa escura de sombra embaixo
    for x in range(10, w - 10):
        px[x, h - 1] = S0
    prop('car_flipped', im)


def car_parked() -> None:
    """Viatura estacionada (bloco de 80x32 da garagem)."""
    w, h = 80, 32
    im = Image.new('RGBA', (w, h))
    px = im.load()
    car_body(px, w, h, 1, False)
    prop('car', im)


def van() -> None:
    """Furgão da polícia (bloco de 80x48 da garagem)."""
    w, h = 80, 48
    im = Image.new('RGBA', (w, h))
    px = im.load()
    box(px, 2, 4, w - 3, h - 6, WHITE, S0)
    rect(px, 3, 26, w - 4, h - 7, P0)
    rect(px, 3, 25, w - 4, 25, P1)
    rect(px, 3, 5, w - 4, 5, (226, 232, 240, 255))
    box(px, 4, 8, 18, 20, (40, 60, 92, 255), S0)        # para-brisa
    rect(px, 6, 10, 9, 10, (90, 120, 160, 255))
    for x0 in (24, 44):                                  # janelinhas gradeadas
        box(px, x0, 9, x0 + 14, 17, C0, S0)
        for bx in range(x0 + 3, x0 + 14, 3):
            rect(px, bx, 10, bx, 16, S2)
    rect(px, 62, 6, 62, h - 8, S1)                       # porta de trás
    gx = 30
    for x in range(gx, gx + 14):
        px[x, 2] = S0
        px[x, 3] = SIREN_B if x < gx + 7 else SIREN_R
    px[4, 22] = AMBER
    px[w - 4, 22] = SIREN_R
    for wx in (16, w - 18):
        wheel(px, wx, h - 6, 5)
    prop('van', im)


def jersey(px, x0: int, y0: int, w: int, h: int) -> None:
    """Barreira de concreto (perfil New Jersey) com faixas âmbar."""
    for y in range(h):
        k = y / max(1, h - 1)
        inset = int(5 * (1 - k)) if k < 0.6 else 0
        for x in range(x0 + inset, x0 + w - inset):
            c = K4 if y < 2 else K3
            if (x - x0 - y) % 12 < 5 and 3 <= y <= 7:
                c = AMBER_D
            px[x, y0 + y] = c
        px[x0 + inset, y0 + y] = K0
        px[x0 + w - inset - 1, y0 + y] = K0
    for x in range(x0 + 5, x0 + w - 5):
        px[x, y0] = K0
        px[x, y0 + 1] = K6
    for x in range(x0, x0 + w):
        px[x, y0 + h - 1] = K0


def barricade() -> None:
    """Barricada de barreiras de concreto empilhadas (bloco de 48x32)."""
    im = Image.new('RGBA', (48, 32))
    px = im.load()
    jersey(px, 0, 16, 48, 16)
    jersey(px, 6, 0, 36, 16)
    prop('barricade', im)


def sawhorse() -> None:
    """Cavalete listrado (bloco de 32x16)."""
    im = Image.new('RGBA', (32, 16))
    px = im.load()
    box(px, 0, 0, 31, 5, WHITE, S0)
    for x in range(1, 31):
        if (x // 4) % 2 == 0:
            rect(px, x, 1, x, 4, P1)
    for lx in (4, 26):
        for y in range(6, 16):
            px[lx + (y - 6) // 3, y] = S2
            px[lx - (y - 6) // 3, y] = S1
    rect(px, 2, 15, 29, 15, S0)
    px[16, 2] = AMBER
    px[16, 3] = AMBER_L
    prop('sawhorse', im)


def counter() -> None:
    """Balcão da recepção (bloco de 96x32): tampo, painel de madeira escura
    e o emblema azul no meio."""
    im = Image.new('RGBA', (96, 32))
    px = im.load()
    box(px, 0, 0, 95, 4, F2, S0)
    rect(px, 1, 1, 94, 1, (170, 180, 200, 255))
    box(px, 2, 4, 93, 31, D1, S0)
    for x in range(4, 92, 22):
        box(px, x, 7, x + 19, 28, D1, D0)
        rect(px, x + 1, 8, x + 18, 8, D2)
    # emblema (estrela da polícia)
    cx, cy = 48, 17
    for y in range(-6, 7):
        for x in range(-6, 7):
            if abs(x) + abs(y) <= 6 and (abs(x) <= 2 or abs(y) <= 2 or abs(x) == abs(y)):
                px[cx + x, cy + y] = P2 if abs(x) + abs(y) < 5 else P0
    px[cx, cy] = AMBER
    prop('counter', im)


def partition() -> None:
    """Divisória de escritório (bloco de 32x48) com vidro fosco em cima."""
    im = Image.new('RGBA', (32, 48))
    px = im.load()
    box(px, 0, 0, 31, 47, S1, S0)
    box(px, 2, 2, 29, 20, (60, 78, 108, 255), S0)
    for y in range(3, 20):
        for x in range(3, 29):
            if (x + y) % 7 == 0:
                px[x, y] = (88, 108, 140, 255)
    rect(px, 1, 22, 30, 22, S3)
    for y in range(24, 46, 6):
        rect(px, 3, y, 28, y, S0)
    # cartaz
    box(px, 9, 27, 22, 40, PA, S0)
    rect(px, 11, 30, 20, 30, S1)
    rect(px, 11, 33, 17, 33, S1)
    prop('partition', im)


def desk(name: str, w: int) -> None:
    """Mesas de escritório (bloco de w x 32): tampo no topo do bloco (é onde
    se pisa), papéis e teclado em cima dele, gaveteiro e painel embaixo."""
    im = Image.new('RGBA', (w, 32))
    px = im.load()
    rect(px, 0, 0, w - 1, 4, S0)
    rect(px, 1, 1, w - 2, 2, S3)
    rect(px, 1, 3, w - 2, 3, S2)
    rect(px, 1, 5, w - 2, 30, (20, 24, 36, 255))   # sombra embaixo da mesa
    for x0 in range(0, w, 32):
        rect(px, x0 + 3, 1, x0 + 10, 1, PA)          # papéis
        rect(px, x0 + 16, 1, x0 + 25, 1, S1)         # teclado
        box(px, x0 + 2, 5, x0 + 13, 31, S1, S0)      # gaveteiro
        for y in (10, 17, 24):
            rect(px, x0 + 4, y, x0 + 11, y, S0)
            px[x0 + 7, y + 2] = S3
        box(px, x0 + 15, 5, x0 + 29, 20, S1, S0)     # painel
        rect(px, x0 + 26, 21, x0 + 28, 31, S1)       # perna
        rect(px, x0 + 26, 21, x0 + 26, 31, S0)
        box(px, x0 + 18, 22, x0 + 23, 31, (30, 34, 50, 255), S0)  # lixeira
    prop(name, im)


def guard_post() -> None:
    """Posto do guarda (bloco de 64x32): mesa com monitores de câmera."""
    im = Image.new('RGBA', (64, 32))
    px = im.load()
    box(px, 0, 0, 63, 4, F2, S0)
    box(px, 2, 4, 61, 31, S1, S0)
    for x0 in (6, 22, 38):
        box(px, x0, 8, x0 + 13, 18, (30, 60, 70, 255), S0)
        rect(px, x0 + 2, 10, x0 + 9, 10, SCREEN)
        rect(px, x0 + 2, 13, x0 + 6, 13, SCREEN)
        px[x0 + 11, 16] = SIREN_R if x0 == 22 else SCREEN_L
    rect(px, 4, 22, 59, 22, S0)
    rect(px, 4, 23, 59, 23, S3)
    prop('guard_post', im)


def shelf(name: str, h: int) -> None:
    """Estante de arquivo morto (bloco de 48 x h) com caixas."""
    w = 48
    im = Image.new('RGBA', (w, h))
    px = im.load()
    box(px, 0, 0, w - 1, h - 1, S1, S0)
    rect(px, 1, 1, w - 2, 1, S3)
    rng = random.Random(h)
    for y0 in range(3, h - 3, 15):
        rect(px, 2, y0 + 12, w - 3, y0 + 12, S3)
        rect(px, 2, y0 + 13, w - 3, y0 + 13, S0)
        x = 3
        while x < w - 8:
            bw = rng.randrange(7, 12)
            bh = rng.randrange(7, 11)
            c = rng.choice([(122, 106, 80, 255), (104, 92, 72, 255), (90, 98, 112, 255)])
            box(px, x, y0 + 12 - bh, min(x + bw, w - 4), y0 + 11, c, S0)
            rect(px, x + 2, y0 + 14 - bh, x + 4, y0 + 14 - bh, PA)
            x += bw + 2
    prop(name, im)


# ---------------------------------------------------------------------------
# Enfeites do fundo (pés na última linha, salvo dito o contrário)
# ---------------------------------------------------------------------------
def cabinet() -> None:
    im = Image.new('RGBA', (16, 30))
    px = im.load()
    box(px, 0, 0, 15, 29, S2, S0)
    for y0 in (2, 11, 20):
        box(px, 2, y0, 13, y0 + 7, S2, S1)
        rect(px, 6, y0 + 3, 9, y0 + 3, S4)
    rect(px, 1, 1, 14, 1, S3)
    prop('cabinet', im)


def locker() -> None:
    im = Image.new('RGBA', (32, 44))
    px = im.load()
    for x0 in (0, 16):
        box(px, x0, 0, x0 + 15, 43, P0, S0)
        rect(px, x0 + 1, 1, x0 + 14, 1, P1)
        for y in (5, 7, 9):
            rect(px, x0 + 4, y, x0 + 11, y, S0)
        rect(px, x0 + 12, 20, x0 + 12, 24, S3)
    prop('locker', im)


def board() -> None:
    """Quadro de avisos com cartazes de procurados (preso pela borda de cima)."""
    im = Image.new('RGBA', (40, 26))
    px = im.load()
    box(px, 0, 0, 39, 25, D2, D0)
    rect(px, 1, 1, 38, 1, D3)
    for x0, y0, c in ((3, 3, PA), (14, 4, PB), (27, 3, PA), (6, 14, PB), (20, 14, PA)):
        box(px, x0, y0, x0 + 9, y0 + 8, c, S1)
        rect(px, x0 + 3, y0 + 2, x0 + 6, y0 + 4, S1)    # rosto do procurado
        rect(px, x0 + 2, y0 + 6, x0 + 7, y0 + 6, S1)
        px[x0 + 4, y0] = SIREN_R                         # tachinha
    prop('board', im)


def bench() -> None:
    im = Image.new('RGBA', (40, 14))
    px = im.load()
    box(px, 0, 0, 39, 3, S3, S0)
    rect(px, 1, 1, 38, 1, S4)
    box(px, 0, 5, 39, 8, S2, S0)
    for x in (3, 35):
        rect(px, x, 9, x + 1, 13, S1)
    prop('bench', im)


def cooler() -> None:
    im = Image.new('RGBA', (12, 30))
    px = im.load()
    for y in range(0, 11):
        for x in range(1, 11):
            if math.hypot((x - 5.5) / 5, (y - 5) / 5.5) < 1:
                px[x, y] = (70, 120, 170, 200) if (x + y) % 5 else (150, 190, 230, 220)
    box(px, 0, 11, 11, 29, WHITE, S0)
    rect(px, 3, 15, 4, 16, SIREN_B)
    rect(px, 7, 15, 8, 16, (150, 160, 180, 255))
    prop('cooler', im)


def cone() -> None:
    im = Image.new('RGBA', (10, 12))
    px = im.load()
    for y in range(10):
        half = 1 + y // 3
        for x in range(5 - half, 5 + half):
            px[x, y] = AMBER if (y // 3) % 2 == 0 else WHITE
        px[5 - half, y] = AMBER_D
    rect(px, 0, 10, 9, 11, S0)
    rect(px, 1, 10, 8, 10, S1)
    prop('cone', im)


def camera() -> None:
    """Câmera de segurança presa na parede (presa pela borda de cima)."""
    im = Image.new('RGBA', (14, 10))
    px = im.load()
    rect(px, 0, 0, 1, 5, S1)
    box(px, 2, 2, 12, 7, S3, S0)
    rect(px, 3, 3, 11, 3, S4)
    px[11, 5] = SIREN_R
    rect(px, 12, 4, 13, 6, S0)
    prop('camera', im)


def siren() -> None:
    """Giroflex de 12x6 (azul e vermelho) e o brilho somado dele."""
    im = Image.new('RGBA', (12, 6))
    px = im.load()
    box(px, 0, 1, 11, 5, S1, S0)
    rect(px, 1, 2, 5, 4, SIREN_B)
    rect(px, 6, 2, 10, 4, SIREN_R)
    px[2, 2] = SIREN_BL
    px[9, 2] = SIREN_RL
    rect(px, 3, 0, 8, 0, S0)
    prop('siren', im)
    g = Image.new('RGBA', (72, 40))
    g.alpha_composite(glow_image(40, 40, (60, 100, 255), 70), (0, 0))
    g.alpha_composite(glow_image(40, 40, (220, 60, 70), 55), (32, 0))
    prop('siren_glow', g)


def lamp_glow() -> None:
    """Cone de luz da luminária (somado; preso pela borda de cima)."""
    w, h = 64, 72
    g = Image.new('RGBA', (w, h))
    q = g.load()
    for y in range(h):
        half = 6 + (w / 2 - 6) * (y / h)
        for x in range(w):
            d = abs(x - (w - 1) / 2) / half
            if d < 1:
                a = int(42 * (1 - d) * (1 - y / h) ** 1.2)
                q[x, y] = (255, 214, 150, a)
    prop('lamp_glow', g)


def hang_lamp() -> None:
    """Luminária pendurada da arena (onde o Macaco se pendura): dois cabos de
    112 px (do teto da arena), calha de 48x6 (topo da calha = poleiro) e a luz embaixo."""
    w, cable, h = 48, 112, 6
    im = Image.new('RGBA', (w, cable + h + 4))
    px = im.load()
    for cx in (2, 43):
        for y in range(cable):
            px[cx, y] = S2
            px[cx + 1, y] = S0 if y % 4 == 0 else S1
    box(px, 0, cable, w - 1, cable + h - 1, S2, S0)
    rect(px, 1, cable + 1, w - 2, cable + 1, S4)
    rect(px, 8, cable + h, w - 9, cable + h + 2, LAMP)
    rect(px, 8, cable + h + 2, w - 9, cable + h + 2, AMBER_L)
    prop('hang_lamp', im)


def catwalk() -> None:
    """Passarela fina da arena (96x6, mão única) com mãos-francesas embaixo."""
    w = 96
    im = Image.new('RGBA', (w, 14))
    px = im.load()
    for x in range(w):
        px[x, 0] = S0
        px[x, 1] = S4
        px[x, 2] = AMBER_D if (x // 4) % 2 == 0 else S1
        px[x, 3] = S1 if x % 4 else S3
        px[x, 4] = S1
        px[x, 5] = S0
    for x0 in (8, w - 12):
        for i in range(8):
            px[x0 + i // 2, 6 + i] = S2
            px[x0 + 1 + i // 2, 6 + i] = S0
    prop('catwalk', im)


def tape() -> None:
    """Fita de isolamento (repete na horizontal; âmbar e grafite)."""
    im = Image.new('RGBA', (16, 5))
    px = im.load()
    for x in range(16):
        px[x, 0] = S0
        for y in (1, 2, 3):
            px[x, y] = AMBER if (x + y) % 8 < 4 else S1
        px[x, 4] = S0
    prop('tape', im)


# ---------------------------------------------------------------------------
# Fundos
# ---------------------------------------------------------------------------
def amberize(r: int, g: int, b: int) -> tuple:
    """Vermelho/laranja saturado vira âmbar (não briga com o Miguel)."""
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s > 0.35 and v > 0.35 and (h < 0.08 or h > 0.92):
        h = 0.1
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


def strip_bars(raw: Image.Image) -> Image.Image:
    """Corta as faixas quase pretas que a PixelLab põe em cima e embaixo."""
    p = raw.load()
    w, h = raw.size

    def dark_row(y: int) -> bool:
        return all(p[x, y][3] < 128 or max(p[x, y][:3]) < 16 for x in range(0, w, 4))
    top = 0
    while top < h and dark_row(top):
        top += 1
    bottom = h
    while bottom > top and dark_row(bottom - 1):
        bottom -= 1
    return raw.crop((0, top, w, bottom))


def far_background() -> None:
    raw = strip_bars(Image.open(os.path.join(REF, 'backgrounds', 'police', 'far_raw.png')).convert('RGBA'))
    out = adjust(raw, 0.85, 0.82, (10, 16, 36), 0.12, 0.9)
    save(out, 'backgrounds', 'police_far.png')
    print(f'police_far.png: {out.width}x{out.height}; cor do alto {out.getpixel((0, 0))}')


def mid_background() -> None:
    """Apaga o céu liso (preenchendo a partir de cima) e escurece."""
    raw = strip_bars(Image.open(os.path.join(REF, 'backgrounds', 'police', 'mid_raw.png')).convert('RGBA'))
    p = raw.load()
    w, h = raw.size
    sky = p[0, 0]
    seen = set()
    stack = [(x, 0) for x in range(w)]
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        c = p[x, y]
        if sum(abs(c[i] - sky[i]) for i in range(3)) > 18:
            continue
        seen.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    for x, y in seen:
        p[x, y] = CLEAR
    out = adjust(raw, 0.55, 0.45, (12, 18, 38), 0.42, 0.62)
    save(out, 'backgrounds', 'police_mid.png')
    print(f'police_mid.png: {out.width}x{out.height}')


if __name__ == '__main__':
    far_background()
    mid_background()
    police_tileset()
    car_flipped()
    car_parked()
    van()
    barricade()
    sawhorse()
    counter()
    partition()
    desk('desk', 64)
    guard_post()
    shelf('shelf', 32)
    shelf('shelf_tall', 48)
    cabinet()
    locker()
    board()
    bench()
    cooler()
    cone()
    camera()
    siren()
    lamp_glow()
    hang_lamp()
    catwalk()
    tape()
    print('arte da delegacia gerada')
