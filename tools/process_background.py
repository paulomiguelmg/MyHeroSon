"""Ajusta as camadas de fundo geradas na PixelLab para o jogo.

Uso: python tools/process_background.py city_ruins
     python tools/process_background.py jungle_ruins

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
## Ajustes por fundo (o padrão é LAYERS). A selva (cidade tomada pela
## selva) é verde e azul-petróleo, escurecida, com neblina verde.
PRESETS = {
    'jungle_ruins': {
        'far': (0.7, 0.62, (14, 40, 40), 0.25),
        'mid': (0.6, 0.62, (16, 42, 42), 0.35),
    },
}
## Apagar pedaços da imagem crua antes de ajustar: (camada, centro x, y,
## raio, brilho mínimo). Ex.: a camada do meio da selva veio com uma lua
## repetida (a lua fica só na camada de longe).
ERASE = {
    'jungle_ruins': [('mid', 161, 31, 25, 0.45)],
}
## Borda de cima recortada (linhas da imagem crua): copas que encostam no
## topo da camada viram folhas soltas, em vez de uma linha reta.
RAGGED_TOP = {
    'jungle_ruins': {'mid': 14},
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


def erase_bright(image: Image.Image, cx: int, cy: int, radius: int, min_value: float) -> None:
    """Deixa transparentes os pixels claros (brilho >= min_value) num círculo."""
    px = image.load()
    for y in range(max(0, cy - radius), min(image.height, cy + radius + 1)):
        for x in range(max(0, cx - radius), min(image.width, cx + radius + 1)):
            if (x - cx) ** 2 + (y - cy) ** 2 > radius * radius:
                continue
            r, g, b, a = px[x, y]
            if a and max(r, g, b) / 255 >= min_value:
                px[x, y] = (0, 0, 0, 0)


def ragged_top(image: Image.Image, rows: int) -> None:
    """Some com as linhas de cima aos poucos, em tufos (ruído fixo por coluna)."""
    import zlib
    px = image.load()
    for x in range(image.width):
        # altura do recorte nesta coluna: tufos de 3 a 6 px de largura
        tuft = zlib.crc32(f'{x // 4}'.encode()) % 1000 / 1000
        jitter = zlib.crc32(f'{x}'.encode()) % 1000 / 1000
        cut = int(rows * (0.35 + 0.65 * tuft) + jitter * 2)
        for y in range(min(cut, image.height)):
            px[x, y] = (0, 0, 0, 0)


def main(name: str) -> None:
    src = os.path.join(os.path.dirname(__file__), '..', 'reference', 'backgrounds', name)
    dst = os.path.join(ROOT, 'assets', 'backgrounds')
    os.makedirs(dst, exist_ok=True)
    for layer, params in PRESETS.get(name, LAYERS).items():
        raw = Image.open(os.path.join(src, f'{layer}_raw.png')).convert('RGBA')
        for erase_layer, cx, cy, radius, min_value in ERASE.get(name, []):
            if erase_layer == layer:
                erase_bright(raw, cx, cy, radius, min_value)
        rows = RAGGED_TOP.get(name, {}).get(layer, 0)
        if rows:
            ragged_top(raw, rows)
        out = adjust(raw, *params)
        path = os.path.join(dst, f'{name}_{layer}.png')
        out.save(path)
        print(f'{os.path.normpath(path)}: {out.width}x{out.height}')


if __name__ == '__main__':
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1])
