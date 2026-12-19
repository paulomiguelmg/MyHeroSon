"""Monta a arte da Planta-mãe (subchefe da Selva) a partir das poses cruas da
PixelLab em reference/bosses/jungle_mother/ e desenha por código os cipós,
a parede de cipós, o brilho do núcleo e a marca de aviso no chão.

Saída em my-hero-son/assets/sprites/jungle_mother/:
- jungle_mother.png: faixa de 5 quadros 128x128 (pés na última linha):
  0 fechada, 1 fechada respirando, 2 ataque (meio aberta), 3 aberta,
  4 aberta respirando. Respirar = parte de cima (acima do tronco) 1 px abaixo.
- jungle_mother_glow.png: brilho do núcleo (somado), 64x64.
- mother_vine.png: pedaço de cipó deitado 16x12 que se repete na horizontal.
- mother_vine_tip.png: ponta espinhosa do cipó 24x18 (olhando para a direita).
- mother_vine_wall.png: parede de cipós 32x32 que se repete na vertical.
- mother_warning.png: marca de aviso no chão (somada), 40x10.

Uso: python tools/build_jungle_mother.py
"""
import math
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SRC = os.path.join(ROOT, 'reference', 'bosses', 'jungle_mother')
OUT = os.path.join(ROOT, 'my-hero-son', 'assets', 'sprites', 'jungle_mother')

FRAME = 128
# linha acima da qual o corpo "respira" (o tronco amarrado fica parado)
BREATH_LINE = 78

OUTLINE = (8, 3, 18, 255)
SHADE = (29, 38, 39, 255)
DARK = (43, 63, 58, 255)
MID = (57, 83, 73, 255)
LIGHT = (110, 148, 110, 255)
SHINE = (143, 177, 126, 255)
METAL = (130, 125, 131, 255)
HOT = (229, 129, 87, 255)
RED = (184, 75, 75, 255)


def load(name: str) -> Image.Image:
    im = Image.open(os.path.join(SRC, name)).convert('RGBA')
    # pés na última linha e corpo centralizado na horizontal
    box = im.getbbox()
    out = Image.new('RGBA', (FRAME, FRAME))
    cx = (box[0] + box[2]) // 2
    out.alpha_composite(im, (FRAME // 2 - cx, FRAME - box[3]))
    return out


def breathe(im: Image.Image) -> Image.Image:
    top = im.crop((0, 0, FRAME, BREATH_LINE))
    out = im.copy()
    out.paste((0, 0, 0, 0), (0, 0, FRAME, BREATH_LINE))
    # a linha de baixo da parte de cima fica (sem buraco no meio)
    out.alpha_composite(im.crop((0, BREATH_LINE - 1, FRAME, BREATH_LINE)), (0, BREATH_LINE))
    out.alpha_composite(top, (0, 1))
    return out


def outline(im: Image.Image) -> None:
    px = im.load()
    w, h = im.size
    edge = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0 and px[nx, ny] != OUTLINE:
                        edge.append((x, y))
                        break
    for p in edge:
        px[p] = OUTLINE


def body_strip() -> None:
    closed = load('closed_raw.png')
    attack = load('attack_raw.png')
    opened = load('open_raw.png')
    frames = [closed, breathe(closed), attack, opened, breathe(opened)]
    strip = Image.new('RGBA', (FRAME * len(frames), FRAME))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * FRAME, 0))
    strip.save(os.path.join(OUT, 'jungle_mother.png'))


def glow() -> None:
    size = 64
    im = Image.new('RGBA', (size, size))
    px = im.load()
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - size / 2 + 0.5, y - size / 2 + 0.5) / (size / 2)
            if d < 1.0:
                a = (1.0 - d) ** 1.6
                # degraus de 4 tons (pixel art, sem degradê liso)
                a = round(a * 4) / 4
                px[x, y] = (255, int(150 + 80 * a), int(60 * a), int(200 * a))
    im.save(os.path.join(OUT, 'jungle_mother_glow.png'))


def vine_segment() -> None:
    # cipó claro (verde-folha com brilho) e espinhos de metal com ponta
    # quente: precisa se destacar no fundo verde-escuro da selva
    w, h = 16, 12
    im = Image.new('RGBA', (w, h))
    px = im.load()
    tones = (SHINE, LIGHT, LIGHT, MID, MID, DARK)
    for x in range(w):
        wave = 1 if (x // 4) % 2 else 0
        for i, tone in enumerate(tones):
            y = 4 + wave + i
            if y < h - 1:
                px[x, y] = tone
    for tx in (3, 11):
        wave = 1 if (tx // 4) % 2 else 0
        px[tx, 3 + wave] = METAL
        px[tx, 2 + wave] = METAL
        px[tx, 1 + wave] = HOT
    outline(im)
    # nas laterais o pedaço emenda com o próximo (sem contorno)
    for y in range(h):
        for x in (0, w - 1):
            inner = px[1 if x == 0 else w - 2, y]
            if px[x, y] == OUTLINE and inner[3] > 0 and inner != OUTLINE:
                px[x, y] = inner
    im.save(os.path.join(OUT, 'mother_vine.png'))


def vine_tip() -> None:
    w, h = 24, 18
    im = Image.new('RGBA', (w, h))
    px = im.load()
    # cabeça em gota apontando para a direita, com a boca quente na frente
    for y in range(h):
        for x in range(w):
            dx = (x - 8) / 10.0
            dy = (y - 11) / (6.0 - max(0.0, x - 8) * 0.35)
            if x < 20 and dx * dx + dy * dy <= 1.0:
                px[x, y] = SHINE if y < 8 else (LIGHT if y < 11 else MID)
    for x in range(11, 22):
        px[x, 11] = HOT
        if x < 19:
            px[x, 12] = RED
    for x, y in ((5, 5), (9, 4), (13, 6), (3, 7)):
        px[x, y] = METAL
        px[x, y - 1] = HOT
    for y in range(12, h - 1):
        for x in range(0, 3):
            px[x, y] = MID
    outline(im)
    im.save(os.path.join(OUT, 'mother_vine_tip.png'))


def vine_wall() -> None:
    w, h = 32, 32
    im = Image.new('RGBA', (w, h))
    px = im.load()
    for y in range(h):
        for k, phase in enumerate((0.0, math.pi)):
            cx = 16 + 8 * math.sin(2 * math.pi * y / h + phase)
            for x in range(w):
                d = abs(x - cx)
                if d <= 4.5:
                    tone = LIGHT if x - cx < -2 else (MID if d < 2.5 else DARK)
                    # o cipó da frente alterna a cada meia volta (trançado)
                    front = (math.cos(2 * math.pi * y / h + phase) > 0)
                    if px[x, y][3] == 0 or front:
                        px[x, y] = tone
    for x, y in ((6, 5), (25, 13), (8, 22), (23, 29)):
        px[x, y] = METAL
        px[x + (1 if x < 16 else -1), y] = METAL
    outline(im)
    # contorno não pode fechar em cima/embaixo (a textura se repete)
    im.save(os.path.join(OUT, 'mother_vine_wall.png'))


def warning() -> None:
    w, h = 40, 10
    im = Image.new('RGBA', (w, h))
    px = im.load()
    for y in range(h):
        for x in range(w):
            d = ((x - w / 2 + 0.5) / (w / 2)) ** 2 + ((y - h / 2 + 0.5) / (h / 2)) ** 2
            if d < 1.0:
                a = round((1.0 - d) * 3) / 3
                px[x, y] = (255, 120, 60, int(220 * a))
    im.save(os.path.join(OUT, 'mother_warning.png'))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    body_strip()
    glow()
    vine_segment()
    vine_tip()
    vine_wall()
    warning()
    print('ok', OUT)
