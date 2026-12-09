"""Monta os sprites da planta-robô cuspidora da Selva (JungleSpitter).

Fontes (PixelLab, em reference/enemies/jungle_spitter/):
  - closed_raw.png: planta fechada (generate-image-pixflux, 64x64);
  - open_raw.png: boca aberta (edit-image-pixen a partir da fechada).

Saídas (my-hero-son/assets/sprites/jungle_spitter/):
  - jungle_spitter.png: faixa de 4 quadros 64x64, pés (raízes) na última
    linha e centralizados: 0 fechada (núcleo apagado), 1 meio (fechada com o
    núcleo aceso: vai abrir), 2 aberta, 3 cuspindo (núcleo mais claro e a
    cabeça 1 px para trás, o tranco do cuspe).
  - jungle_spitter_seed.png: semente-granada, 2 quadros 12x12 (pisca).
  - jungle_spitter_burst.png: estouro, 5 quadros 32x32.
  - jungle_spitter_glow.png: brilho redondo 24x24 (somado) na boca, no aviso.

Uso: python tools/build_jungle_spitter.py
"""
import math
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SRC = os.path.join(ROOT, 'reference', 'enemies', 'jungle_spitter')
OUT = os.path.join(ROOT, 'my-hero-son', 'assets', 'sprites', 'jungle_spitter')
FRAME = 64
## Linha acima da qual fica a cabeça (o tranco do cuspe só mexe nela).
HEAD_BOTTOM = 41
CLOSED_CORE_DIM = 0.6
SPIT_CORE_LIGHTEN = 0.35

OUTLINE = (18, 15, 20, 255)
SEED_DARK = (36, 58, 32, 255)
SEED_MID = (73, 103, 44, 255)
SEED_LIGHT = (122, 152, 73, 255)
CORE = (252, 156, 53, 255)
CORE_HOT = (252, 220, 90, 255)
WHITE_HOT = (255, 246, 200, 255)


def is_core(c: tuple) -> bool:
    r, g, b, a = c
    return a > 0 and r > 90 and r > g + 40 and r > b + 25


def align(im: Image.Image) -> Image.Image:
    """Raízes na última linha e centralizadas na horizontal."""
    box = im.getbbox()
    out = Image.new('RGBA', (FRAME, FRAME))
    left = (FRAME - (box[2] - box[0])) // 2
    out.paste(im.crop(box), (left, FRAME - (box[3] - box[1])))
    return out


def recolor_core(im: Image.Image, fn) -> Image.Image:
    out = im.copy()
    px = out.load()
    for y in range(FRAME):
        for x in range(FRAME):
            if is_core(px[x, y]):
                px[x, y] = fn(px[x, y])
    return out


def dim(c: tuple) -> tuple:
    return (int(c[0] * CLOSED_CORE_DIM), int(c[1] * CLOSED_CORE_DIM), int(c[2] * CLOSED_CORE_DIM), 255)


def lighten(c: tuple) -> tuple:
    if c[1] < 100:  # só o miolo laranja/amarelo; o vermelho escuro da boca fica
        return c
    return tuple(int(v + (255 - v) * SPIT_CORE_LIGHTEN) for v in c[:3]) + (255,)


def recoil(im: Image.Image) -> Image.Image:
    """Cabeça 1 px para trás (esquerda) e 1 px para cima: o tranco do cuspe."""
    out = im.copy()
    head = im.crop((0, 0, FRAME, HEAD_BOTTOM))
    out.paste((0, 0, 0, 0), (0, 0, FRAME, HEAD_BOTTOM))
    out.alpha_composite(head, (-1, -1))
    # o pescoço não pode ficar com buraco: repete a linha de baixo da cabeça
    out.alpha_composite(im.crop((0, HEAD_BOTTOM - 1, FRAME, HEAD_BOTTOM)), (0, HEAD_BOTTOM - 1))
    return out


def body_strip() -> Image.Image:
    closed = align(Image.open(os.path.join(SRC, 'closed_raw.png')).convert('RGBA'))
    opened = align(Image.open(os.path.join(SRC, 'open_raw.png')).convert('RGBA'))
    frames = [recolor_core(closed, dim), closed, opened, recoil(recolor_core(opened, lighten))]
    strip = Image.new('RGBA', (FRAME * len(frames), FRAME))
    for i, f in enumerate(frames):
        strip.paste(f, (i * FRAME, 0))
    return strip


def disc(im: Image.Image, cx: float, cy: float, r: float, color: tuple) -> None:
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                px[x, y] = color


def seed_strip() -> Image.Image:
    """Semente verde de casca de metal com uma fresta quente que pisca."""
    size = 12
    strip = Image.new('RGBA', (size * 2, size))
    for i in range(2):
        f = Image.new('RGBA', (size, size))
        disc(f, 6, 6, 5.2, OUTLINE)
        disc(f, 6, 6, 4.2, SEED_DARK)
        disc(f, 5.4, 5.4, 3.2, SEED_MID)
        disc(f, 4.6, 4.4, 1.4, SEED_LIGHT)
        px = f.load()
        hot = CORE_HOT if i == 0 else CORE
        for x in range(2, 10):  # fresta quente atravessando a casca (fácil de ver no verde)
            px[x, 6] = hot
            px[x, 7] = CORE
        px[6, 6] = WHITE_HOT if i == 0 else CORE_HOT
        strip.paste(f, (i * size, 0))
    return strip


def burst_strip() -> Image.Image:
    """Estouro pequeno: clarão, anel que abre e lascas verdes."""
    size = 32
    c = size / 2
    frames = 5
    strip = Image.new('RGBA', (size * frames, size))
    for i in range(frames):
        f = Image.new('RGBA', (size, size))
        px = f.load()
        t = i / (frames - 1)
        ring = 3 + t * 11
        width = 2.6 - t * 1.4
        for y in range(size):
            for x in range(size):
                d = math.hypot(x + 0.5 - c, y + 0.5 - c)
                if i == 0 and d <= 5:
                    px[x, y] = WHITE_HOT if d <= 3 else CORE_HOT
                elif abs(d - ring) <= width:
                    px[x, y] = CORE_HOT if t < 0.4 else CORE
                elif i == 1 and d <= ring - width:
                    px[x, y] = CORE_HOT if d < 3 else CORE
        for k in range(6):  # lascas da casca voando
            a = k * math.tau / 6 + 0.4
            dist = 4 + t * 12
            x = int(c + math.cos(a) * dist)
            y = int(c + math.sin(a) * dist - t * 2)
            if 0 <= x < size - 1 and 0 <= y < size - 1 and i < frames - 1:
                px[x, y] = SEED_LIGHT
                px[x + 1, y] = SEED_MID
        strip.paste(f, (i * size, 0))
    return strip


def glow() -> Image.Image:
    size = 24
    f = Image.new('RGBA', (size, size))
    px = f.load()
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - size / 2, y + 0.5 - size / 2) / (size / 2)
            if d < 1.0:
                # degraus de luz (sem degradê liso, para combinar com o pixel art)
                level = 3 if d < 0.35 else 2 if d < 0.65 else 1
                px[x, y] = (255, 150 + level * 25, 60, 40 + level * 45)
    return f


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    body_strip().save(os.path.join(OUT, 'jungle_spitter.png'))
    seed_strip().save(os.path.join(OUT, 'jungle_spitter_seed.png'))
    burst_strip().save(os.path.join(OUT, 'jungle_spitter_burst.png'))
    glow().save(os.path.join(OUT, 'jungle_spitter_glow.png'))
    print('salvo em', OUT)


if __name__ == '__main__':
    main()
