"""Gera na PixelLab a Planta-mãe (subchefe da Selva). Fontes cruas aqui;
a versão do jogo é montada por tools/build_jungle_mother.py.
Uso: python reference/bosses/jungle_mother/gen_mother.py closed|open|attack
Cada chamada gasta 1 geração."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import post, post2, wait_job, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

OUT = os.path.dirname(os.path.abspath(__file__))
STYLE = ('pixel art, side view facing right, single color very dark outline, medium shading, '
         'no anti-aliasing, transparent background')
CLOSED = ('giant robotic carnivorous mother plant boss, a huge closed armored bulb pod like a giant '
          'venus flytrap head made of overlapping dark green metal leaf plates with riveted grey steel '
          'edges, a glowing orange-red core light leaking through a thin seam in the middle, sitting on '
          'a thick short segmented metal trunk, many big mechanical root tentacles and spiky leaves '
          'spreading wide on the ground at the bottom edge, dark forest green and '
          'gunmetal palette, ' + STYLE + ', no eyes, no face, not pure black')
OPEN = ('Open the giant bulb wide like a flower: the leaf plates of the pod spread apart up and to the '
        'sides, exposing a big round bright glowing orange-yellow energy core in the middle of the pod, '
        'with small metal teeth around it. Keep the same trunk, roots at the bottom edge, colors and '
        'thick dark outline.')
ATTACK = ('The giant plant rears back and roars: the bulb opens halfway with jaws pointing right, '
          'the glowing orange core shows through, leaves raised up, vines lashing out. Keep the same '
          'trunk, roots at the bottom edge, colors and thick dark outline.')

if __name__ == '__main__':
    which = sys.argv[1]
    if which == 'closed':
        r = post('generate-image-pixflux', {
            'description': CLOSED, 'image_size': {'width': 128, 'height': 128},
            'no_background': True, 'text_guidance_scale': 8})
        img(r['image']).save(os.path.join(OUT, 'closed_raw.png'))
    else:
        base = Image.open(os.path.join(OUT, 'closed_raw.png')).convert('RGBA')
        r = post2('edit-image-pixen', {'image': b64(base), 'description': OPEN if which == 'open' else ATTACK,
                                       'width': 128, 'height': 128, 'seed': 7, 'no_background': True})
        job = wait_job(r['background_job_id'])
        img(job['last_response']['image']).save(os.path.join(OUT, which + '_raw.png'))
        print(job.get('usage'))
    print('salvo', which)
