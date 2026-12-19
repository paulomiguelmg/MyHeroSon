"""Monta a moto final do Miguel a partir da opção C (bike_dark_21_400, escolha
do dono: "fiel ao modelo de exemplo"): apaga o canhão de rascunho e desenha
por código um canhão laser encaixado na rabeta, apontando para trás.

Uso: python reference/vehicles/bike/gen/build_bike.py  -> bike_final.png
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = (20, 20, 28)
DARK = (42, 44, 56)
MID = (66, 68, 82)
LIGHT = (112, 114, 130)
RED = (196, 34, 44)
RED_L = (240, 86, 86)
GLOW = (255, 210, 200)

# Canhão em ASCII (x = 0 é a boca, à esquerda; topo na linha 27 da imagem)
# o = contorno, d = escuro, m = médio, l = brilho, r = vermelho, R = vermelho claro, g = brilho da boca
CANNON = [
    '..............ooooooooooooooooooo.....',
    '.............olllllllllllllllllllmo...',
    'oo...........ommmmmmmmmmmmmmmmmmmmmo..',
    'gRoooooooooooommrrrrrrrrrrrrrRRmmmmmo.',
    'gRllllllllllldmmmmmmmmmmmmmmmmmmmmmmmo',
    'gRmmmmmmmmmmmmdmdmdmdmdmmmmmmmmmmmmmdo',
    'gRdddddddddddddddddddddddddddddddddddo',
    'oooooooooooooodddddddddddddddddddddddo',
    '...............ooddoooooooooooddoo....',
    '................odo..........odo......',
]
TOP = 27
COLORS = {'o': OUT, 'd': DARK, 'm': MID, 'l': LIGHT, 'r': RED, 'R': RED_L, 'g': GLOW}


def main() -> None:
    im = Image.open(os.path.join(HERE, 'bike_dark_21_400.png')).convert('RGBA')
    a = np.array(im)
    a[:37, :40, 3] = 0  # tira o canhão de rascunho
    for dy, row in enumerate(CANNON):
        for dx, ch in enumerate(row):
            if ch in COLORS:
                a[TOP + dy, dx, :3] = COLORS[ch]
                a[TOP + dy, dx, 3] = 255
    Image.fromarray(a).save(os.path.join(HERE, 'bike_final.png'))
    print('bike_final.png')


if __name__ == '__main__':
    main()
