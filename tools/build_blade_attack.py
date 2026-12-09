"""Monta as animações de golpe do Miguel com a lâmina desenhada por código.

Por quê: a lâmina gerada pela PixelLab muda de tamanho entre os quadros e o
arco de efeito não acompanhava a ponta. Aqui a PixelLab fornece só o CORPO
(poses do braço); a lâmina tem sempre o mesmo comprimento, sai da mão e gira
de pouco em pouco, e o rastro é desenhado entre a posição anterior e a atual
da lâmina, então acompanha exatamente.

Uso:
  python tools/build_blade_attack.py extract slash_1 [pose1.png pose2.png ...]  # tira a lâmina das poses (uma vez)
  python tools/build_blade_attack.py build slash_1     # gera assets/sprites/hero/hero_slash_1.png

Corpos sem lâmina ficam em reference/hero/attack_bodies/<golpe>_body.png
e a mão de cada corpo em <golpe>_hands.json.
A linha do tempo (corpo, ângulo e tamanho da lâmina em cada quadro) fica em
TIMELINES, logo abaixo. Ângulo em graus: 0 = reto à frente, 90 = para baixo,
-90 = para cima. Cada item da linha do tempo é 1 quadro a 30 FPS.
"""
import json
import math
import os
import sys

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son')
HERO = os.path.join(ROOT, 'assets', 'sprites', 'hero')
BODIES = os.path.join(os.path.dirname(__file__), '..', 'reference', 'hero', 'attack_bodies')
FRAME_W, FRAME_H = 128, 64
## Quadro final: 128x128, com o corpo no meio (32 px de folga em cima para a
## lâmina erguida e 32 embaixo). Centralizado, os pés continuam no mesmo lugar.
OUT_H = 128
PAD_TOP = 32

WHITE = (255, 255, 255, 255)
PINK = (255, 196, 186, 255)
RED = (240, 36, 44, 255)
DARK_RED = (150, 12, 36, 255)

## Comprimento da lâmina (px) e meia-largura no meio dela.
BLADE_LENGTH = 46.0
BLADE_HALF_WIDTH = 1.6
## O rastro começa a partir desta fração da lâmina (perto da mão não tem rastro).
SMEAR_INNER = 0.55
## Ombro (pivô do rastro) no quadro final 128x128, olhando para a direita.
SHOULDER = (62.0, 64.0)
## Grossura máxima do rastro (px) na frente e no trecho antigo.
SMEAR_THICK = 7.0
OLD_SMEAR_THICK = 3.0

## Pedaços vermelhos a partir deste tamanho (px) são lâmina, não detalhe da armadura.
MIN_BLADE_PIECE = 6
## Chão no quadro final (linha dos pés): a ponta e o rastro não passam dele.
GROUND_Y = 95

# Arco limpo: raio (px) do círculo em volta do ombro onde a ponta da lâmina
# cai em cada quadro. O comprimento da lâmina se ajusta (entre ARC_MIN e
# ARC_MAX) para isso. Golpe fora desta lista usa BLADE_LENGTH fixo.
ARC_RADIUS = {'slash_1': 62.0}
ARC_MIN, ARC_MAX = 30.0, 58.0

# (corpo, ângulo da lâmina, fração do tamanho da lâmina 0..1, mostrar rastro)
TIMELINES = {
    'slash_1': [
        # corpos: 0 braço atrás da cabeça, 1 braço no alto à frente,
        # 2 braço reto à frente, 3 braço descendo à frente,
        # 4 braço passou do quadril (lâmina até atrás do pé de trás)
        (0, None, 1.0, False),  # preparação
        (1, None, 1.0, True),   # corte liga: lâmina no alto
        (2, None, 1.0, True),   # passa reto à frente
        (3, None, 1.0, True),   # desce na frente
        (4, None, 1.0, True),   # raspa o chão e termina atrás da perna de trás
        (4, None, 1.0, True),   # rastro esfriando
        (4, None, 1.0, False),
        (4, None, 0.6, False),  # lâmina recolhendo
        (4, None, 0.3, False),
    ],
}


def _is_blade_color(p: tuple) -> bool:
    return p[3] > 0 and p[0] > 140 and p[0] > p[1] * 1.8 and p[0] > p[2] * 1.6


def _red_components(frame: Image.Image) -> list:
    """Grupos de pixels cor de lâmina, do maior para o menor."""
    seen = set()
    comps: list = []
    for y in range(FRAME_H):
        for x in range(FRAME_W):
            if (x, y) in seen or not _is_blade_color(frame.getpixel((x, y))):
                continue
            stack = [(x, y)]
            comp = []
            seen.add((x, y))
            while stack:
                cx, cy = stack.pop()
                comp.append((cx, cy))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < FRAME_W and 0 <= ny < FRAME_H and (nx, ny) not in seen \
                                and _is_blade_color(frame.getpixel((nx, ny))):
                            seen.add((nx, ny))
                            stack.append((nx, ny))
            comps.append(comp)
    return sorted(comps, key=len, reverse=True)


def extract(name: str, sources: list) -> None:
    """Tira a lâmina gerada de cada pose e guarda o corpo, a posição da mão e
    o ângulo da lâmina (que segue o antebraço, pulso firme).

    `sources`: imagens 128x64 das poses com lâmina, em ordem. Sem lista, usa
    os quadros de assets/sprites/hero/hero_<golpe>.png."""
    if sources:
        src = Image.new('RGBA', (FRAME_W * len(sources), FRAME_H))
        for i, path in enumerate(sources):
            src.alpha_composite(Image.open(path).convert('RGBA'), (i * FRAME_W, 0))
    else:
        src = Image.open(os.path.join(HERO, f'hero_{name}.png')).convert('RGBA')
    count = src.width // FRAME_W
    out = Image.new('RGBA', src.size)
    hands = []
    torso = (FRAME_W / 2, 34)
    for i in range(count):
        frame = src.crop((i * FRAME_W, 0, (i + 1) * FRAME_W, FRAME_H))
        comps = _red_components(frame)
        blade = comps[0]
        # mão = ponta da lâmina mais perto do tronco
        hand = min(blade, key=lambda p: (p[0] - torso[0]) ** 2 + (p[1] - torso[1]) ** 2)
        tip = max(blade, key=lambda p: (p[0] - hand[0]) ** 2 + (p[1] - hand[1]) ** 2)
        angle = math.degrees(math.atan2(tip[1] - hand[1], tip[0] - hand[0]))
        hands.append([hand[0], hand[1], round(angle, 1), round(math.dist(hand, tip), 1)])
        # apaga a lâmina e os pedaços soltos dela (os detalhes vermelhos da
        # armadura são pequenos, menores que MIN_BLADE_PIECE)
        for comp in comps:
            if comp is blade or len(comp) >= MIN_BLADE_PIECE:
                for p in comp:
                    frame.putpixel(p, (0, 0, 0, 0))
        out.paste(frame, (i * FRAME_W, 0))
    os.makedirs(BODIES, exist_ok=True)
    out.save(os.path.join(BODIES, f'{name}_body.png'))
    with open(os.path.join(BODIES, f'{name}_hands.json'), 'w') as f:
        json.dump(hands, f)
    print(f'{count} corpos salvos; mãos: {hands}')


def _blade_pixels(hand: tuple, angle: float, length: float) -> dict:
    """Pixels da lâmina: núcleo claro, borda vermelha, ponta afinando."""
    pixels = {}
    if length < 1.0:
        return pixels
    ux, uy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    reach = int(length) + 3
    for y in range(int(hand[1]) - reach, int(hand[1]) + reach + 1):
        for x in range(int(hand[0]) - reach, int(hand[0]) + reach + 1):
            if not (0 <= x < FRAME_W and 0 <= y < OUT_H):
                continue
            dx, dy = x - hand[0], y - hand[1]
            t = dx * ux + dy * uy           # ao longo da lâmina
            d = abs(-dx * uy + dy * ux)     # distância do eixo
            if t < 1.0 or t > length:
                continue
            tip = min(1.0, (length - t) / 6.0)  # afina nos últimos 6 px
            half = BLADE_HALF_WIDTH * (0.35 + 0.65 * tip)
            if d > half:
                continue
            pixels[(x, y)] = WHITE if d < half * 0.35 else (PINK if d < half * 0.7 else RED)
    return pixels


def _arc_length(hand: tuple, angle: float, radius: float) -> float:
    """Comprimento da lâmina para a ponta cair no círculo `radius` em volta do
    ombro (arco limpo), sem passar do chão."""
    ux, uy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    dx, dy = hand[0] - SHOULDER[0], hand[1] - SHOULDER[1]
    along = dx * ux + dy * uy
    disc = along * along - (dx * dx + dy * dy) + radius * radius
    length = -along + math.sqrt(disc) if disc >= 0 else BLADE_LENGTH
    length = max(ARC_MIN, min(ARC_MAX, length))
    if uy > 0.01:  # apontando para baixo: a ponta para no chão
        length = min(length, (GROUND_Y - hand[1]) / uy)
    return length


def _tip(hand: tuple, angle: float, length: float) -> tuple:
    a = math.radians(angle)
    return (hand[0] + math.cos(a) * length, hand[1] + math.sin(a) * length)


def _smear_pixels(tip0: tuple, tip1: tuple, thick0: float, thick1: float, dim: bool) -> dict:
    """Rastro: faixa curva que segue o caminho da ponta da lâmina, de tip0 até
    tip1, girando em volta do ombro. A grossura vai de thick0 (atrás) até
    thick1 (na frente) e a faixa cresce para dentro (para o ombro)."""
    pixels = {}
    p = SHOULDER
    r0, r1 = math.dist(tip0, p), math.dist(tip1, p)
    a0 = math.atan2(tip0[1] - p[1], tip0[0] - p[0])
    a1 = math.atan2(tip1[1] - p[1], tip1[0] - p[0])
    # menor giro entre os dois ângulos
    while a1 - a0 > math.pi:
        a1 -= 2 * math.pi
    while a0 - a1 > math.pi:
        a1 += 2 * math.pi
    travel = abs(a1 - a0) * max(r0, r1) + abs(r1 - r0)
    steps = max(8, int(travel * 3))
    for k in range(steps + 1):
        s = k / steps
        a = a0 + (a1 - a0) * s
        r = r0 + (r1 - r0) * s
        if math.sin(a) > 0.01:  # embaixo do ombro: o arco anda rente ao chão
            r = min(r, (GROUND_Y - p[1]) / math.sin(a))
        thick = thick0 + (thick1 - thick0) * s
        d = 0.0
        while d <= thick:
            x = round(p[0] + math.cos(a) * (r - d))
            y = round(p[1] + math.sin(a) * (r - d))
            if 0 <= x < FRAME_W and 0 <= y <= GROUND_Y:
                u = d / max(thick, 0.01)  # 0 = borda de fora
                if dim:
                    color = DARK_RED
                elif s > 0.6:
                    color = WHITE if u < 0.2 else (PINK if u < 0.5 else RED)
                else:
                    color = PINK if u < 0.25 else (RED if u < 0.7 else DARK_RED)
                old = pixels.get((x, y))
                if old is None or _rank(color) > _rank(old):
                    pixels[(x, y)] = color
            d += 0.5
    return pixels


def _rank(color: tuple) -> int:
    return {DARK_RED: 0, RED: 1, PINK: 2, WHITE: 3}[color]


def build(name: str) -> None:
    bodies = Image.open(os.path.join(BODIES, f'{name}_body.png')).convert('RGBA')
    with open(os.path.join(BODIES, f'{name}_hands.json')) as f:
        hands = [tuple(h) for h in json.load(f)]
    # ângulo None na linha do tempo = o da pose (lâmina na linha do antebraço)
    timeline = TIMELINES[name]
    out = Image.new('RGBA', (FRAME_W * len(timeline), OUT_H))
    previous = None
    older = None
    for i, (body_index, angle, size, smear) in enumerate(timeline):
        body = bodies.crop((body_index * FRAME_W, 0, (body_index + 1) * FRAME_W, FRAME_H))
        hand = (hands[body_index][0], hands[body_index][1] + PAD_TOP)
        if angle is None:
            angle = hands[body_index][2]
        length = BLADE_LENGTH
        if name in ARC_RADIUS:
            length = _arc_length(hand, angle, ARC_RADIUS[name])
        length *= size
        frame = Image.new('RGBA', (FRAME_W, OUT_H))
        # 1. rastro (atrás do corpo, para não cobrir o rosto): o trecho
        #    antigo fino e escuro, o mais novo grosso e claro
        tip = _tip(hand, angle, length)
        if smear and older is not None and previous is not None:
            for (x, y), c in _smear_pixels(older, previous, 0.5, OLD_SMEAR_THICK, True).items():
                frame.putpixel((x, y), c)
        if smear and previous is not None:
            for (x, y), c in _smear_pixels(previous, tip, OLD_SMEAR_THICK, SMEAR_THICK, False).items():
                frame.putpixel((x, y), c)
        # 2. corpo
        frame.alpha_composite(body, (0, PAD_TOP))
        # 3. lâmina por cima
        for (x, y), c in _blade_pixels(hand, angle, length).items():
            frame.putpixel((x, y), c)
        print(f'  quadro {i}: corpo {body_index}, ângulo {angle:.0f}, lâmina {length:.0f} px')
        out.paste(frame, (i * FRAME_W, 0))
        older = previous if smear else None
        previous = tip
    path = os.path.join(HERO, f'hero_{name}.png')
    out.save(path)
    print(f'{len(timeline)} quadros salvos em {os.path.normpath(path)}')


if __name__ == '__main__':
    if len(sys.argv) < 3 or sys.argv[1] not in ('extract', 'build'):
        print(__doc__)
        sys.exit(1)
    if sys.argv[1] == 'extract':
        extract(sys.argv[2], sys.argv[3:])
    else:
        build(sys.argv[2])
