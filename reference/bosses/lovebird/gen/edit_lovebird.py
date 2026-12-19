"""Aproxima a opção 3 (side_raw_13.png) do agapórnis do dono.
1) guide: pinta por código a cabeça de cinza-escuro e a gola de cinza-claro
   (guia de cores, grátis) -> guide_head.png
2) edit SEMENTE: edit-image-pixen limpa e completa (1 geração) -> edit_<semente>.png

Uso (da raiz do repositório): python reference/bosses/lovebird/gen/edit_lovebird.py guide|edit SEMENTE
"""
import colorsys
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from PIL import Image  # noqa: E402

DESC = (
    'evil cyborg masked lovebird boss, same pose, armor, claws and red eye. Whole head dark charcoal grey '
    'like a mask, round head, no crest, thick white ring around the red eye, big heavy hooked salmon pink '
    'steel beak, neck and chest light grey to white, red core on chest, blue wings and blue belly with '
    'armor plates, dark wing tips, missile pod under the wing, crisp pixel art, dark outline')


def p(name: str) -> str:
    return os.path.join(HERE, name)


def is_blue(r: int, g: int, b: int) -> tuple:
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return 0.5 < h < 0.72 and s > 0.3, v


def guide() -> None:
    im = Image.open(p('side_raw_13.png')).convert('RGBA')
    px = im.load()
    for y in range(160):
        for x in range(160):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            blue, v = is_blue(r, g, b)
            if not blue:
                continue
            if y < 62 and x > 70:
                t = int(40 + v * 80)
                px[x, y] = (t, t, t + 6, 255)
            elif y < 84 and 66 < x < 126:
                t = int(150 + v * 90)
                px[x, y] = (t, t, t + 4, 255)
    im.save(p('guide_head.png'))


def edit(seed: int) -> None:
    from pixellab_api import post2, wait_job, b64, img
    src = Image.open(p('guide_head.png')).convert('RGBA')
    r = post2('edit-image-pixen', {'image': b64(src), 'description': DESC, 'width': src.width,
                                   'height': src.height, 'seed': seed, 'no_background': True})
    job = wait_job(r['background_job_id'])
    print('usage', job.get('usage'))
    img(job['last_response']['image']).save(p(f'edit_{seed}.png'))


if __name__ == '__main__':
    if sys.argv[1] == 'guide':
        guide()
    else:
        edit(int(sys.argv[2]))
