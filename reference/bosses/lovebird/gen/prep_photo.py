"""Recorta o agapórnis da foto de frente do dono (GrabCut), espelha para olhar
à direita e reduz para servir de init_image na PixelLab. Não gasta geração.

Uso (da raiz do repositório): python reference/bosses/lovebird/gen/prep_photo.py
Saídas: photo_cut.png (sem fundo) e init_160.png (quadro 160x160).
"""
import os

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'lovebird_photo_face.jpg')
# Retângulo em volta do pássaro na foto (x, y, largura, altura).
RECT = (270, 280, 990, 1170)
CANVAS = 160
TARGET_H = 140


def main() -> None:
    bgr = cv2.imread(SRC)
    mask = np.zeros(bgr.shape[:2], np.uint8)
    bg_model = np.zeros((1, 65), np.float64)
    fg_model = np.zeros((1, 65), np.float64)
    cv2.grabCut(bgr, mask, RECT, bg_model, fg_model, 6, cv2.GC_INIT_WITH_RECT)
    fg = np.where((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
    rgba = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGBA)
    rgba[:, :, 3] = fg
    im = Image.fromarray(rgba)
    im = im.crop(im.getbbox()).transpose(Image.FLIP_LEFT_RIGHT)
    im.save(os.path.join(HERE, 'photo_cut.png'))
    scale = TARGET_H / im.height
    small = im.resize((max(1, round(im.width * scale)), TARGET_H), Image.LANCZOS)
    a = np.array(small)
    a[:, :, 3] = np.where(a[:, :, 3] > 128, 255, 0)
    small = Image.fromarray(a)
    canvas = Image.new('RGBA', (CANVAS, CANVAS), (0, 0, 0, 0))
    canvas.paste(small, ((CANVAS - small.width) // 2, CANVAS - small.height - 4), small)
    canvas.save(os.path.join(HERE, 'init_160.png'))


if __name__ == '__main__':
    main()
