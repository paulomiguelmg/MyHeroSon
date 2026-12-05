"""Monta a animação do "pescoço periscópio" da Forma Girafa, sem PixelLab.

Corta a pose parada na linha do pescoço, sobe o capacete e preenche o vão
com um pescoço de girafa (creme, sombra do lado de trás, manchas marrons e
contorno preto) que vai esticando quadro a quadro.

Saída: assets/sprites/hero_giraffe/hero_giraffe_periscope.png, quadros de
64x128 (o corpo fica na mesma posição dos quadros de 64x64: pés na linha 95,
32 px de folga em cima e embaixo, como os golpes de 128 px).

Uso: python tools/build_giraffe_neck.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / 'my-hero-son'
SRC = ROOT / 'assets/sprites/hero_giraffe/hero_giraffe_idle.png'
OUT = ROOT / 'assets/sprites/hero_giraffe/hero_giraffe_periscope.png'

FRAME = 64
TALL = 128
TOP_PAD = 32                 # folga em cima do quadro de 64 px
NECK_ROW = 27                # primeira linha do corpo (o capacete fica acima)
NECK_LEFT, NECK_RIGHT = 28, 36   # colunas do contorno do pescoço
# Base do pescoço mais larga (px a mais de cada lado) nas últimas linhas.
BASE_FLARE = [3, 2, 2, 1, 1]
# Quanto o capacete sobe em cada quadro (começa devagar e assenta no fim).
RISES = [0, 7, 14, 20, 25, 28, 30]

OUTLINE = (0, 0, 0, 255)
CREAM = (255, 239, 179, 255)
SHADE = (213, 180, 115, 255)
SPOT = (154, 60, 5, 255)
SPOT_DARK = (119, 46, 5, 255)
# Manchas (linha a partir do capacete, coluna da esquerda, largura, altura).
# Presas ao capacete: sobem junto com ele, como num pescoço de verdade.
SPOTS = [(2, 30, 3, 3), (6, 33, 2, 3), (10, 29, 3, 2), (13, 32, 3, 3),
         (17, 30, 2, 3), (21, 33, 2, 2), (24, 29, 3, 3), (28, 32, 3, 2)]


def neck_layer(rise: int) -> Image.Image:
    layer = Image.new('RGBA', (FRAME, TALL))
    if rise <= 0:
        return layer
    px = layer.load()
    top = TOP_PAD + NECK_ROW - rise - 2      # um pouco por baixo do queixo
    bottom = TOP_PAD + NECK_ROW + 2          # e por baixo da gola
    for y in range(top, bottom):
        from_bottom = bottom - 1 - y
        flare = BASE_FLARE[from_bottom] if from_bottom < len(BASE_FLARE) else 0
        left, right = NECK_LEFT - flare, NECK_RIGHT + flare
        px[left, y] = OUTLINE
        px[right, y] = OUTLINE
        for x in range(left + 1, right):
            px[x, y] = SHADE if x <= left + 2 else CREAM
    for row, col, w, h in SPOTS:
        for dy in range(h):
            y = top + row + dy
            if y >= bottom:
                continue
            for dx in range(w):
                x = col + dx
                if NECK_LEFT < x < NECK_RIGHT:
                    px[x, y] = SPOT_DARK if x <= NECK_LEFT + 2 else SPOT
    return layer


def build_frame(base: Image.Image, rise: int) -> Image.Image:
    head = base.crop((0, 0, FRAME, NECK_ROW))
    body = base.crop((0, NECK_ROW, FRAME, FRAME))
    frame = Image.new('RGBA', (FRAME, TALL))
    frame.alpha_composite(neck_layer(rise))
    frame.alpha_composite(body, (0, TOP_PAD + NECK_ROW))
    frame.alpha_composite(head, (0, TOP_PAD - rise))
    return frame


def main() -> None:
    base = Image.open(SRC).convert('RGBA').crop((0, 0, FRAME, FRAME))
    strip = Image.new('RGBA', (FRAME * len(RISES), TALL))
    for i, rise in enumerate(RISES):
        strip.alpha_composite(build_frame(base, rise), (i * FRAME, 0))
    strip.save(OUT)
    print(OUT, strip.size)


if __name__ == '__main__':
    main()
