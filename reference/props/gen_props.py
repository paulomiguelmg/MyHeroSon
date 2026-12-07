"""Gera na PixelLab os enfeites da fase de entrada (fontes cruas aqui em
reference/props/; a versão usada no jogo é ajustada por
tools/gen_level_sprites.py). Uso: python reference/props/gen_props.py <nome>
Cada chamada gasta 1 geração."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', 'tools'))
from pixellab_api import post, img  # noqa: E402

OUT = os.path.dirname(__file__)
STYLE = ('pixel art, side view, night scene, cool blue-purple desaturated palette, '
         'single color dark outline, medium shading, no anti-aliasing')
JOBS = {
    'car_wreck': (128, 64, 'wrecked burned-out sedan car, side view, flat tires, broken windows, '
                  'dented dark grey-blue body with rust patches, ' + STYLE + ', no people, no fire'),
    'shop_facade': (192, 160, 'front of a ruined two-story city shop building, cracked dark blue-grey '
                    'bricks, broken top edge, two warm yellow lit windows and dark broken windows, '
                    'closed metal shutter at street level, ' + STYLE + ', flat front view, no sky, no ground'),
}

if __name__ == '__main__':
    name = sys.argv[1]
    w, h, desc = JOBS[name]
    r = post('generate-image-pixflux', {
        'description': desc,
        'image_size': {'width': w, 'height': h},
        'no_background': True,
        'text_guidance_scale': 8,
    })
    img(r['image']).save(os.path.join(OUT, f'{name}_raw.png'))
    print('salvo', name)
