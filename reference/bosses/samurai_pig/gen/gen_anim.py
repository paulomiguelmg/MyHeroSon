"""Animações e poses do Porco samurai na PixelLab, a partir da pose base aprovada (base.png).

Uso (da raiz do repositório):
  python reference/bosses/samurai_pig/gen/gen_anim.py anim NOME N PRIMEIRO [ULTIMO] "ação"
      # animate-with-text-v3 (~1 geração a cada 2 quadros) -> anim/NOME_<i>.png
  python reference/bosses/samurai_pig/gen/gen_anim.py pose NOME ENTRADA "descrição" [semente]
      # edit-image-pixen (1 geração) -> anim/NOME_<semente>.png
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post2, wait_job, b64, img  # noqa: E402
from PIL import Image  # noqa: E402


def p(name: str) -> str:
    return os.path.join(HERE, name)


def gen_anim(name: str, count: int, first: str, last: str, action: str) -> None:
    body = {'first_frame': b64(Image.open(p(first)).convert('RGBA')), 'action': action,
            'frame_count': count, 'no_background': True, 'seed': int(os.environ.get('SEED', '7'))}
    if last:
        body['last_frame'] = b64(Image.open(p(last)).convert('RGBA'))
    r = post2('animate-with-text-v3', body)
    job = wait_job(r['background_job_id'], 600)
    images = job['last_response']['images']
    for i, data in enumerate(images):
        img(data).save(p(f'anim/{name}_{i}.png'))
    print(len(images), job.get('usage'))


def gen_pose(name: str, src_name: str, desc: str, seed: int) -> None:
    src = Image.open(p(src_name)).convert('RGBA')
    r = post2('edit-image-pixen', {'image': b64(src), 'description': desc[:500], 'width': src.width,
                                   'height': src.height, 'seed': seed, 'no_background': True})
    job = wait_job(r['background_job_id'])
    print('usage', job.get('usage'))
    img(job['last_response']['image']).save(p(f'anim/{name}_{seed}.png'))


if __name__ == '__main__':
    mode, args = sys.argv[1], sys.argv[2:]
    if mode == 'anim':
        last = args[3] if len(args) > 4 else ''
        gen_anim(args[0], int(args[1]), args[2], last, args[-1])
    elif mode == 'pose':
        gen_pose(args[0], args[1], args[2], int(args[3]) if len(args) > 3 else 11)
