"""Gera os sprites de efeito do Max em pixel art (sem PixelLab).

Uso: python tools/gen_effect_sprites.py
Saída: my-hero-son/assets/sprites/effects/*.png (faixas horizontais).

Tudo é desenhado pixel a pixel, sem anti-aliasing, com a paleta de
energia vermelha do Max (vermelho -> laranja -> branco na carga máxima).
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


def slash_arc() -> None:
    """Arco grande do corte (olhando para a direita), 128x128.

    O centro do quadro fica no ombro do herói. O arco começa no alto, atrás
    da cabeça, passa por cima e termina reto à frente, onde a lâmina para
    na estocada.
    """
    size = 128
    c = (63.5, 63.5)
    radius = 56.0

    def arc(a0: float, a1: float, thick: float, layers: list) -> Image.Image:
        im = Image.new('RGBA', (size, size))
        for y in range(size):
            for x in range(size):
                dx, dy = x - c[0], y - c[1]
                r = math.hypot(dx, dy)
                a = math.degrees(math.atan2(dy, dx))
                if not (a0 <= a <= a1):
                    continue
                # a ponta da frente (fim do arco) é a mais grossa: é onde a lâmina está
                k = (a - a0) / (a1 - a0)
                t = thick * (0.2 + 0.8 * math.sin(math.pi * 0.5 * k) ** 2)
                inner = radius - t
                if inner <= r <= radius:
                    u = (radius - r) / max(t, 0.01)  # 0 = borda de fora
                    for limit, color in layers:
                        if u <= limit:
                            im.putpixel((x, y), color)
                            break
        return im

    hot = [(0.25, WHITE), (0.55, PINK), (0.85, RED), (1.0, DARK_RED)]
    frames = [
        arc(-125, -80, 8.0, hot),
        arc(-125, -35, 12.0, hot),
        arc(-120, 4, 14.0, hot),
        arc(-90, 6, 12.0, [(0.2, PINK), (0.6, RED), (1.0, DARK_RED)]),
        arc(-40, 6, 8.0, [(0.5, RED), (1.0, DARK_RED)]),
        arc(-12, 6, 4.0, [(1.0, DARK_RED)]),
    ]
    strip(frames).save(os.path.join(OUT, 'slash_arc.png'))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    shots()
    muzzle_flash()
    hit_spark()
    slash_arc()
    print('efeitos gerados em', os.path.normpath(OUT))
