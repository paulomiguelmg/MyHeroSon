"""Ajusta as camadas de fundo geradas na PixelLab para o jogo.

Uso: python tools/process_background.py city_ruins

Lê as imagens cruas de reference/backgrounds/<fundo>/ (far_raw.png,
mid_raw.png) e grava em my-hero-son/assets/backgrounds/<fundo>_far.png e _mid.png.

O que faz:
- amplia 2x (pixels maiores = parece mais longe e cobre a tela de 480x270);
- tira um pouco da saturação e escurece, para o fundo não brigar com o Miguel;
- na camada do meio, mistura uma neblina azul (as janelas laranja ficam
  apagadas e não confundem com a energia vermelha do herói).
"""
import colorsys
import os
import sys

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son')
SCALE = 2

# (saturação mantida 0..1, brilho 0..1, cor da neblina, força da neblina 0..1)
LAYERS = {
    'far': (0.8, 0.85, (20, 22, 48), 0.15),
    'mid': (0.5, 0.75, (30, 34, 64), 0.55),
}


def adjust(image: Image.Image, keep_sat: float, bright: float, fog: tuple, fog_amount: float) -> Image.Image:
    out = image.convert('RGBA').copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            r2, g2, b2 = colorsys.hsv_to_rgb(h, s * keep_sat, v * bright)
            rgb = [c * 255 for c in (r2, g2, b2)]
            rgb = [round(c + (f - c) * fog_amount) for c, f in zip(rgb, fog)]
            px[x, y] = (*rgb, 255 if a > 127 else 0)  # sem meia-transparência
    return out.resize((out.width * SCALE, out.height * SCALE), Image.NEAREST)


def main(name: str) -> None:
    src = os.path.join(os.path.dirname(__file__), '..', 'reference', 'backgrounds', name)
    dst = os.path.join(ROOT, 'assets', 'backgrounds')
    os.makedirs(dst, exist_ok=True)
    for layer, params in LAYERS.items():
        raw = Image.open(os.path.join(src, f'{layer}_raw.png'))
        out = adjust(raw, *params)
        path = os.path.join(dst, f'{name}_{layer}.png')
        out.save(path)
        print(f'{os.path.normpath(path)}: {out.width}x{out.height}')


if __name__ == '__main__':
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1])
