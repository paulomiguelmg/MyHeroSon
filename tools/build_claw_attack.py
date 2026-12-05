"""Monta os golpes de garra laser da Forma Tigre.

A PixelLab fornece só as poses do corpo (reference/hero_tiger/claw_bodies/);
as 3 garras de luz âmbar são desenhadas aqui, saindo da mão na linha do
antebraço (pulso firme). O rastro dos arranhões é um efeito separado
(tools/gen_effect_sprites.py, claw_swipe_*).

Uso: python tools/build_claw_attack.py
Saída: assets/sprites/hero_tiger/hero_tiger_claw_1/2/3.png (quadros de 96x128).
"""
import math
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son')
BODIES = os.path.join(ROOT, 'reference', 'hero_tiger', 'claw_bodies')
OUT = os.path.join(ROOT, 'assets', 'sprites', 'hero_tiger')
BODY_W, BODY_H = 96, 64
## Quadro final 96x128: 32 px de folga em cima e embaixo (garra erguida não
## corta); centralizado, os pés ficam no mesmo lugar dos quadros de 64.
OUT_H = 128
PAD_TOP = 32

CORE = (255, 244, 200, 255)
MID = (255, 176, 48, 255)
EDGE = (226, 104, 24, 255)

## Comprimento das garras (px), abertura entre elas (graus) e distância
## entre as bases (px).
CLAW_LENGTH = 11.0
CLAW_SPREAD = 13.0
CLAW_GAP = 1.6

# Mão (x, y no corpo 96x64) e ângulo do antebraço (graus: 0 = frente,
# 90 = baixo, -90 = cima) de cada pose.
HANDS = {
    'base': None,  # garras recolhidas
    'high': (63.0, 8.0, -45.0),
    'low': (70.0, 39.0, 27.0),
    'thrust': (70.0, 36.0, -4.0),
}

# (corpo, fração do tamanho das garras 0..1). Cada item é 1 quadro a 30 FPS.
TIMELINES = {
    # arranhão descendo: ergue a garra e corta para baixo na frente
    'claw_1': [('high', 0.6), ('high', 1.0), ('low', 1.0), ('low', 1.0), ('low', 1.0),
               ('low', 1.0), ('low', 0.6), ('base', 0.0)],
    # arranhão subindo: de baixo para o alto
    'claw_2': [('low', 0.6), ('low', 1.0), ('high', 1.0), ('high', 1.0), ('high', 1.0),
               ('high', 1.0), ('high', 0.6), ('base', 0.0)],
    # investida final: garras esticadas à frente
    'claw_3': [('base', 0.0), ('thrust', 1.0), ('thrust', 1.0), ('thrust', 1.0), ('thrust', 1.0),
               ('thrust', 1.0), ('thrust', 1.0), ('thrust', 0.6), ('thrust', 0.3), ('base', 0.0)],
}


def _claw_pixels(hand: tuple, angle: float, length: float) -> dict:
    """3 garras finas e retas, abertas em leque, núcleo claro."""
    pixels = {}
    if length < 1.0:
        return pixels
    base = math.radians(angle)
    px, py = -math.sin(base), math.cos(base)  # perpendicular
    for k in (-1, 0, 1):
        a = base + math.radians(CLAW_SPREAD * k)
        ux, uy = math.cos(a), math.sin(a)
        sx, sy = hand[0] + px * CLAW_GAP * k, hand[1] + py * CLAW_GAP * k
        steps = int(length * 3)
        for s in range(steps + 1):
            t = length * s / steps
            x, y = round(sx + ux * t), round(sy + uy * t)
            if not (0 <= x < BODY_W and 0 <= y < OUT_H):
                continue
            near_tip = t > length - 3
            color = MID if near_tip else CORE
            pixels[(x, y)] = color
            # borda: um pixel de cada lado (só onde ainda não tem núcleo)
            for ex, ey in ((round(x + px), round(y + py)), (round(x - px), round(y - py))):
                if 0 <= ex < BODY_W and 0 <= ey < OUT_H and (ex, ey) not in pixels and not near_tip:
                    pixels[(ex, ey)] = EDGE
    return pixels


def build(name: str) -> None:
    timeline = TIMELINES[name]
    out = Image.new('RGBA', (BODY_W * len(timeline), OUT_H))
    for i, (body_name, size) in enumerate(timeline):
        body = Image.open(os.path.join(BODIES, f'{body_name}.png')).convert('RGBA')
        frame = Image.new('RGBA', (BODY_W, OUT_H))
        frame.alpha_composite(body, (0, PAD_TOP))
        hand = HANDS[body_name]
        if hand is not None:
            for (x, y), c in _claw_pixels((hand[0], hand[1] + PAD_TOP), hand[2], CLAW_LENGTH * size).items():
                frame.putpixel((x, y), c)
        out.paste(frame, (i * BODY_W, 0))
    path = os.path.join(OUT, f'hero_tiger_{name}.png')
    out.save(path)
    print(f'{name}: {len(timeline)} quadros em {os.path.normpath(path)}')


if __name__ == '__main__':
    for golpe in TIMELINES:
        build(golpe)
