"""Desenha por código a arte da fase de entrada (sem PixelLab).

Uso: python tools/gen_level_sprites.py
Saídas:
- my-hero-son/assets/tilesets/city_tiles.png: piso de concreto e metal da
  cidade em ruínas (células de 16x16; ver TILE_* no greybox_layout.gd).
- my-hero-son/assets/sprites/turret/: torre inimiga (base, cano, tiro).
- my-hero-son/assets/sprites/props/: poste de luz e entulho (enfeites).

Paleta noturna azul-arroxeada, no tom do fundo, para o Max (vermelho) e os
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


if __name__ == '__main__':
    tiles()
    turret()
    props()
    print('arte da fase gerada em', os.path.normpath(ROOT))
