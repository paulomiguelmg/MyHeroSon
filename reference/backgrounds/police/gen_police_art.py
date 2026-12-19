"""Gera na PixelLab a arte crua da Central da Polícia (área da dupla Porco + Macaco).

Uso: python reference/backgrounds/police/gen_police_art.py <nome> [<nome>...]
Nomes: far, mid (camadas de fundo) e car (viatura tombada, salva em
reference/props/police/). Tudo é ajustado depois por
tools/gen_police_sprites.py. Cada chamada gasta 1 geração.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import post, img  # noqa: E402

HERE = os.path.dirname(__file__)
PROPS = os.path.join(HERE, '..', '..', 'props', 'police')
STYLE = ('pixel art, night, navy blue and cool gray palette, small amber lights, '
         'single color dark outline, medium shading, no anti-aliasing')
JOBS = {
    'far': (HERE, 'far_raw.png', 320, 180, False,
            'wide panoramic night view of a big city skyline far away, rows of dark office towers '
            'with a few small amber windows, faint blue and red police siren glows reflecting on '
            'low clouds near the horizon, a couple of searchlight beams, deep navy sky with stars, '
            + STYLE + ', background, nothing in the foreground'),
    'mid': (HERE, 'mid_raw.png', 320, 128, True,
            'side view of a big old police headquarters building, gray stone facade with rows of '
            'barred windows, a few lit amber windows, flat roof with antennas and a water tank, '
            'a small blue lamp over the main door, chain link fence and parked police cars in front, '
            + STYLE + ', side view background layer, no sky, no ground, no text'),
    'car': (PROPS, 'car_raw.png', 160, 80, True,
            'side view of a wrecked police car flipped upside down on its roof, seen exactly from the '
            'side, dark navy and white body panels, broken siren light bar with one blue and one red '
            'lamp, dented doors, wheels up, ' + STYLE + ', no people, no text, no logo'),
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
