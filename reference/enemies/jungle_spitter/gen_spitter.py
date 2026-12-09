"""Gera na PixelLab a planta-robô cuspidora da Selva (fontes cruas aqui;
a versão do jogo é montada por tools/build_jungle_spitter.py).
Uso: python reference/enemies/jungle_spitter/gen_spitter.py closed|open
Cada chamada gasta 1 geração."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import post, post2, wait_job, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

OUT = os.path.dirname(os.path.abspath(__file__))
STYLE = ('pixel art, side view facing right, single color very dark outline, medium shading, '
         'no anti-aliasing, transparent background')
CLOSED = ('small robotic carnivorous plant enemy, a closed armored bulb pod like a venus flytrap head '
          'with dark green metal leaf plates and riveted grey steel jaw edges, a glowing orange-red core '
          'light visible through a thin seam, standing on a short thick segmented metal stem with '
          'mechanical root claws gripping the ground at the bottom edge, dark forest green and gunmetal '
          'palette, ' + STYLE + ', no eyes, no face, not pure black')
OPEN = ('Open the jaws of the plant wide: the top jaw lifts up and back, the bottom jaw drops, showing '
        'a bright glowing orange-yellow seed launcher core and small metal teeth inside the mouth, mouth '
        'facing right and slightly up. Keep the same stem, roots at the bottom edge, colors and outline.')

if __name__ == '__main__':
    which = sys.argv[1]
    if which == 'closed':
        r = post('generate-image-pixflux', {
            'description': CLOSED, 'image_size': {'width': 64, 'height': 64},
            'no_background': True, 'text_guidance_scale': 8})
        img(r['image']).save(os.path.join(OUT, 'closed_raw.png'))
    else:
        base = Image.open(os.path.join(OUT, 'closed_raw.png')).convert('RGBA')
        r = post2('edit-image-pixen', {'image': b64(base), 'description': OPEN, 'width': 64,
                                       'height': 64, 'seed': 7, 'no_background': True})
        job = wait_job(r['background_job_id'])
        img(job['last_response']['image']).save(os.path.join(OUT, 'open_raw.png'))
        print(job.get('usage'))
    print('salvo', which)
