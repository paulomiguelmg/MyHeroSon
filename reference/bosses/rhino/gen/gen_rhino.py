"""Gera na PixelLab o chefe Rinoceronte (fontes cruas nesta pasta; a versão
do jogo é montada por tools/build_rhino_boss.py).

Uso (da raiz do repositório):
  python reference/bosses/rhino/gen/gen_rhino.py base      # 1 geração (pixflux)
  python reference/bosses/rhino/gen/gen_rhino.py pose NOME "descrição"   # 1 geração (pixen)
  python reference/bosses/rhino/gen/gen_rhino.py anim NOME N PRIMEIRO [ULTIMO] "ação"
      # animate-with-text-v3: ~1 geração a cada 2 quadros
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post, post2, wait_job, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

# Paleta: grafite (nada de preto puro), aço claro, laranja de perigo e o
# amarelo da lanterna.
PALETTE = [(26, 24, 32), (46, 46, 56), (70, 72, 84), (100, 102, 116), (136, 140, 152),
           (176, 180, 190), (214, 218, 224), (240, 242, 244), (120, 60, 20), (200, 96, 28),
           (240, 140, 40), (255, 196, 90), (255, 236, 150), (90, 74, 60), (60, 120, 140),
           (110, 200, 220)]

BASE_DESC = (
    'pixel art boss, heavy bipedal robot rhinoceros miner standing, side view facing right, '
    'huge rotating cone drill bit as its nose horn pointing forward with orange and steel spiral grooves, '
    'mining hard hat helmet with a glowing yellow headlamp on top of the head, thick riveted steel shoulder pads, '
    'bulky graphite gray and light steel armor plates with orange hazard stripes, big armored fists, short thick legs, '
    'feet on the bottom edge, graphite gray not pure black, crisp hard pixels, no text, no background, no ground')


def p(name: str) -> str:
    return os.path.join(HERE, name)


def palette_image() -> Image.Image:
    pal = Image.new('RGB', (16, 1))
    pal.putdata(PALETTE)
    pal.save(p('rhino_palette.png'))
    return pal


def gen_base() -> None:
    init = Image.open(p('init_128.png')).convert('RGBA')
    body = {'description': BASE_DESC, 'image_size': {'width': 128, 'height': 128},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'medium detail',
            'color_image': b64(palette_image()), 'text_guidance_scale': 8,
            'init_image': b64(init), 'init_image_strength': 300, 'seed': 31}
    r = post('generate-image-pixflux', body)
    img(r['image']).save(p('base_raw.png'))
    print(r.get('usage'))


def gen_pose(name: str, desc: str, source: str = 'base.png') -> None:
    base = Image.open(p(source)).convert('RGBA')
    r = post2('edit-image-pixen', {'image': b64(base), 'description': desc,
                                   'width': base.width, 'height': base.height,
                                   'seed': 7, 'no_background': True})
    job = wait_job(r['background_job_id'])
    img(job['last_response']['image']).save(p(name + '_raw.png'))
    print(job.get('usage'))


def gen_anim(name: str, count: int, first: str, last: str, action: str) -> None:
    body = {'first_frame': b64(Image.open(p(first)).convert('RGBA')), 'action': action,
            'frame_count': count, 'no_background': True, 'seed': 7}
    if last:
        body['last_frame'] = b64(Image.open(p(last)).convert('RGBA'))
    r = post2('animate-with-text-v3', body)
    job = wait_job(r['background_job_id'], 600)
    images = job['last_response']['images']
    for i, data in enumerate(images):
        img(data).save(p(f'{name}_{i:02d}.png'))
    print(len(images), job.get('usage'))


if __name__ == '__main__':
    mode = sys.argv[1]
    if mode == 'base':
        gen_base()
    elif mode == 'pose':
        gen_pose(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else 'base.png')
    elif mode == 'anim':
        gen_anim(sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5], sys.argv[6])
