"""Monta os golpes de garra laser da Forma Tigre.

Corpos: poses-chave da PixelLab (reference/hero_tiger/claw_bodies/) e os
quadros do meio (claw_bodies/tweens/t_<golpe>_<i>.png), feitos pelo
animate-with-text-v3 com o 1º e o último quadro fixos. Os golpes são
encadeados: cada um começa na pose em que o anterior terminou, então o combo
não pula de pose. O borrão de movimento amarelo da PixelLab vira âmbar aqui.
As 3 garras de luz são desenhadas nas poses-chave, saindo da mão na linha do
antebraço. O rastro extra dos arranhões é um efeito separado
(tools/gen_effect_sprites.py, claw_swipe_*).

Uso: python tools/build_claw_attack.py
Saída: assets/sprites/hero_tiger/hero_tiger_claw_1..4.png (quadros de 96x128).
"""
import math
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son')
BODIES = os.path.join(os.path.dirname(__file__), '..', 'reference', 'hero_tiger', 'claw_bodies')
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

# Mãos de cada pose: lista de (x, y no corpo 96x64, ângulo do antebraço em
# graus: 0 = frente, 90 = baixo, -90 = cima). Lista vazia = garras recolhidas.
# Golpes de duas mãos têm duas entradas.
HANDS = {
    'base': [],
    'high': [(63.0, 8.0, -45.0)],          # direita no alto
    'low': [(70.0, 39.0, 27.0)],           # direita embaixo, à frente
    'lhigh': [(36.0, 6.0, -105.0)],        # esquerda erguida atrás da cabeça
    'llow': [(68.0, 39.0, 18.0)],          # esquerda cortou, na cintura
    'xhigh': [(41.0, 4.0, -100.0), (62.0, 4.0, -75.0)],  # duas mãos no alto, cruzadas
    'xlow': [(79.0, 36.0, 5.0), (62.0, 45.0, 30.0)],     # duas garras abertas à frente
    'thrust': [(70.0, 36.0, -4.0)],
}

# (corpo, garras desenhadas: pose de HANDS ou None, fração do tamanho 0..1).
# Corpo 'nome' = pose-chave; 'tween:i' = quadro do meio i desse golpe.
# Cada item é 1 quadro a 30 FPS.
# Fúria alternada: direita descendo, esquerda descendo, direita subindo e o X
# com as duas garras.
TIMELINES = {
    # direita descendo (alto -> baixo à frente, com borrão)
    'claw_1': [('rdown:0', 'high', 1.0), ('rdown:1', None, 0), ('rdown:2', None, 0),
               ('rdown:3', None, 0), ('rdown:4', None, 0), ('rdown:5', None, 0),
               ('rdown:6', 'low', 1.0)],
    # esquerda: a mão de trás sobe e corta (começa onde o golpe 1 parou)
    'claw_2': [('ldown:1', None, 0), ('ldown:2', None, 0), ('ldown:3', None, 0),
               ('ldown:4', None, 0), ('ldown:5', None, 0), ('ldown:6', 'llow', 1.0)],
    # direita subindo (começa onde o golpe 2 parou)
    'claw_3': [('rup:1', None, 0), ('rup:2', None, 0), ('rup:3', None, 0),
               ('rup:4', None, 0), ('rup:5', None, 0), ('rup:6', 'high', 1.0)],
    # X com as duas garras (começa onde o golpe 3 parou; segura o fim)
    'claw_4': [('xcut:1', None, 0), ('xcut:2', None, 0), ('xcut:3', None, 0),
               ('xcut:4', None, 0), ('xcut:5', None, 0), ('xcut:6', 'xlow', 1.0),
               ('xcut:6', 'xlow', 1.0), ('xcut:6', 'xlow', 0.5)],
}

## Borrão de movimento da PixelLab (amarelo puro) -> âmbar das garras.
SMEAR_DEEP = (190, 80, 20, 255)


def _is_smear(p: tuple) -> bool:
    return p[3] > 0 and p[0] > 220 and p[1] > 190 and p[2] < 100


def _amber_smear(body: Image.Image) -> Image.Image:
    """Borda escura, meio âmbar, miolo claro (2 px para dentro)."""
    out = body.copy()
    w, h = body.size
    smear = {(x, y) for y in range(h) for x in range(w) if _is_smear(body.getpixel((x, y)))}
    for x, y in smear:
        depth = 0
        for r in (1, 2):
            if all((x + dx, y + dy) in smear for dx in (-r, 0, r) for dy in (-r, 0, r)):
                depth = r
        out.putpixel((x, y), CORE if depth == 2 else (MID if depth == 1 else EDGE))
    return out


def _load_body(source: str) -> Image.Image:
    if ':' in source:
        tween, index = source.split(':')
        path = os.path.join(BODIES, 'tweens', f't_{tween}_{index}.png')
    else:
        path = os.path.join(BODIES, f'{source}.png')
    return _amber_smear(Image.open(path).convert('RGBA'))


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
    for i, (source, claws, size) in enumerate(timeline):
        body = _load_body(source)
        frame = Image.new('RGBA', (BODY_W, OUT_H))
        frame.alpha_composite(body, (0, PAD_TOP))
        for hand in (HANDS[claws] if claws else []):
            for (x, y), c in _claw_pixels((hand[0], hand[1] + PAD_TOP), hand[2], CLAW_LENGTH * size).items():
                frame.putpixel((x, y), c)
        out.paste(frame, (i * BODY_W, 0))
    path = os.path.join(OUT, f'hero_tiger_{name}.png')
    out.save(path)
    print(f'{name}: {len(timeline)} quadros em {os.path.normpath(path)}')


if __name__ == '__main__':
    for golpe in TIMELINES:
        build(golpe)
