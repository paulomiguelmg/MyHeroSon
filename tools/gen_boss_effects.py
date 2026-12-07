"""Desenha por código os efeitos dos chefes (sem PixelLab).

Uso: python tools/gen_boss_effects.py
Saída (faixas horizontais, olhando para a direita):
- my-hero-son/assets/sprites/tiger/tiger_quake.png: onda de energia âmbar
  que corre pelo chão depois do pisão do Tigre (4 quadros em laço, 40x48).
  Uma crista inclinada para a frente, com núcleo claro, línguas de energia
  subindo e pedras do chão quebrado na base. Bem mais alta e "terrosa" que
  a ondinha de choque do pouso do salto.
- my-hero-son/assets/sprites/tiger/tiger_dust.png: nuvem de poeira grande
  (6 quadros, 64x32) para pisão, frenagem e pouso do Tigre.

Sem anti-aliasing; paletas fixas. A semente aleatória é fixa para o
resultado ser sempre o mesmo.
"""
import math
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets', 'sprites', 'tiger')

# Energia âmbar (a mesma família das garras).
CORE = (255, 246, 210, 255)
AMBER_LIGHT = (255, 210, 90, 255)
AMBER = (255, 160, 40, 255)
AMBER_DARK = (220, 92, 24, 255)
AMBER_DEEP = (140, 48, 22, 255)
# Pedras do chão (concreto azulado da arena).
ROCK_LIGHT = (128, 128, 150, 255)
ROCK = (88, 88, 110, 255)
ROCK_DARK = (42, 40, 58, 255)
# Poeira (cinza-lilás, combina com o fundo noturno).
DUST_LIGHT = (196, 190, 206, 255)
DUST = (150, 144, 166, 255)
DUST_DARK = (104, 98, 124, 255)

QUAKE_W, QUAKE_H = 40, 48
QUAKE_FRAMES = 4
DUST_W, DUST_H = 64, 32
DUST_FRAMES = 6


def strip(frames: list) -> Image.Image:
    w, h = frames[0].size
    out = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames):
        out.paste(f, (i * w, 0))
    return out


def crest_height(x: float, frame: int) -> float:
    """Altura da crista na coluna x (frente = direita). Sobe devagar atrás e
    cai em degrau na frente, como uma onda quebrando."""
    peak_x = 27.0
    if x <= peak_x:
        base = 10.0 + 30.0 * (x / peak_x) ** 1.6
    else:
        base = 40.0 * max(0.0, 1.0 - ((x - peak_x) / 9.0) ** 1.4)
    wobble = 2.5 * math.sin(x * 0.9 + frame * 1.7) + 1.5 * math.sin(x * 2.3 - frame * 2.1)
    return max(0.0, base + wobble)


def quake_frame(frame: int) -> Image.Image:
    rnd = random.Random(100 + frame)
    im = Image.new('RGBA', (QUAKE_W, QUAKE_H))
    px = im.load()
    ground = QUAKE_H - 1
    for x in range(QUAKE_W):
        h = crest_height(x, frame)
        for k in range(int(h)):
            y = ground - k
            t = k / max(h, 1.0)  # 0 na base, 1 no topo
            # quanto mais perto da frente e do meio da altura, mais claro
            front = x / QUAKE_W
            if t > 0.88:
                c = AMBER_DARK
            elif t > 0.7:
                c = AMBER
            elif front > 0.45 and 0.15 < t < 0.6:
                c = CORE if (x + k + frame) % 5 else AMBER_LIGHT
            elif t < 0.12:
                c = AMBER_DEEP
            else:
                c = AMBER_LIGHT if (x * 3 + k + frame) % 7 else AMBER
            px[x, y] = c
    # línguas de energia que sobem acima da crista (mudam a cada quadro)
    for _ in range(5):
        x = rnd.randint(6, 33)
        h = int(crest_height(x, frame))
        length = rnd.randint(3, 8)
        for k in range(length):
            y = ground - h - k
            if 0 <= y < QUAKE_H:
                px[x, y] = AMBER_LIGHT if k < length // 2 else AMBER_DARK
    # pedras do chão quebrado na base (chutadas para cima)
    for _ in range(6):
        x = rnd.randint(2, 37)
        y = ground - rnd.randint(0, 14)
        size = rnd.choice([1, 2, 2, 3])
        for dx in range(size):
            for dy in range(size):
                if 0 <= x + dx < QUAKE_W and 0 <= y - dy < QUAKE_H:
                    px[x + dx, y - dy] = ROCK_LIGHT if dy == size - 1 else (ROCK if dx < size - 1 else ROCK_DARK)
    # base escura de rachadura (linha do chão)
    for x in range(QUAKE_W):
        if crest_height(x, frame) > 2 and (x + frame) % 3:
            px[x, ground] = ROCK_DARK
    return im


def dust_frame(frame: int) -> Image.Image:
    """Nuvem que cresce para os lados e sobe um pouco, ficando mais rala."""
    rnd = random.Random(7)
    im = Image.new('RGBA', (DUST_W, DUST_H))
    px = im.load()
    t = frame / (DUST_FRAMES - 1)
    puffs = []
    for i in range(9):
        side = -1 if i % 2 else 1
        spread = rnd.uniform(0.2, 1.0)
        puffs.append((side * spread, rnd.uniform(0.6, 1.0), rnd.uniform(0.0, 1.0)))
    for side_spread, size, lift in puffs:
        cx = DUST_W / 2 + side_spread * (6 + 22 * t)
        cy = DUST_H - 5 - lift * 8 * t - 2
        r = size * (4 + 5 * t) * (1.0 - 0.35 * t)
        for y in range(DUST_H):
            for x in range(DUST_W):
                d = math.hypot(x - cx, (y - cy) * 1.3)
                if d > r:
                    continue
                # quadros finais: a nuvem fica rala (pixels alternados)
                if t > 0.6 and (x + y + frame) % 2:
                    continue
                if t > 0.85 and (x * y + frame) % 3:
                    continue
                c = DUST_LIGHT if d < r * 0.45 and y < cy else (DUST if d < r * 0.8 else DUST_DARK)
                old = px[x, y]
                if old[3] == 0 or c == DUST_LIGHT:
                    px[x, y] = c
    return im


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    strip([quake_frame(i) for i in range(QUAKE_FRAMES)]).save(os.path.join(OUT, 'tiger_quake.png'))
    strip([dust_frame(i) for i in range(DUST_FRAMES)]).save(os.path.join(OUT, 'tiger_dust.png'))
    print('ok tiger_quake.png, tiger_dust.png')


if __name__ == '__main__':
    main()
