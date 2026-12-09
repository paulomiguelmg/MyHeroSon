"""Desenha por código o tiro da Forma Tigre ("garra arremessada").

  - claw_shot_small: risco de 3 garras curvas paralelas voando para a frente
    (3 quadros 32x24, tremulando);
  - claw_shot_medium: X de garras (3 quadros 32x32), carga média;
  - claw_shot_large: X grande de garras, 3 riscos por feixe (3 quadros 48x48),
    carga máxima;
  - claw_spark: faísca âmbar de impacto (4 quadros 24x24);
  - claw_flash: brilho na mão a cada arremesso (3 quadros 16x16).
Tudo olhando para a direita (o jogo espelha). Cores = energia âmbar das
garras (as mesmas de build_claw_attack.py): núcleo claro, borda âmbar.

Uso: python tools/gen_claw_shot_sprites.py
"""
import math
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / 'my-hero-son' / 'assets' / 'sprites' / 'effects'

CORE = (255, 246, 214, 255)
MID = (255, 182, 56, 255)
EDGE = (226, 110, 24, 255)
DEEP = (150, 60, 18, 255)


def _put(img: Image.Image, x: float, y: float, color: tuple, keep_core: bool = True) -> None:
    x, y = round(x), round(y)
    if not (0 <= x < img.width and 0 <= y < img.height):
        return
    px = img.load()
    if keep_core and px[x, y] == CORE and color != CORE:
        return
    px[x, y] = color


def _stroke(img: Image.Image, points: list, core: tuple, edge: tuple) -> None:
    """Risco fino: núcleo claro no meio, borda dos dois lados, pontas afinando."""
    total = len(points) - 1
    for i, (x, y) in enumerate(points):
        t = i / total
        if 0 < i < total:
            nx, ny = points[i + 1][0] - points[i - 1][0], points[i + 1][1] - points[i - 1][1]
            length = math.hypot(nx, ny) or 1.0
            ox, oy = -ny / length, nx / length
            if 0.15 < t < 0.85:
                _put(img, x + ox, y + oy, edge)
                _put(img, x - ox, y - oy, edge)
        _put(img, x, y, core if 0.08 < t < 0.92 else edge, keep_core=False)


def _arc(cx: float, cy: float, r: float, a0: float, a1: float, steps: int = 60) -> list:
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * s / steps)) * r,
             cy + math.sin(math.radians(a0 + (a1 - a0) * s / steps)) * r) for s in range(steps + 1)]


def claw_small() -> Image.Image:
    """3 garras curvas (como um arranhão) com a barriga para a frente."""
    w, h, frames = 32, 24, 3
    strip = Image.new('RGBA', (w * frames, h))
    for f in range(frames):
        img = Image.new('RGBA', (w, h))
        wobble = (0.0, 1.0, -1.0)[f]
        for k, dx in enumerate((-5, 0, 5)):
            # arco de raio 14, centro atrás: a curva abre para a frente
            pts = _arc(8 + dx + wobble * (k - 1) * 0.5, 12, 13, -48, 48)
            pts = [(x + 6, y) for x, y in pts]
            _stroke(img, pts, CORE if k == 1 or f != 2 else MID, MID if k == 1 else EDGE)
        # rastro curto atrás do risco do meio
        for s in range(5):
            _put(img, 15 - s - f, 12, (MID, EDGE, EDGE, DEEP, DEEP)[s])
        strip.alpha_composite(img, (f * w, 0))
    return strip


def claw_x(size: int, per_beam: int, spacing: float) -> Image.Image:
    """X de garras: dois feixes de riscos levemente curvos que se cruzam."""
    frames = 3
    strip = Image.new('RGBA', (size * frames, size))
    c = size / 2
    reach = size * 0.42
    for f in range(frames):
        img = Image.new('RGBA', (size, size))
        pulse = (0.0, 1.0, 0.5)[f]
        for sign in (1, -1):
            # feixe de cima-esquerda para baixo-direita (e o espelho)
            dx, dy = 1.0, sign * 1.0
            length = math.hypot(dx, dy)
            dx, dy = dx / length, dy / length
            nx, ny = -dy, dx
            for k in range(per_beam):
                off = (k - (per_beam - 1) / 2) * spacing
                pts = []
                for s in range(41):
                    t = s / 40 * 2 - 1
                    bend = (1 - t * t) * 2.0  # barriga para a frente
                    pts.append((c + dx * t * (reach + pulse) + nx * off + bend,
                                c + dy * t * (reach + pulse) + ny * off))
                middle = k == (per_beam - 1) // 2 or per_beam == 2
                _stroke(img, pts, CORE if middle or f == 1 else MID, MID if middle else EDGE)
        # brilho no cruzamento
        for ox, oy, color in ((0, 0, CORE), (1, 0, CORE), (-1, 0, MID), (0, 1, MID), (0, -1, MID)):
            _put(img, c + ox, c + oy, color, keep_core=False)
        strip.alpha_composite(img, (f * size, 0))
    return strip


def claw_spark() -> Image.Image:
    """Faísca de impacto: riscos âmbar saindo do centro e se apagando."""
    w, frames = 24, 4
    strip = Image.new('RGBA', (w * frames, w))
    angles = [0, 50, 100, 160, 205, 250, 300]
    for f in range(frames):
        img = Image.new('RGBA', (w, w))
        inner, outer = 1 + f * 2.5, 4 + f * 3.0
        color = (CORE, MID, EDGE, DEEP)[f]
        for i, a in enumerate(angles):
            r_out = outer + (i % 2) * 2
            for s in range(8):
                r = inner + (r_out - inner) * s / 7
                _put(img, 12 + math.cos(math.radians(a)) * r, 12 + math.sin(math.radians(a)) * r,
                     color if s > 2 else (MID if f < 2 else color), keep_core=False)
        if f == 0:
            for ox in (-1, 0, 1):
                for oy in (-1, 0, 1):
                    _put(img, 12 + ox, 12 + oy, CORE, keep_core=False)
        strip.alpha_composite(img, (f * w, 0))
    return strip


def claw_flash() -> Image.Image:
    """Brilho na mão a cada arremesso (estrelinha que some)."""
    w, frames = 16, 3
    strip = Image.new('RGBA', (w * frames, w))
    for f in range(frames):
        img = Image.new('RGBA', (w, w))
        r = (5, 6, 4)[f]
        color = (CORE, MID, EDGE)[f]
        for s in range(-r, r + 1):
            _put(img, 8 + s, 8, color if abs(s) < r - 1 else EDGE, keep_core=False)
            _put(img, 8, 8 + s * 0.6, color if abs(s) < r - 1 else EDGE, keep_core=False)
        if f < 2:
            for ox, oy in ((-2, -2), (2, -2), (-2, 2), (2, 2)):
                _put(img, 8 + ox, 8 + oy, MID)
        strip.alpha_composite(img, (f * w, 0))
    return strip


def main() -> None:
    sprites = {
        'claw_shot_small': claw_small(),
        'claw_shot_medium': claw_x(32, 2, 4.0),
        'claw_shot_large': claw_x(48, 3, 5.0),
        'claw_spark': claw_spark(),
        'claw_flash': claw_flash(),
    }
    for name, img in sprites.items():
        img.save(OUT / f'{name}.png')
        print(name, img.size)


if __name__ == '__main__':
    main()
