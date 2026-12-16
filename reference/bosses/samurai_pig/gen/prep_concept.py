"""Recorta o Porco samurai do conceito do dono (GrabCut, sem fundo e sem a
sombra do chão), espelha (o jogo olha para a direita) e reduz para servir de
init_image na PixelLab. Não gasta geração. Saídas: concept_cut.png, init_128.png

Uso (da raiz do repositório): python reference/bosses/samurai_pig/gen/prep_concept.py
"""
import os

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'samurai_pig_concept_01.jpeg')
RECT = (40, 60, 960, 870)
FLOOR_Y = 925
BG = np.array([197, 186, 187])
BG_TOL = 20.0
CANVAS = 128
TARGET_H = 120


def main() -> None:
    bgr = cv2.imread(SRC)
    mask = np.zeros(bgr.shape[:2], np.uint8)
    bgm = np.zeros((1, 65), np.float64)
    fgm = np.zeros((1, 65), np.float64)
    cv2.grabCut(bgr, mask, RECT, bgm, fgm, 6, cv2.GC_INIT_WITH_RECT)
    fg = np.where((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
    fg[FLOOR_Y:, :] = 0
    # Bolsões do fundo (cinza rosado liso) que o GrabCut deixou entre a espada e o corpo.
    rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB).astype(int)
    dist = np.sqrt(((rgb - BG) ** 2).sum(axis=2))
    fg[(dist < BG_TOL) & (rgb[:, :, 0] - rgb[:, :, 1] > 5)] = 0
    rgba = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGBA)
    rgba[:, :, 3] = fg
    im = Image.fromarray(rgba)
    im = im.crop(im.getbbox()).transpose(Image.FLIP_LEFT_RIGHT)
    im.save(os.path.join(HERE, 'concept_cut.png'))
    scale = TARGET_H / im.height
    small = im.resize((round(im.width * scale), TARGET_H), Image.LANCZOS)
    if small.width > CANVAS:
        small = small.resize((CANVAS, round(small.height * CANVAS / small.width)), Image.LANCZOS)
    a = np.array(small)
    a[:, :, 3] = np.where(a[:, :, 3] > 128, 255, 0)
    small = Image.fromarray(a)
    canvas = Image.new('RGBA', (CANVAS, CANVAS), (0, 0, 0, 0))
    canvas.paste(small, ((CANVAS - small.width) // 2, CANVAS - small.height), small)
    canvas.save(os.path.join(HERE, 'init_128.png'))


if __name__ == '__main__':
    main()
