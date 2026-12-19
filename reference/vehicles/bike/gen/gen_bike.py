"""Gera a moto do Miguel na PixelLab a partir do conceito (bike_concept_01).

O conceito é uma foto de moto de série de herói japonês dos anos 80: o
init_image foi espelhado (olhando para a direita), sem fundo e sem a marca
do fabricante. A moto do jogo é original: só segue as cores e a silhueta.

Uso (1 geração por imagem):
  python reference/vehicles/bike/gen/gen_bike.py SEMENTE FORCA          # 1ª rodada (moto branca)
  python reference/vehicles/bike/gen/gen_bike.py dark SEMENTE FORCA     # v2: pixflux a partir do guide_low_gun.png
  python reference/vehicles/bike/gen/gen_bike.py dark_edit SEMENTE      # v2: edit-image-pixen no guide_low_gun.png

v2 (pedido do dono): mais baixa e estilizada, parte branca em grafite quase
preto e um canhão na traseira. O guia é feito por código a partir da opção B
(bike_raw_12_300): branco -> grafite, parte de cima comprimida, canhão.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post, post2, wait_job, b64, img  # noqa: E402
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


DARK_DESC = (
    'pixel art sprite, side view of a low sleek aggressive futuristic hero motorcycle facing right, '
    'long low stretched body, dark graphite near-black fairing panels with bold red stripes, thin blue and yellow stripes, '
    'red fuel tank, low smoked windshield, round glowing blue light on the rear, '
    'a mounted laser cannon on the rear tail pointing backwards with a glowing red muzzle, '
    'graphite wheels, silver disc brake, tokusatsu hero vehicle, single color black outline, '
    'crisp hard pixels, no text, no logo, no rider, no background, no ground, no shadow, not pure black')


def gen_dark(seed: int, strength: int) -> None:
    init = Image.open(os.path.join(HERE, 'guide_low_gun.png')).convert('RGBA')
    body = {'description': DARK_DESC, 'image_size': {'width': 144, 'height': 96},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'highly detailed',
            'text_guidance_scale': 8, 'init_image': b64(init),
            'init_image_strength': strength, 'seed': seed}
    r = post('generate-image-pixflux', body)
    img(r['image']).save(os.path.join(HERE, f'bike_dark_{seed}_{strength}.png'))
    print(r.get('usage'))


# o pixen aceita no máximo 500 caracteres
EDIT_DESC = (
    'clean up this pixel art motorcycle side view facing right: make it lower and sleeker, '
    'dark graphite near-black fairing with bold red stripes, low smoked windshield, '
    'laser cannon mounted on the rear tail pointing backwards with glowing red muzzle, '
    'single color black outline, crisp pixels, not pure black, no rider, no text')


def gen_dark_edit(seed: int) -> None:
    src = Image.open(os.path.join(HERE, 'guide_low_gun.png')).convert('RGBA')
    r = post2('edit-image-pixen', {'image': b64(src), 'description': EDIT_DESC, 'width': src.width,
                                   'height': src.height, 'seed': seed, 'no_background': True})
    job = wait_job(r['background_job_id'])
    print('usage', job.get('usage'))
    img(job['last_response']['image']).save(os.path.join(HERE, f'bike_dark_edit_{seed}.png'))


if __name__ == '__main__':
    if sys.argv[1] == 'dark':
        gen_dark(int(sys.argv[2]), int(sys.argv[3]))
    elif sys.argv[1] == 'dark_edit':
        gen_dark_edit(int(sys.argv[2]))
    else:
        gen(int(sys.argv[1]), int(sys.argv[2]))
