"""Gera os sprites de efeito do Miguel em pixel art (sem PixelLab).

Uso: python tools/gen_effect_sprites.py
Saída: my-hero-son/assets/sprites/effects/*.png (faixas horizontais).

Tudo é desenhado pixel a pixel, sem anti-aliasing, com a paleta de
energia vermelha do Miguel (vermelho -> laranja -> branco na carga máxima).
"""
import math
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son', 'assets', 'sprites', 'effects')

WHITE = (255, 255, 255, 255)
PINK = (255, 196, 186, 255)
YELLOW = (255, 236, 150, 255)
ORANGE = (255, 140, 40, 255)
RED = (240, 36, 44, 255)
DARK_RED = (150, 12, 36, 255)
## Energia âmbar das garras da Forma Tigre.
AMBER_CORE = (255, 244, 200, 255)
AMBER = (255, 176, 48, 255)
AMBER_DARK = (226, 104, 24, 255)
AMBER_DEEP = (150, 60, 20, 255)


def strip(frames: list) -> Image.Image:
    w, h = frames[0].size
    out = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames):
        out.paste(f, (i * w, 0))
    return out


def blob(w: int, h: int, rx: float, ry: float, layers: list, tail: float = 0.0, cx: float = None) -> Image.Image:
    """Elipse em camadas (núcleo claro, borda escura). `tail` estica para trás (esquerda)."""
    im = Image.new('RGBA', (w, h))
    cx = w / 2 - 0.5 if cx is None else cx
    cy = h / 2 - 0.5
    for y in range(h):
        for x in range(w):
            dx = (x - cx)
            # atrás do centro, a elipse é mais comprida (rastro)
            sx = rx + tail if dx < 0 else rx
            d = math.sqrt((dx / sx) ** 2 + ((y - cy) / ry) ** 2)
            for limit, color in layers:
                if d <= limit:
                    im.putpixel((x, y), color)
                    break
    return im


def shots() -> None:
    # Tiro normal: 16x16, bolinha vermelha com núcleo claro (2 quadros de brilho).
    small = [
        blob(16, 16, 3.6, 2.6, [(0.45, WHITE), (0.75, PINK), (1.0, RED)], tail=2.0),
        blob(16, 16, 3.6, 2.6, [(0.45, PINK), (0.75, RED), (1.0, DARK_RED)], tail=3.0),
    ]
    strip(small).save(os.path.join(OUT, 'shot_small.png'))
    # Carga 1: 24x16, laranja.
    medium = [
        blob(24, 16, 5.6, 4.0, [(0.4, WHITE), (0.65, YELLOW), (0.85, ORANGE), (1.0, RED)], tail=4.0),
        blob(24, 16, 5.6, 4.0, [(0.4, YELLOW), (0.65, ORANGE), (0.85, RED), (1.0, DARK_RED)], tail=5.0),
    ]
    strip(medium).save(os.path.join(OUT, 'shot_medium.png'))
    # Carga 2: 40x24, branco no centro com borda vermelha e rastro longo.
    large = [
        blob(40, 24, 8.6, 7.0, [(0.45, WHITE), (0.65, PINK), (0.82, ORANGE), (1.0, RED)], tail=9.0, cx=24),
        blob(40, 24, 8.6, 7.0, [(0.45, WHITE), (0.6, YELLOW), (0.8, RED), (1.0, DARK_RED)], tail=11.0, cx=24),
    ]
    strip(large).save(os.path.join(OUT, 'shot_large.png'))


def star(size: int, radius: float, arms: int, layers: list, rot: float = 0.0) -> Image.Image:
    """Estrela/clarão: raio maior nos braços."""
    im = Image.new('RGBA', (size, size))
    c = size / 2 - 0.5
    for y in range(size):
        for x in range(size):
            dx, dy = x - c, y - c
            r = math.hypot(dx, dy)
            a = math.atan2(dy, dx) + rot
            reach = radius * (0.45 + 0.55 * abs(math.cos(a * arms / 2)) ** 6)
            if r <= reach:
                t = r / max(reach, 0.01)
                for limit, color in layers:
                    if t <= limit:
                        im.putpixel((x, y), color)
                        break
    return im


def muzzle_flash() -> None:
    frames = [
        star(16, 7.0, 4, [(0.4, WHITE), (0.7, PINK), (1.0, RED)]),
        star(16, 6.0, 4, [(0.3, WHITE), (0.6, ORANGE), (1.0, RED)], rot=math.pi / 4),
        star(16, 3.5, 4, [(0.5, PINK), (1.0, DARK_RED)]),
    ]
    strip(frames).save(os.path.join(OUT, 'muzzle_flash.png'))


def hit_spark() -> None:
    frames = []
    for i, (r, layers) in enumerate([
        (4.0, [(0.6, WHITE), (1.0, PINK)]),
        (7.5, [(0.3, WHITE), (0.6, ORANGE), (1.0, RED)]),
        (7.0, [(0.5, RED), (1.0, DARK_RED)]),
        (4.0, [(1.0, DARK_RED)]),
    ]):
        f = star(16, r, 8, layers, rot=0.4 * i)
        if i >= 2:  # some por dentro (anel)
            c = 7.5
            for y in range(16):
                for x in range(16):
                    if math.hypot(x - c, y - c) < r * (0.35 + 0.15 * i):
                        f.putpixel((x, y), (0, 0, 0, 0))
        frames.append(f)
    strip(frames).save(os.path.join(OUT, 'hit_spark.png'))


def sweep_frames(size: int, radius: float, start: float, end: float, thick: float, palette: tuple = None) -> list:
    """Quadros de um arco de lâmina varrendo de `start` até `end` (graus).

    0° = à frente (direita), 90° = para baixo, -90° = para cima. O centro do
    quadro fica no ombro do herói. A ponta que avança (onde está a lâmina) é
    a mais grossa e clara; o rastro afina e esfria.
    """
    c = (size / 2 - 0.5, size / 2 - 0.5)
    span = end - start
    sign = 1.0 if span >= 0 else -1.0
    total = abs(span)
    white, pink, red, dark_red = palette or (WHITE, PINK, RED, DARK_RED)
    hot = [(0.25, white), (0.55, pink), (0.85, red), (1.0, dark_red)]
    warm = [(0.2, pink), (0.6, red), (1.0, dark_red)]
    cool = [(0.5, red), (1.0, dark_red)]
    dark = [(1.0, dark_red)]
    # (posição da ponta, posição do fim do rastro, cores, grossura) em fração da varredura
    steps = [
        (0.3, 0.0, hot, 1.0),
        (0.65, 0.0, hot, 1.0),
        (1.0, 0.05, hot, 1.0),
        (1.0, 0.4, warm, 0.85),
        (1.0, 0.7, cool, 0.6),
        (1.0, 0.88, dark, 0.35),
    ]
    frames = []
    for head, tail, layers, k_thick in steps:
        im = Image.new('RGBA', (size, size))
        for y in range(size):
            for x in range(size):
                dx, dy = x - c[0], y - c[1]
                r = math.hypot(dx, dy)
                if r > radius or r < radius - thick - 1:
                    continue
                a = math.degrees(math.atan2(dy, dx))
                rel = ((a - start) * sign) % 360.0  # quanto já varreu até este ângulo
                if total >= 360.0 and rel == 0.0:
                    rel = 360.0
                f = rel / total
                if not (tail <= f <= head):
                    continue
                k = (f - tail) / max(head - tail, 0.001)  # 0 = rastro, 1 = ponta
                t = thick * k_thick * (0.2 + 0.8 * math.sin(math.pi * 0.5 * k) ** 2)
                if r < radius - t:
                    continue
                u = (radius - r) / max(t, 0.01)  # 0 = borda de fora
                for limit, color in layers:
                    if u <= limit:
                        im.putpixel((x, y), color)
                        break
        frames.append(im)
    return frames


def slash_arcs() -> None:
    """Arcos dos golpes do Miguel (128x128, olhando para a direita)."""
    arcs = {
        # golpe 1: corte descendo, do alto-frente até baixo-frente
        'slash_arc_down.png': (50.0, -75.0, 70.0, 12.0),
        # golpe 2: corte subindo, de baixo-frente até o alto
        'slash_arc_up.png': (50.0, 70.0, -85.0, 12.0),
        # golpe 3 (final): do alto, por cima, até reto à frente (estocada)
        'slash_arc.png': (56.0, -120.0, 4.0, 14.0),
        # giro no ar: volta inteira em volta do herói
        'slash_arc_spin.png': (44.0, -90.0, 270.0, 10.0),
    }
    for name, (radius, start, end, thick) in arcs.items():
        strip(sweep_frames(128, radius, start, end, thick)).save(os.path.join(OUT, name))


def claw_arcs() -> None:
    """Arranhões das garras laser (Forma Tigre): 3 riscos paralelos em âmbar,
    96x96, centro no ombro. Cada risco é um arco fino; os 3 andam juntos."""
    palette = (AMBER_CORE, AMBER, AMBER_DARK, AMBER_DEEP)
    arcs = {
        # golpe 1: do alto-frente até baixo-frente
        'claw_swipe_down.png': (-70.0, 50.0),
        # golpe 2: de baixo-frente até o alto
        'claw_swipe_up.png': (50.0, -70.0),
        # giro no ar: volta inteira
        'claw_swipe_spin.png': (-90.0, 270.0),
    }
    for name, (start, end) in arcs.items():
        layers = [sweep_frames(96, r, start, end, 2.5, palette) for r in (38.0, 32.0, 26.0)]
        frames = []
        for parts in zip(*layers):
            f = Image.new('RGBA', (96, 96))
            for part in parts:
                f.alpha_composite(part)
            frames.append(f)
        strip(frames).save(os.path.join(OUT, name))
    strip(claw_x_frames()).save(os.path.join(OUT, 'claw_swipe_x.png'))


def claw_x_frames() -> list:
    """Corte em X das duas garras: dois feixes de 3 riscos retos que se cruzam
    na frente do herói (96x96, centro no ombro). Os riscos crescem do alto
    para baixo e depois esfriam."""
    c = 47.5
    # (início, fim) de cada risco central; os outros 2 ficam paralelos
    cuts = [((c + 6, c - 30), (c + 40, c + 22)), ((c + 40, c - 30), (c + 6, c + 22))]
    # (quanto do risco já apareceu, de onde ele começa a sumir, cores)
    steps = [(0.45, 0.0, (AMBER_CORE, AMBER)), (0.85, 0.0, (AMBER_CORE, AMBER)),
             (1.0, 0.0, (AMBER_CORE, AMBER)), (1.0, 0.3, (AMBER, AMBER_DARK)),
             (1.0, 0.6, (AMBER_DARK, AMBER_DEEP)), (1.0, 0.85, (AMBER_DEEP, AMBER_DEEP))]
    frames = []
    for head, tail, (core, edge) in steps:
        im = Image.new('RGBA', (96, 96))
        for (x0, y0), (x1, y1) in cuts:
            dx, dy = x1 - x0, y1 - y0
            length = math.hypot(dx, dy)
            px, py = -dy / length, dx / length
            for k in (-1, 0, 1):
                n = int(length * 2)
                for s in range(n + 1):
                    t = s / n
                    if not (tail <= t <= head):
                        continue
                    x = x0 + dx * t + px * 5 * k
                    y = y0 + dy * t + py * 5 * k
                    for w in (0, 1):
                        xx, yy = round(x + px * w), round(y + py * w)
                        if 0 <= xx < 96 and 0 <= yy < 96:
                            im.putpixel((xx, yy), core if w == 0 else edge)
        frames.append(im)
    return frames


## Energia sônica da Forma Morcego (vermelha, como a armadura dela).
SONIC_CORE = (255, 232, 226, 255)
SONIC = (255, 96, 90, 255)
SONIC_DARK = (214, 30, 44, 255)
SONIC_DEEP = (120, 14, 34, 255)


def scream_frames(size: int, arcs: int, spread: float, phase_count: int = 3) -> list:
    """Grito sônico: arcos ")))" separados, abrindo para a direita e andando para fora."""
    frames = []
    c = size / 2 - 0.5
    gap = (size / 2 - 2) / arcs
    for f in range(phase_count):
        im = Image.new('RGBA', (size, size))
        for a in range(arcs):
            r = gap * (a + 1) + gap * f / phase_count - gap * 0.3
            outer = a == arcs - 1
            color = SONIC_CORE if outer else (SONIC if a == arcs - 2 else SONIC_DARK)
            for y in range(size):
                for x in range(size):
                    dx, dy = x - c, y - c
                    if dx < 0 or abs(math.degrees(math.atan2(dy, dx))) > spread:
                        continue
                    d = math.hypot(dx, dy)
                    if abs(d - r) < 0.7:
                        im.putpixel((x, y), color)
                    elif outer and abs(d - (r - 1.2)) < 0.5:
                        im.putpixel((x, y), SONIC)
        frames.append(im)
    return frames


def sonic() -> None:
    strip(scream_frames(24, 3, 55)).save(os.path.join(OUT, 'scream_small.png'))
    strip(scream_frames(32, 4, 60)).save(os.path.join(OUT, 'scream_medium.png'))
    strip(scream_frames(40, 5, 65)).save(os.path.join(OUT, 'scream_large.png'))
    # Clarão do grito na boca: anel que abre.
    flash = []
    for r in (3.0, 5.5, 7.5):
        im = Image.new('RGBA', (16, 16))
        for y in range(16):
            for x in range(16):
                d = math.hypot(x - 7.5, y - 7.5)
                if abs(d - r) < 0.8:
                    im.putpixel((x, y), SONIC_CORE if r < 5 else SONIC)
                elif abs(d - r + 1.3) < 0.5:
                    im.putpixel((x, y), SONIC_DARK)
        flash.append(im)
    strip(flash).save(os.path.join(OUT, 'scream_flash.png'))


GRAPHITE = (70, 72, 88, 255)
GRAPHITE_LIGHT = (112, 116, 138, 255)
OUTLINE = (24, 20, 34, 255)


def hero_bat() -> None:
    """Morceguinho do enxame do Miguel (16x16, 4 quadros de asa, olhando p/ direita)."""
    wing_tips = [-5, -2, 2, -1]  # altura da ponta da asa em cada quadro
    frames = []
    for tip in wing_tips:
        im = Image.new('RGBA', (16, 16))
        px = im.putpixel
        # asas (membrana violeta com borda escura), simétricas em volta do corpo
        for side in (-1, 1):
            for i in range(1, 7):
                x = 8 + side * (i + 1)
                y_top = 8 + round(tip * i / 6)
                y_bot = 8 + (1 if i < 5 else 0) + round(tip * i / 6 * 0.4)
                for y in range(min(y_top, y_bot), max(y_top, y_bot) + 1):
                    if 0 <= x < 16 and 0 <= y < 16:
                        px((x, y), SONIC_DARK if y > y_top else SONIC_DEEP)
                if 0 <= x < 16 and 0 <= y_top - 1 < 16:
                    px((x, y_top - 1), OUTLINE)
        # corpo grafite e orelhas
        for y in range(6, 12):
            for x in range(6, 11):
                if (x, y) in ((6, 6), (10, 6), (6, 11), (10, 11)):
                    continue
                px((x, y), GRAPHITE_LIGHT if y < 8 else GRAPHITE)
        px((7, 5), GRAPHITE)
        px((9, 5), GRAPHITE)
        # olho rosa (olhando para a direita)
        px((9, 7), SONIC_CORE)
        px((10, 7), SONIC)
        frames.append(im)
    strip(frames).save(os.path.join(OUT, 'hero_bat.png'))


## Poeira (paleta noturna azul-arroxeada do cenário, para não brigar com o Miguel).
DUST_LIGHT = (206, 210, 232, 255)
DUST = (150, 154, 190, 255)
DUST_DARK = (96, 98, 138, 255)


def puff(im: Image.Image, cx: float, cy: float, r: float, fading: bool = False) -> None:
    """Bolinha de poeira: miolo claro puxado para cima, borda de baixo escura.
    `fading`: sem o miolo claro (a poeira já está sumindo)."""
    if r <= 0.4:
        return
    w, h = im.size
    for y in range(h):
        for x in range(w):
            d = math.hypot(x - cx, y - cy)
            if d > r:
                continue
            core = math.hypot(x - (cx - r * 0.25), y - (cy - r * 0.35))
            if not fading and core < r * 0.55:
                color = DUST_LIGHT
            elif y > cy + r * 0.35 or (fading and d > r - 1.0):
                color = DUST_DARK
            else:
                color = DUST
            im.putpixel((x, y), color)


def dust() -> None:
    # Pouso: 48x16, duas nuvenzinhas que se abrem para os lados a partir dos pés
    # (pés no meio da última linha).
    land = []
    radii = [3.0, 4.0, 4.5, 4.0, 3.0, 2.0]
    for t, r in enumerate(radii):
        im = Image.new('RGBA', (48, 16))
        fading = t >= 3
        for side in (-1, 1):
            cx = 23.5 + side * (7 + 3.2 * t)
            puff(im, cx, 12.5 - 0.5 * t, r, fading)
            puff(im, 23.5 + side * (2 + 2.0 * t), 13.5 - 0.3 * t, r * 0.6, fading)
        land.append(im)
    strip(land).save(os.path.join(OUT, 'dust_land.png'))
    # Arrancada, virada e dash: 16x16, nuvem que fica para trás (a arte olha para
    # a direita, então a poeira vai para a esquerda e sobe).
    puffs = []
    for t, r in enumerate([2.0, 3.0, 3.4, 2.8, 1.8]):
        im = Image.new('RGBA', (16, 16))
        fading = t >= 3
        puff(im, 10.5 - 1.6 * t, 12.5 - 1.0 * t, r, fading)
        puff(im, 13.0 - 1.0 * t, 13.5 - 0.5 * t, r * 0.55, fading)
        puffs.append(im)
    strip(puffs).save(os.path.join(OUT, 'dust_puff.png'))


def wall_sparks() -> None:
    """Faíscas do wall-slide: 12x12, a parede fica à esquerda (x = 0) e as
    faíscas saltam para a direita e caem. 4 quadros."""
    frames = []
    # (x, y, cor) de cada faísca em cada quadro.
    paths = [
        [(1, 5, WHITE), (2, 5, YELLOW), (1, 6, YELLOW)],
        [(3, 4, WHITE), (4, 5, YELLOW), (2, 7, ORANGE), (5, 3, YELLOW)],
        [(5, 5, YELLOW), (7, 6, ORANGE), (3, 9, ORANGE), (8, 4, ORANGE)],
        [(7, 8, ORANGE), (9, 9, RED), (4, 11, DARK_RED), (10, 7, RED)],
    ]
    for dots in paths:
        im = Image.new('RGBA', (12, 12))
        for x, y, color in dots:
            im.putpixel((x, y), color)
        frames.append(im)
    strip(frames).save(os.path.join(OUT, 'wall_spark.png'))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    shots()
    muzzle_flash()
    hit_spark()
    slash_arcs()
    claw_arcs()
    sonic()
    hero_bat()
    dust()
    wall_sparks()
    print('efeitos gerados em', os.path.normpath(OUT))
