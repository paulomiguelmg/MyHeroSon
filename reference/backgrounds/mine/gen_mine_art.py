"""Gera na PixelLab as camadas de fundo da Mina (área do Rinoceronte).

Uso: python reference/backgrounds/mine/gen_mine_art.py far|mid
Ajustadas depois por tools/gen_mine_sprites.py. Cada chamada gasta 1 geração.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import post, img  # noqa: E402

HERE = os.path.dirname(__file__)
STYLE = ('pixel art, dark underground, brown-grey rock, warm amber lantern light, cyan and violet '
         'glowing crystals, no red, single color dark outline, medium shading, no anti-aliasing')
JOBS = {
    'far': ('far_raw.png', 320, 180, False,
            'huge dark underground mine cavern seen from inside, far rock walls with layered ledges, '
            'old wooden scaffolds and tiny amber lantern lights far away, rail tracks on wooden trestles '
            'crossing the cavern, veins of glowing violet crystal ore in the walls, dust in the air, '
            + STYLE + ', background, wide panoramic, no characters'),
    'mid': ('mid_raw.png', 320, 128, True,
            'row of dark rock pillars and stalactites with wooden mine support beams and hanging lanterns, '
            'silhouettes of mine carts full of violet crystal ore, a few cyan crystal clusters, '
            + STYLE + ', side view background layer, no sky, no characters'),
}

if __name__ == '__main__':
    for name in sys.argv[1:]:
        out, w, h, transparent, desc = JOBS[name]
        r = post('generate-image-pixflux', {
            'description': desc, 'image_size': {'width': w, 'height': h},
            'no_background': transparent, 'text_guidance_scale': 8})
        img(r['image']).save(os.path.join(HERE, out))
        print('salvo', name)
