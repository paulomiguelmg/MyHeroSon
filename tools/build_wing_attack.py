"""Monta os golpes "Asas-lâmina" da Forma Morcego.

As asas mecânicas abrem das costas e cortam. O corpo vem de poses-chave da
PixelLab (reference/hero_bat/wing_bodies/<pose>_raw.png, edit-image-pixen a
partir da pose base); as asas e o rastro vermelho do corte são desenhados aqui
por código, então ficam iguais em todos os quadros.

Combo no chão (cada golpe começa na pose em que o anterior parou):
- wing_1: a asa da frente desce cortando à frente (preparação -> estocada).
- wing_2: a asa de trás passa por baixo e sobe (estocada -> corpo subindo).
- wing_3: giro com as duas asas abertas e pose final de força (golpe forte).
No ar: wing_air, o corpo encolhido dá uma volta inteira com as asas abertas
como uma hélice (o quadro inteiro gira com o truque do RotSprite).

As asas moram nas costas: todo golpe começa com as duas asas dobradas
(`FOLDED`, a mesma pose das animações de movimento, que vêm do
tools/build_bat_wings_folded.py), desdobra (`blend`), corta e dobra de volta.
Rasante (`swoop`): corpo de planador (pose `glide`, edit-image-pixen) com as
asas abertas, inclinado seguindo o "V" por RotSprite.

Regras: o arco sai das costas (raiz da asa no ombro), nunca da mão; pés na
mesma linha (linha 96 do quadro de 128x128, como os outros golpes).

Uso: python tools/build_wing_attack.py [--sheet previa.png]
Saída: my-hero-son/assets/sprites/hero_bat/hero_bat_wing_1..3.png e
hero_bat_wing_air.png e hero_bat_swoop.png (faixas de quadros 128x128).
"""
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
BODIES = os.path.join(HERE, '..', 'reference', 'hero_bat', 'wing_bodies')
OUT = os.path.join(HERE, '..', 'my-hero-son', 'assets', 'sprites', 'hero_bat')

FRAME = 128
## Onde o corpo de 96x64 entra no quadro de 128x128 (pés na linha 96).
BODY_X, BODY_Y = 16, 32
BODY_W, BODY_H = 96, 64

# Paleta (a mesma família de cores da Forma Morcego).
OUTLINE = (17, 14, 32, 255)
MEMBRANE = (47, 46, 55, 255)
MEMBRANE_LIGHT = (59, 60, 68, 255)
SPAR = (84, 86, 96, 255)
JOINT = (145, 147, 159, 255)
RED_DARK = (89, 25, 29, 255)
RED = (178, 34, 43, 255)
RED_HOT = (236, 70, 72, 255)
RED_CORE = (255, 196, 186, 255)

## Linha dos pés no quadro: o rastro nunca passa do chão.
GROUND_Y = BODY_Y + BODY_H - 1

## Raiz das asas (ombro de trás, nas costas) em cada pose, no corpo 96x64.
ROOTS = {
    'windup': (38, 31),
    'lunge': (42, 29),
    'rise': (41, 30),
    'spread': (47, 29),
    'tuck': (46, 26),
    'glide': (44, 30),
}

## Última linha da cabeça (queixo) nas poses de lado: a asa sai das costas,
## então a cabeça fica sempre na frente dela (o rosto não some no corte).
NECK_Y = {
    'windup': 28,
    'lunge': 28,
    'rise': 28,
}

## Poses no ar (sem pés no chão; o corpo entra no quadro em `body_y`).
AIR_POSES = {'tuck', 'glide'}

## Abertura máxima do leque de dedos da asa (graus entre dedos).
FAN = 33.0
## Parte do comprimento que é o "braço" da asa (até o pulso).
ARM_PART = 0.42
## Abaixo dessa abertura a asa está dobrada: energia apagada.
FOLDED_GLOW = 0.3

## Asa dobrada nas costas (a mesma em todas as animações de movimento e no
## começo/fim dos golpes): o braço sobe para trás do ombro (o "cotovelo"
## aparece atrás da cabeça) e os dedos descem colados às costas.
FOLDED = {'angle': -150, 'len': 30, 'arm_len': 9, 'bend': -112, 'open': 0.12, 'fan': -1}
## A segunda asa (do outro lado do corpo) fica um pouco mais para trás e acima.
FOLDED_FAR_SHIFT = (-2, -1)


def _load_body(name: str) -> Image.Image:
    """Pose da PixelLab com os pés na última linha (64)."""
    raw = Image.open(os.path.join(BODIES, f'{name}_raw.png')).convert('RGBA')
    if name in AIR_POSES:
        return raw  # no ar: sem chão
    dy = BODY_H - raw.getbbox()[3]
    out = Image.new('RGBA', (BODY_W, BODY_H))
    out.alpha_composite(raw, (0, dy))
    return out


def _dir(angle: float) -> tuple:
    a = math.radians(angle)
    return math.cos(a), math.sin(a)


def _pt(origin: tuple, angle: float, dist: float) -> tuple:
    dx, dy = _dir(angle)
    return origin[0] + dx * dist, origin[1] + dy * dist


def _outline(layer: Image.Image) -> Image.Image:
    """Contorno de 1 px (4 vizinhos) em volta do que foi desenhado."""
    out = layer.copy()
    src = layer.load()
    dst = out.load()
    w, h = layer.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3]:
                    dst[x, y] = OUTLINE
                    break
    return out


def wing(root: tuple, angle: float, length: float, opening: float, fan_side: int,
         bend: float = 0.0, arm_len: float = -1.0, size: int = FRAME) -> Image.Image:
    """Asa mecânica de morcego: braço até o pulso, 3 dedos em leque e a
    membrana grafite entre eles. A borda de ataque (braço + 1º dedo) é a
    lâmina: linha vermelha com miolo quente. `fan_side` (+1/-1) diz para que
    lado a membrana se abre (fica atrás do movimento, como um rastro).
    `bend` dobra os dedos em relação ao braço (0 = asa esticada; ~-110 =
    asa dobrada, dedos pendurados ao longo das costas) e `arm_len` fixa o
    comprimento do braço (negativo = proporcional a `length`). Asa pouco
    aberta (`opening` < FOLDED_GLOW) fica com a energia apagada (vermelho
    escuro, sem miolo quente): é a asa em repouso nas costas."""
    layer = Image.new('RGBA', (size, size))
    if length < 2.0:
        return layer
    d = ImageDraw.Draw(layer)
    wrist = _pt(root, angle, length * ARM_PART if arm_len < 0.0 else arm_len)
    base = angle + bend
    finger_len = [length * (1 - ARM_PART), length * 0.56, length * 0.44]
    tips = [_pt(wrist, base + fan_side * opening * FAN * k, finger_len[k]) for k in range(3)]
    tail = _pt(root, base + fan_side * (35 + 70 * opening), length * 0.16 + abs(bend) / 180.0 * length * 0.3)
    poly = [root, wrist, tips[0]]
    for k in range(2):
        a, b = tips[k], tips[k + 1]
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        poly.append((mid[0] + (wrist[0] - mid[0]) * 0.28, mid[1] + (wrist[1] - mid[1]) * 0.28))
        poly.append(b)
    mid = ((tips[2][0] + tail[0]) / 2, (tips[2][1] + tail[1]) / 2)
    poly.append((mid[0] + (wrist[0] - mid[0]) * 0.2, mid[1] + (wrist[1] - mid[1]) * 0.2))
    poly.append(tail)
    d.polygon([(round(x), round(y)) for x, y in poly], fill=MEMBRANE)
    # Painel mais claro perto do braço (volume).
    inner = [root, wrist, _pt(wrist, base + fan_side * opening * FAN * 0.5, finger_len[0] * 0.6), tail]
    d.polygon([(round(x), round(y)) for x, y in inner], fill=MEMBRANE_LIGHT)
    lit = opening >= FOLDED_GLOW
    # Dedos: hastes grafite com linha vermelha de energia.
    for k in (2, 1):
        d.line([_r(wrist), _r(tips[k])], fill=SPAR, width=1)
        if lit:
            d.line([_r(_pt(wrist, base + fan_side * opening * FAN * k, 3)), _r(tips[k])], fill=RED, width=1)
    # Borda de ataque = a lâmina.
    d.line([_r(root), _r(wrist)], fill=SPAR, width=2)
    if lit:
        d.line([_r(wrist), _r(tips[0])], fill=RED_HOT, width=2)
        d.line([_r(_pt(wrist, base, 2)), _r(tips[0])], fill=RED_CORE, width=1)
    else:
        d.line([_r(wrist), _r(tips[0])], fill=RED, width=1)
    # Juntas: ombro e pulso.
    for p in (root, wrist):
        d.point(_r(p), fill=JOINT)
    return _outline(layer)


def draw_wing(root: tuple, w: dict, size: int = FRAME) -> Image.Image:
    """Desenha uma asa descrita por um dicionário da linha do tempo."""
    return wing(root, w['angle'], w['len'], w.get('open', 1.0), w.get('fan', -1),
                w.get('bend', 0.0), w.get('arm_len', -1.0), size)


def folded(sway: float = 0.0, far: bool = False) -> dict:
    """Asa dobrada nas costas; `sway` gira a asa inteira (balanço)."""
    w = dict(FOLDED)
    w['angle'] += sway
    if far:
        w['dx'], w['dy'] = FOLDED_FAR_SHIFT
    return w


def blend(a: dict, b: dict, t: float) -> dict:
    """Asa no meio do caminho entre `a` (t = 0) e `b` (t = 1): desdobrar e
    dobrar passam por aqui, então nada aparece nem some de repente."""
    out = dict(b if t >= 0.5 else a)
    b = dict(b)
    # Gira pelo caminho mais curto (ex.: de 68 para -150 passa por trás, 210).
    while b.get('angle', 0.0) - a.get('angle', 0.0) > 180.0:
        b['angle'] -= 360.0
    while b.get('angle', 0.0) - a.get('angle', 0.0) < -180.0:
        b['angle'] += 360.0
    for key, default in (('angle', 0.0), ('len', 0.0), ('open', 1.0), ('bend', 0.0), ('dx', 0), ('dy', 0)):
        va, vb = a.get(key, default), b.get(key, default)
        out[key] = va + (vb - va) * t
    arm_a = a.get('arm_len', a['len'] * ARM_PART)
    arm_b = b.get('arm_len', b['len'] * ARM_PART)
    out['arm_len'] = arm_a + (arm_b - arm_a) * t
    out.pop('trail', None)
    return out


def _r(p: tuple) -> tuple:
    return round(p[0]), round(p[1])


def trail(root: tuple, a0: float, a1: float, radius: float, width: float = 9.0, ground: int = FRAME) -> Image.Image:
    """Rastro do corte: faixa curva seguindo a ponta da asa de a0 até a1.
    Perto de a1 (a ponta agora) é quente e cheio; no começo vira vermelho
    escuro pontilhado (some sem transparência, como pixel art)."""
    layer = Image.new('RGBA', (FRAME, FRAME))
    px = layer.load()
    span = a1 - a0
    if abs(span) < 1.0:
        return layer
    for y in range(FRAME):
        for x in range(FRAME):
            dx, dy = x - root[0], y - root[1]
            dist = math.hypot(dx, dy)
            # Mais grosso perto da ponta atual, afina para trás.
            ang = math.degrees(math.atan2(dy, dx))
            t = None
            for wrap in (-360.0, 0.0, 360.0):
                tt = (ang + wrap - a0) / span
                if 0.0 <= tt <= 1.0:
                    t = tt
                    break
            if t is None:
                continue
            band = width * (0.35 + 0.65 * t)
            inside = radius - dist  # 0 = borda de fora
            if inside < 0 or inside > band:
                continue
            if y > ground:
                continue
            if t > 0.55:
                color = RED_CORE if inside < 1.6 else (RED_HOT if inside < band * 0.55 else RED)
            elif t > 0.25:
                color = RED_HOT if inside < 1.6 else RED
            else:
                if (x + y) % 2:
                    continue
                color = RED_DARK if inside > 1.5 else RED
            px[x, y] = color
    return layer


def _shift(p: tuple) -> tuple:
    return p[0] + BODY_X, p[1] + BODY_Y


def compose(spec: dict) -> Image.Image:
    """Um quadro: rastros e asa de trás, corpo, rastros e asa da frente."""
    frame = Image.new('RGBA', (FRAME, FRAME))
    pose = spec['body']
    root = _shift(ROOTS[pose])
    if pose in AIR_POSES:
        root = (root[0], ROOTS[pose][1] + spec.get('body_y', BODY_Y))
    body_y = BODY_Y if pose not in AIR_POSES else spec.get('body_y', BODY_Y)
    for layer_name in ('far', 'body', 'near'):
        if layer_name == 'body':
            frame.alpha_composite(_load_body(pose), (BODY_X, body_y))
            continue
        for w in spec.get(layer_name, []):
            r = (root[0] + w.get('dx', 0), root[1] + w.get('dy', 0))
            if 'trail' in w:
                a0, a1 = w['trail']
                floor = GROUND_Y if pose not in AIR_POSES else FRAME
                frame.alpha_composite(trail(r, a0, a1, w['len'] + 2, ground=floor))
            frame.alpha_composite(draw_wing(r, w))
    if pose in NECK_Y and spec.get('near'):
        head = _load_body(pose).crop((0, 0, BODY_W, NECK_Y[pose]))
        frame.alpha_composite(head, (BODY_X, body_y))
    if spec.get('mirror'):
        frame = frame.transpose(Image.FLIP_LEFT_RIGHT)
    return frame


# --- Linhas do tempo (cada item = 1 quadro a 30 FPS) -----------------------
# Ângulo: 0 = frente, 90 = baixo, -90 = cima, 180 = trás.
# `fan` -1: a membrana se abre "acima" da borda de ataque (golpe descendo);
# +1: abre "abaixo" (golpe subindo).
## As duas asas dobradas nas costas (atrás do corpo): o começo e o fim de
## todo golpe, iguais às animações de movimento.
def folded_pair() -> list:
    return [folded(far=True), folded()]


W1_RAISED = {'angle': -100, 'len': 32, 'open': 0.9, 'fan': -1}
W1_END = {'angle': 68, 'len': 30, 'open': 0.7, 'fan': -1}
W2_BACK = {'angle': 165, 'len': 30, 'open': 0.8, 'fan': 1}
W2_END = {'angle': -78, 'len': 32, 'open': 0.8, 'fan': 1}

TIMELINES = {
    # Asa da frente desdobra para o alto e desce cortando à frente; no fim
    # passa por trás e dobra de volta nas costas.
    'wing_1': [
        {'body': 'windup', 'far': folded_pair()},
        {'body': 'windup', 'far': [folded(far=True)], 'near': [blend(folded(), W1_RAISED, 0.5)]},
        {'body': 'windup', 'far': [folded(far=True)], 'near': [dict(W1_RAISED, trail=(-130, -100))]},
        {'body': 'lunge', 'far': [folded(far=True)], 'near': [{'angle': -35, 'len': 36, 'open': 1.0, 'fan': -1,
                                                              'trail': (-115, -35)}]},
        {'body': 'lunge', 'far': [folded(far=True)], 'near': [{'angle': 22, 'len': 36, 'open': 1.0, 'fan': -1,
                                                              'trail': (-70, 22)}]},
        {'body': 'lunge', 'far': [folded(far=True)], 'near': [{'angle': 55, 'len': 34, 'open': 0.9, 'fan': -1,
                                                              'trail': (0, 55)}]},
        {'body': 'lunge', 'far': [folded(far=True), blend(W1_END, folded(), 0.55)]},
        {'body': 'lunge', 'far': folded_pair()},
    ],
    # Asa de trás desdobra para trás, passa por baixo e sobe; no fim dobra.
    'wing_2': [
        {'body': 'lunge', 'far': folded_pair()},
        {'body': 'lunge', 'far': [W2_BACK, folded()]},
        {'body': 'rise', 'far': [{'angle': 55, 'len': 36, 'open': 1.0, 'fan': 1, 'trail': (150, 55)}, folded()]},
        {'body': 'rise', 'far': [{'angle': -5, 'len': 36, 'open': 1.0, 'fan': 1, 'trail': (90, -5)}, folded()]},
        {'body': 'rise', 'far': [{'angle': -55, 'len': 34, 'open': 0.9, 'fan': 1, 'trail': (30, -55)}, folded()]},
        {'body': 'rise', 'far': [blend(W2_END, folded(far=True), 0.5), folded()]},
        {'body': 'rise', 'far': folded_pair()},
    ],
    # Giro com as duas asas abertas e pose final de força.
    'wing_3': [
        {'body': 'rise', 'far': folded_pair()},
        {'body': 'windup', 'far': [blend(folded(far=True), {'angle': -160, 'len': 30, 'open': 0.8, 'fan': 1}, 0.6)],
         'near': [blend(folded(), {'angle': -170, 'len': 30, 'open': 0.8, 'fan': -1}, 0.6)]},
        {'body': 'spread', 'far': [{'angle': -172, 'len': 40, 'open': 1.0, 'fan': 1, 'dx': -3, 'trail': (-260, -172)},
                                   {'angle': -8, 'len': 40, 'open': 1.0, 'fan': -1, 'dx': 3, 'trail': (-100, -8)}]},
        {'body': 'windup', 'mirror': True,
         'far': [{'angle': 175, 'len': 38, 'open': 1.0, 'fan': -1, 'trail': (90, 175)}],
         'near': [{'angle': 5, 'len': 38, 'open': 1.0, 'fan': 1, 'trail': (-80, 5)}]},
        {'body': 'spread', 'mirror': True,
         'far': [{'angle': -172, 'len': 40, 'open': 1.0, 'fan': 1, 'dx': -3, 'trail': (-260, -172)},
                 {'angle': -8, 'len': 40, 'open': 1.0, 'fan': -1, 'dx': 3, 'trail': (-100, -8)}]},
        {'body': 'spread', 'far': [{'angle': -150, 'len': 42, 'open': 1.0, 'fan': 1, 'dx': -3, 'trail': (-240, -150)},
                                   {'angle': -30, 'len': 42, 'open': 1.0, 'fan': -1, 'dx': 3, 'trail': (-120, -30)}]},
        {'body': 'spread', 'far': [{'angle': -145, 'len': 42, 'open': 1.0, 'fan': 1, 'dx': -3},
                                   {'angle': -35, 'len': 42, 'open': 1.0, 'fan': -1, 'dx': 3}]},
        {'body': 'spread', 'far': [{'angle': -145, 'len': 42, 'open': 1.0, 'fan': 1, 'dx': -3},
                                   {'angle': -35, 'len': 42, 'open': 1.0, 'fan': -1, 'dx': 3}]},
        {'body': 'spread', 'far': [blend({'angle': -145, 'len': 42, 'open': 1.0, 'fan': 1, 'dx': -3}, folded(far=True), 0.5),
                                   blend({'angle': -35, 'len': 42, 'open': 1.0, 'fan': -1, 'dx': 3}, folded(), 0.5)]},
        {'body': 'spread', 'far': folded_pair()},
    ],
}

## Giro no ar: quadros (graus de giro do corpo encolhido, sentido horário).
AIR_STEPS = [0, 45, 90, 135, 180, 225, 270, 315]
## Abertura das asas em cada quadro do giro: começa e termina dobrada (0),
## desdobra no 2º quadro e dobra de novo no último.
AIR_OPENING = [0.0, 0.5, 1.0, 1.0, 1.0, 1.0, 1.0, 0.5]
## Asas da hélice no corpo encolhido (antes de girar).
AIR_WINGS = [{'angle': -30, 'len': 34, 'open': 0.9, 'fan': 1},
             {'angle': 150, 'len': 30, 'open': 0.9, 'fan': 1}]
## Comprimento (graus) do rastro do giro no ar.
AIR_TRAIL = 80.0
## O corpo encolhido entra no quadro com o centro do giro no meio (64, 64).
AIR_BODY_Y = 30


def scale2x(im: Image.Image) -> Image.Image:
    w, h = im.size
    src = im.load()
    out = Image.new('RGBA', (w * 2, h * 2))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            p = src[x, y]
            a = src[x, y - 1] if y > 0 else p
            b = src[x + 1, y] if x < w - 1 else p
            c = src[x - 1, y] if x > 0 else p
            d = src[x, y + 1] if y < h - 1 else p
            dst[2 * x, 2 * y] = a if (c == a and c != d and a != b) else p
            dst[2 * x + 1, 2 * y] = b if (a == b and a != c and b != d) else p
            dst[2 * x, 2 * y + 1] = c if (d == c and d != b and c != a) else p
            dst[2 * x + 1, 2 * y + 1] = d if (b == d and b != a and d != c) else p
    return out


def rotate_pixel_art(im: Image.Image, degrees: float) -> Image.Image:
    """RotSprite: amplia 8x com Scale2x, gira e reduz pelo centro de cada pixel."""
    if degrees % 90 == 0:
        return im.rotate(-degrees)
    big = scale2x(scale2x(scale2x(im))).rotate(-degrees, resample=Image.NEAREST)
    out = Image.new('RGBA', im.size)
    for y in range(im.height):
        for x in range(im.width):
            p = big.getpixel((x * 8 + 4, y * 8 + 4))
            out.putpixel((x, y), p if p[3] > 127 else (0, 0, 0, 0))
    return out


def build_air() -> list:
    center = (FRAME // 2, FRAME // 2)
    frames = []
    root = (ROOTS['tuck'][0] + BODY_X, ROOTS['tuck'][1] + AIR_BODY_Y)
    # Ângulo e distância da ponta de cada asa vistos do centro do giro.
    tips = []
    for w in AIR_WINGS:
        tip = _pt(root, w['angle'], w['len'])
        tips.append((math.degrees(math.atan2(tip[1] - center[1], tip[0] - center[0])),
                     math.hypot(tip[0] - center[0], tip[1] - center[1])))
    pair = folded_pair()
    for step, opening in zip(AIR_STEPS, AIR_OPENING):
        if opening <= 0.0:
            spec = {'body': 'tuck', 'body_y': AIR_BODY_Y, 'far': pair}
        else:
            spec = {'body': 'tuck', 'body_y': AIR_BODY_Y,
                    'near': [blend(f, w, opening) for f, w in zip(pair, AIR_WINGS)]}
        spun = rotate_pixel_art(compose(spec), step)
        frame = Image.new('RGBA', (FRAME, FRAME))
        # Rastro em anel atrás das duas pontas (só com as asas bem abertas).
        if opening >= 1.0:
            for angle, dist in tips:
                frame.alpha_composite(trail(center, angle + step - AIR_TRAIL, angle + step, dist + 2, 7.0))
        frame.alpha_composite(spun)
        frames.append(frame)
    return frames


## Rasante (estado Swoop): o corpo de planador (pose `glide` da PixelLab)
## com as duas asas abertas para cima e para trás, inclinado seguindo o "V":
## nariz para baixo descendo, para cima subindo. Abre no 1º quadro e dobra
## de volta no último (depois vem a queda, com as asas dobradas).
GLIDE_WINGS = [{'angle': -128, 'len': 38, 'open': 1.0, 'fan': -1, 'dx': -2, 'dy': -1},
               {'angle': -152, 'len': 40, 'open': 1.0, 'fan': -1}]
## Inclinação (graus, + = nariz para baixo) e abertura das asas em cada
## quadro; a animação toca em `swoop_duration` (8 quadros a 16 FPS = 0,5 s).
SWOOP_TILT = [24, 30, 24, 12, 0, -12, -22, -26]
SWOOP_OPENING = [0.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.5]
## Batida leve das asas no planeio (graus somados em cada quadro).
SWOOP_FLAP = [0, 0, 4, 8, 4, 0, -4, 0]
## Centro do corpo no quadro de 128x128 (24 px acima dos pés, como a colisão).
SWOOP_CENTER = (64, 72)


def build_swoop() -> list:
    body = _load_body('glide')
    box = body.getbbox()
    body_x = SWOOP_CENTER[0] - (box[0] + box[2]) // 2
    body_y = SWOOP_CENTER[1] - (box[1] + box[3]) // 2
    pair = folded_pair()
    frames = []
    for tilt, opening, flap in zip(SWOOP_TILT, SWOOP_OPENING, SWOOP_FLAP):
        wings = [blend(f, dict(w, angle=w['angle'] + flap), opening) for f, w in zip(pair, GLIDE_WINGS)]
        frame = Image.new('RGBA', (FRAME, FRAME))
        root = (ROOTS['glide'][0] + body_x, ROOTS['glide'][1] + body_y)
        for w in wings:
            frame.alpha_composite(draw_wing((root[0] + w.get('dx', 0), root[1] + w.get('dy', 0)), w))
        frame.alpha_composite(body, (body_x, body_y))
        frames.append(_rotate_about(frame, tilt, SWOOP_CENTER))
    return frames


def _rotate_about(im: Image.Image, degrees: float, center: tuple) -> Image.Image:
    """RotSprite em volta de `center` (o quadro é deslocado para o meio)."""
    dx, dy = FRAME // 2 - center[0], FRAME // 2 - center[1]
    moved = Image.new('RGBA', (FRAME, FRAME))
    moved.alpha_composite(im, (max(dx, 0), max(dy, 0)), (max(-dx, 0), max(-dy, 0)))
    spun = rotate_pixel_art(moved, degrees)
    out = Image.new('RGBA', (FRAME, FRAME))
    out.alpha_composite(spun, (max(-dx, 0), max(-dy, 0)), (max(dx, 0), max(dy, 0)))
    return out


def save_strip(frames: list, name: str) -> None:
    strip = Image.new('RGBA', (FRAME * len(frames), FRAME))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * FRAME, 0))
    path = os.path.join(OUT, f'hero_bat_{name}.png')
    strip.save(path)
    print(f'{name}: {len(frames)} quadros em {os.path.normpath(path)}')


def main() -> None:
    built = {}
    for name, timeline in TIMELINES.items():
        built[name] = [compose(spec) for spec in timeline]
    built['wing_air'] = build_air()
    built['swoop'] = build_swoop()
    for name, frames in built.items():
        save_strip(frames, name)
    if '--sheet' in sys.argv:
        path = sys.argv[sys.argv.index('--sheet') + 1]
        cols = max(len(f) for f in built.values())
        sheet = Image.new('RGBA', (cols * FRAME, len(built) * FRAME), (52, 58, 84, 255))
        d = ImageDraw.Draw(sheet)
        for row, frames in enumerate(built.values()):
            for col, f in enumerate(frames):
                sheet.alpha_composite(f, (col * FRAME, row * FRAME))
                d.line([(col * FRAME, row * FRAME + 96), (col * FRAME + FRAME - 1, row * FRAME + 96)],
                       fill=(90, 100, 130, 255))
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(path)


if __name__ == '__main__':
    main()
