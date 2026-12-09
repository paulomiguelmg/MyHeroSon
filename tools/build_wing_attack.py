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

Regras: o arco sai das costas (raiz da asa no ombro), nunca da mão; pés na
mesma linha (linha 96 do quadro de 128x128, como os outros golpes).

Uso: python tools/build_wing_attack.py [--sheet previa.png]
Saída: my-hero-son/assets/sprites/hero_bat/hero_bat_wing_1..3.png e
hero_bat_wing_air.png (faixas de quadros 128x128).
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
}

## Última linha da cabeça (queixo) nas poses de lado: a asa sai das costas,
## então a cabeça fica sempre na frente dela (o rosto não some no corte).
NECK_Y = {
    'windup': 28,
    'lunge': 28,
    'rise': 28,
}

## Abertura máxima do leque de dedos da asa (graus entre dedos).
FAN = 33.0
## Parte do comprimento que é o "braço" da asa (até o pulso).
ARM_PART = 0.42


def _load_body(name: str) -> Image.Image:
    """Pose da PixelLab com os pés na última linha (64)."""
    raw = Image.open(os.path.join(BODIES, f'{name}_raw.png')).convert('RGBA')
    if name == 'tuck':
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


def wing(root: tuple, angle: float, length: float, opening: float, fan_side: int) -> Image.Image:
    """Asa mecânica de morcego: braço até o pulso, 3 dedos em leque e a
    membrana grafite entre eles. A borda de ataque (braço + 1º dedo) é a
    lâmina: linha vermelha com miolo quente. `fan_side` (+1/-1) diz para que
    lado a membrana se abre (fica atrás do movimento, como um rastro)."""
    layer = Image.new('RGBA', (FRAME, FRAME))
    if length < 2.0:
        return layer
    d = ImageDraw.Draw(layer)
    wrist = _pt(root, angle, length * ARM_PART)
    finger_len = [length * (1 - ARM_PART), length * 0.56, length * 0.44]
    tips = [_pt(wrist, angle + fan_side * opening * FAN * k, finger_len[k]) for k in range(3)]
    tail = _pt(root, angle + fan_side * (35 + 70 * opening), length * 0.16)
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
    inner = [root, wrist, _pt(wrist, angle + fan_side * opening * FAN * 0.5, finger_len[0] * 0.6), tail]
    d.polygon([(round(x), round(y)) for x, y in inner], fill=MEMBRANE_LIGHT)
    # Dedos: hastes grafite com linha vermelha de energia.
    for k in (2, 1):
        d.line([_r(wrist), _r(tips[k])], fill=SPAR, width=1)
        d.line([_r(_pt(wrist, angle + fan_side * opening * FAN * k, 3)), _r(tips[k])], fill=RED, width=1)
    # Borda de ataque = a lâmina.
    d.line([_r(root), _r(wrist)], fill=SPAR, width=2)
    d.line([_r(wrist), _r(tips[0])], fill=RED_HOT, width=2)
    d.line([_r(_pt(wrist, angle, 2)), _r(tips[0])], fill=RED_CORE, width=1)
    # Juntas: ombro e pulso.
    for p in (root, wrist):
        d.point(_r(p), fill=JOINT)
    return _outline(layer)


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
    body_y = BODY_Y if pose != 'tuck' else spec.get('body_y', BODY_Y)
    for layer_name in ('far', 'body', 'near'):
        if layer_name == 'body':
            frame.alpha_composite(_load_body(pose), (BODY_X, body_y))
            continue
        for w in spec.get(layer_name, []):
            r = (root[0] + w.get('dx', 0), root[1] + w.get('dy', 0))
            if 'trail' in w:
                a0, a1 = w['trail']
                floor = GROUND_Y if pose != 'tuck' else FRAME
                frame.alpha_composite(trail(r, a0, a1, w['len'] + 2, ground=floor))
            frame.alpha_composite(wing(r, w['angle'], w['len'], w.get('open', 1.0), w.get('fan', -1)))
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
FAR_FOLDED = {'angle': -112, 'len': 12, 'open': 0.15, 'fan': -1}

TIMELINES = {
    # Asa da frente desce cortando à frente.
    'wing_1': [
        {'body': 'windup', 'far': [FAR_FOLDED], 'near': [{'angle': -105, 'len': 12, 'open': 0.1, 'fan': -1}]},
        {'body': 'windup', 'far': [FAR_FOLDED], 'near': [{'angle': -125, 'len': 24, 'open': 0.5, 'fan': -1}]},
        {'body': 'windup', 'far': [FAR_FOLDED], 'near': [{'angle': -100, 'len': 32, 'open': 0.9, 'fan': -1,
                                                          'trail': (-130, -100)}]},
        {'body': 'lunge', 'far': [FAR_FOLDED], 'near': [{'angle': -35, 'len': 36, 'open': 1.0, 'fan': -1,
                                                         'trail': (-115, -35)}]},
        {'body': 'lunge', 'far': [FAR_FOLDED], 'near': [{'angle': 22, 'len': 36, 'open': 1.0, 'fan': -1,
                                                         'trail': (-70, 22)}]},
        {'body': 'lunge', 'far': [FAR_FOLDED], 'near': [{'angle': 55, 'len': 34, 'open': 0.9, 'fan': -1,
                                                         'trail': (0, 55)}]},
        {'body': 'lunge', 'far': [FAR_FOLDED], 'near': [{'angle': 64, 'len': 32, 'open': 0.8, 'fan': -1}]},
        {'body': 'lunge', 'far': [FAR_FOLDED], 'near': [{'angle': 68, 'len': 30, 'open': 0.7, 'fan': -1}]},
    ],
    # Asa de trás passa por baixo e sobe (a da frente se recolhe).
    'wing_2': [
        {'body': 'lunge', 'far': [{'angle': 165, 'len': 26, 'open': 0.6, 'fan': 1}],
         'near': [{'angle': 80, 'len': 24, 'open': 0.5, 'fan': -1}]},
        {'body': 'lunge', 'far': [{'angle': 130, 'len': 34, 'open': 0.9, 'fan': 1, 'trail': (165, 130)}],
         'near': [{'angle': 110, 'len': 16, 'open': 0.3, 'fan': -1}]},
        {'body': 'rise', 'far': [{'angle': 55, 'len': 36, 'open': 1.0, 'fan': 1, 'trail': (140, 55)}],
         'near': [{'angle': -110, 'len': 12, 'open': 0.15, 'fan': -1}]},
        {'body': 'rise', 'far': [{'angle': -5, 'len': 36, 'open': 1.0, 'fan': 1, 'trail': (90, -5)}],
         'near': [{'angle': -110, 'len': 12, 'open': 0.15, 'fan': -1}]},
        {'body': 'rise', 'far': [{'angle': -55, 'len': 34, 'open': 0.9, 'fan': 1, 'trail': (30, -55)}],
         'near': [{'angle': -110, 'len': 12, 'open': 0.15, 'fan': -1}]},
        {'body': 'rise', 'far': [{'angle': -75, 'len': 32, 'open': 0.8, 'fan': 1}],
         'near': [{'angle': -110, 'len': 12, 'open': 0.15, 'fan': -1}]},
        {'body': 'rise', 'far': [{'angle': -82, 'len': 30, 'open': 0.7, 'fan': 1}],
         'near': [{'angle': -110, 'len': 12, 'open': 0.15, 'fan': -1}]},
    ],
    # Giro com as duas asas abertas e pose final de força.
    'wing_3': [
        {'body': 'rise', 'far': [{'angle': -95, 'len': 28, 'open': 0.6, 'fan': 1}],
         'near': [{'angle': -120, 'len': 18, 'open': 0.4, 'fan': -1}]},
        {'body': 'windup', 'far': [{'angle': -160, 'len': 30, 'open': 0.8, 'fan': 1}],
         'near': [{'angle': -170, 'len': 30, 'open': 0.8, 'fan': -1}]},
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
        {'body': 'spread', 'far': [{'angle': -130, 'len': 30, 'open': 0.6, 'fan': 1, 'dx': -3},
                                   {'angle': -50, 'len': 30, 'open': 0.6, 'fan': -1, 'dx': 3}]},
        {'body': 'spread', 'far': [{'angle': -115, 'len': 16, 'open': 0.2, 'fan': 1, 'dx': -3},
                                   {'angle': -65, 'len': 16, 'open': 0.2, 'fan': -1, 'dx': 3}]},
    ],
}

## Giro no ar: quadros (graus de giro do corpo encolhido, sentido horário).
AIR_STEPS = [0, 45, 90, 135, 180, 225, 270, 315]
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
    base = compose({'body': 'tuck', 'body_y': AIR_BODY_Y, 'near': AIR_WINGS})
    frames = []
    root = (ROOTS['tuck'][0] + BODY_X, ROOTS['tuck'][1] + AIR_BODY_Y)
    # Ângulo e distância da ponta de cada asa vistos do centro do giro.
    tips = []
    for w in AIR_WINGS:
        tip = _pt(root, w['angle'], w['len'])
        tips.append((math.degrees(math.atan2(tip[1] - center[1], tip[0] - center[0])),
                     math.hypot(tip[0] - center[0], tip[1] - center[1])))
    for step in AIR_STEPS:
        spun = rotate_pixel_art(base, step)
        frame = Image.new('RGBA', (FRAME, FRAME))
        # Rastro em anel atrás das duas pontas.
        for angle, dist in tips:
            frame.alpha_composite(trail(center, angle + step - AIR_TRAIL, angle + step, dist + 2, 7.0))
        frame.alpha_composite(spun)
        frames.append(frame)
    return frames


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
