"""Gera a moto do Miguel na PixelLab a partir do conceito (bike_concept_01).

O conceito é uma foto de moto de série de herói japonês dos anos 80: o
init_image foi espelhado (olhando para a direita), sem fundo e sem a marca
do fabricante. A moto do jogo é original: só segue as cores e a silhueta.

Uso (1 geração por imagem):
  python reference/vehicles/bike/gen/gen_bike.py SEMENTE FORCA
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

DESC = (
    'pixel art sprite, side view of a futuristic hero motorcycle facing right, sport bike with full fairing, '
    'clear windshield at the front, white body panels with bold red and blue stripes and a thin yellow stripe, '
    'red fuel tank, dark navy seat, round glowing blue light on the tall rear tail, small camera device on the tail, '
    'graphite gray wheels and frame not pure black, silver disc brake, tokusatsu hero vehicle, '
    'crisp hard pixels, no text, no logo, no rider, no background, no ground, no shadow')


def gen(seed: int, strength: int) -> None:
    init = Image.open(os.path.join(HERE, 'init_144x96.png')).convert('RGBA')
    body = {'description': DESC, 'image_size': {'width': 144, 'height': 96},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'highly detailed',
            'text_guidance_scale': 8, 'init_image': b64(init),
            'init_image_strength': strength, 'seed': seed}
    r = post('generate-image-pixflux', body)
    img(r['image']).save(os.path.join(HERE, f'bike_raw_{seed}_{strength}.png'))
    print(r.get('usage'))


if __name__ == '__main__':
    gen(int(sys.argv[1]), int(sys.argv[2]))
