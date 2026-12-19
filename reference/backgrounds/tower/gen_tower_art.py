"""Gera na PixelLab a arte crua da área do arranha-céu (Girafa).

Uso: python reference/backgrounds/tower/gen_tower_art.py <nome> [<nome>...]
Nomes: far, mid (camadas de fundo, ajustadas depois por
tools/process_background.py tower) e helicopter (enfeite da cobertura,
salvo em reference/props/tower/ e ajustado por tools/gen_tower_sprites.py).
Cada chamada gasta 1 geração.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import post, img  # noqa: E402

HERE = os.path.dirname(__file__)
PROPS = os.path.join(HERE, '..', '..', 'props', 'tower')
STYLE = ('pixel art, night, cool navy blue and teal palette, no red, '
         'single color dark outline, medium shading, no anti-aliasing')
JOBS = {
    'far': (HERE, 'far_raw.png', 320, 180, False,
            'wide panoramic view from the top of a very tall skyscraper at night, a huge city far below '
            'with thousands of tiny teal and pale yellow lights, flat horizon line in the lower third, '
            'deep navy sky with stars, a pale moon and thin long clouds, ' + STYLE + ', background, '
            'no buildings in the foreground'),
    'mid': (HERE, 'mid_raw.png', 320, 128, True,
            'row of tops of tall modern glass skyscrapers at night, dark navy and teal glass facades '
            'with a grid of small dim lit windows, flat roofs with antennas and small spires, '
            + STYLE + ', side view background layer, no sky, no ground'),
    'helicopter': (PROPS, 'helicopter_raw.png', 128, 64, True,
                   'sleek black corporate helicopter parked on the ground, side view facing left, '
                   'dark graphite and teal body, long tail boom, skids, rotor blades, small amber lights, '
                   + STYLE + ', no people, no logo text'),
}

if __name__ == '__main__':
    for name in sys.argv[1:]:
        folder, out, w, h, transparent, desc = JOBS[name]
        r = post('generate-image-pixflux', {
            'description': desc,
            'image_size': {'width': w, 'height': h},
            'no_background': transparent,
            'text_guidance_scale': 8,
        })
        os.makedirs(folder, exist_ok=True)
        img(r['image']).save(os.path.join(folder, out))
        print('salvo', name)
