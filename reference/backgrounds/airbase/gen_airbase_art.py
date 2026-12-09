"""Gera na PixelLab a arte crua da base aérea (área da Águia).

Uso: python reference/backgrounds/airbase/gen_airbase_art.py <nome> [<nome>...]
Nomes: far, mid (camadas de fundo) e plane, airship (enfeites, salvos em
reference/props/airbase/). Tudo é ajustado depois por
tools/gen_airbase_sprites.py. Cada chamada gasta 1 geração.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import post, img  # noqa: E402

HERE = os.path.dirname(__file__)
PROPS = os.path.join(HERE, '..', '..', 'props', 'airbase')
STYLE = ('pixel art, night, cool steel blue and dark slate palette, no red, '
         'single color dark outline, medium shading, no anti-aliasing')
JOBS = {
    'far': (HERE, 'far_raw.png', 320, 180, False,
            'wide panoramic night view of a huge military air base far away, flat land, long runway '
            'with rows of tiny amber and green lights in the lower third, distant hangars and control '
            'towers as small silhouettes, a few searchlight beams in the sky, two airships floating far '
            'away, deep navy sky with stars and thin clouds, ' + STYLE + ', background, nothing in the foreground'),
    'mid': (HERE, 'mid_raw.png', 320, 128, True,
            'row of dark military hangars with curved roofs, a tall airport control tower with a lit '
            'glass cabin, radar dishes, fuel tanks and antennas, small amber windows, '
            + STYLE + ', side view background layer, no sky, no ground'),
    # 1ª tentativa (descartada) saiu de frente; a 2ª pede o perfil.
    'plane': (PROPS, 'plane_raw.png', 192, 64, True,
              'side profile of a large military cargo airplane parked on the ground, seen exactly from the '
              'side, long horizontal fuselage pointing left, cockpit windows on the left end, tall tail fin '
              'on the right end, wing seen edge-on with one propeller engine, landing gear wheels at the '
              'bottom, dark steel blue and graphite body, small green and amber lights, '
              + STYLE + ', no people, no text'),
    'airship': (PROPS, 'airship_raw.png', 192, 96, True,
                'military zeppelin airship floating, side view facing left, long dark graphite gray balloon '
                'with metal ribs and steel blue panels, small gondola cabin underneath with lit amber '
                'windows, tail fins, propellers, ' + STYLE + ', no text, no logo'),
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
