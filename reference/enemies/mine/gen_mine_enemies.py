"""Gera na PixelLab os inimigos da Mina (fontes cruas aqui; a versão do
jogo é montada por tools/build_mine_enemies.py).
Uso: python reference/enemies/mine/gen_mine_enemies.py miner|miner_throw|digger|digger_closed
Cada chamada gasta 1 geração."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import post, post2, wait_job, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

OUT = os.path.dirname(os.path.abspath(__file__))
STYLE = ('pixel art, side view facing right, single color very dark outline, medium shading, '
         'no anti-aliasing, transparent background')
MINER = ('small stocky robot miner enemy, boxy dented ochre-yellow and dark grey metal body, a round '
         'mining hard hat with a glowing amber headlamp, one round teal visor eye, short thick mechanical '
         'legs with boots, holding a big pickaxe over the shoulder, a small backpack with a glowing violet '
         'crystal ore chunk, full body standing, feet at the bottom edge, ' + STYLE + ', not pure black, no red')
MINER_THROW = ('Change the pose: the robot miner throws the pickaxe overhand forward, the arm holding the '
               'pickaxe stretched up and forward above the head, body leaning forward, front leg stepping '
               'forward. Keep the same robot, hard hat, headlamp, colors, outline and feet at the bottom edge.')
DIGGER = ('big monstrous mining excavator machine enemy, heavy tank treads at the bottom, rusty ochre-yellow '
          'armored body with dark grey steel plates and hazard stripes, a huge toothed digging bucket on the '
          'front like a monster jaw facing right, two glowing amber headlights like angry eyes, exhaust pipes, '
          'violet crystal ore chunks in a hopper on its back, ' + STYLE + ', not pure black, no red')
## A pose base já veio de boca aberta (vira a mordida); a edição fecha a boca.
DIGGER_CLOSED = ('Close the big monster jaw of the excavator: the toothed lower jaw shuts tight against the '
                 'upper head, only the tips of the steel teeth showing along the closed mouth line, no open '
                 'mouth, no tongue. Keep the same machine, eye, treads at the bottom edge, colors and outline.')

JOBS = {
    'miner': ('miner_raw.png', 64, 64, MINER),
    'digger': ('digger_raw.png', 128, 96, DIGGER),
}
EDITS = {
    'miner_throw': ('miner_raw.png', 'miner_throw_raw.png', 64, 64, MINER_THROW),
    'digger_closed': ('digger_raw.png', 'digger_closed_raw.png', 128, 96, DIGGER_CLOSED),
}

if __name__ == '__main__':
    which = sys.argv[1]
    if which in JOBS:
        out, w, h, desc = JOBS[which]
        r = post('generate-image-pixflux', {
            'description': desc, 'image_size': {'width': w, 'height': h},
            'no_background': True, 'text_guidance_scale': 8})
        img(r['image']).save(os.path.join(OUT, out))
    else:
        src, out, w, h, desc = EDITS[which]
        base = Image.open(os.path.join(OUT, src)).convert('RGBA')
        r = post2('edit-image-pixen', {'image': b64(base), 'description': desc, 'width': w,
                                       'height': h, 'seed': 7, 'no_background': True})
        job = wait_job(r['background_job_id'])
        img(job['last_response']['image']).save(os.path.join(OUT, out))
        print(job.get('usage'))
    print('salvo', which)
