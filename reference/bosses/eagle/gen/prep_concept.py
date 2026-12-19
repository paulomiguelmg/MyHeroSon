"""Prepara o conceito 1 da Águia para servir de init_image na PixelLab:
tira o fundo (claro, liso) e a sombra do chão, espelha (o jogo olha para a
direita; no conceito o bico aponta para a esquerda) e reduz para caber num
quadro de 160x160 com folga. Saídas: concept1_cut.png (sem fundo, 256 px) e
init_160.png. Não gasta geração.

Uso (da raiz do repositório): python reference/bosses/eagle/gen/prep_concept.py
"""
import os
from collections import deque

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'eagle_concept_01.jpeg')
BG = np.array([202, 218, 208])
BG_TOL = 46.0
# Manchas fechadas da cor do fundo com pelo menos tantos pixels também saem.
MIN_HOLE = 25
# Sombra azulada no chão, embaixo dos pés (perto da última linha, em 256 px).
SHADOW_TOP = 228
CANVAS = 160
TARGET_W = 150


def p(name: str) -> str:
    return os.path.join(HERE, name)


def cut() -> Image.Image:
    im = Image.open(SRC).convert('RGB').resize((256, 256), Image.BOX)
    a = np.array(im).astype(int)
    h, w = a.shape[:2]
    dist = np.sqrt(((a - BG) ** 2).sum(axis=2))
    bg = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if dist[y, x] < BG_TOL:
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if dist[y, x] < BG_TOL:
                q.append((y, x))
    while q:
        y, x = q.popleft()
        if bg[y, x]:
            continue
        bg[y, x] = True
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx] and dist[ny, nx] < BG_TOL:
                q.append((ny, nx))
    # Fundo preso entre as pernas e as asas: manchas grandes da cor do fundo.
    seen = bg.copy()
    for sy in range(h):
        for sx in range(w):
            if seen[sy, sx] or dist[sy, sx] >= BG_TOL:
                continue
            blob = []
            q.append((sy, sx))
            seen[sy, sx] = True
            while q:
                y, x = q.popleft()
                blob.append((y, x))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and dist[ny, nx] < BG_TOL:
                        seen[ny, nx] = True
                        q.append((ny, nx))
            if len(blob) >= MIN_HOLE:
                for y, x in blob:
                    bg[y, x] = True
    # sombra: tons azulados médios embaixo dos pés
    r, b = a[..., 0], a[..., 2]
    shadow = (b > r + 15) & (a.sum(axis=2) > 330)
    shadow[:SHADOW_TOP] = False
    alpha = np.where(bg | shadow, 0, 255).astype(np.uint8)
    out = np.dstack([a.astype(np.uint8), alpha])
    image = Image.fromarray(out, 'RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    image = image.crop(image.getbbox())
    image.save(p('concept1_cut.png'))
    return image


def init(image: Image.Image) -> None:
    scale = TARGET_W / image.width
    small = image.resize((round(image.width * scale), round(image.height * scale)), Image.LANCZOS)
    arr = np.array(small)
    arr[..., 3] = np.where(arr[..., 3] > 127, 255, 0)
    small = Image.fromarray(arr, 'RGBA')
    canvas = Image.new('RGBA', (CANVAS, CANVAS))
    canvas.alpha_composite(small, ((CANVAS - small.width) // 2, CANVAS - small.height - 4))
    canvas.save(p('init_160.png'))
    print('init', small.size)


if __name__ == '__main__':
    init(cut())
