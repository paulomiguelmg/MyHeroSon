"""Gera na PixelLab as opções de visual do agapórnis ciborgue (visual A:
"pássaro blindado", escolha do dono). Base: foto de frente do agapórnis do dono
(prep_photo.py -> init_160.png), espelhada para olhar à direita.

Uso (da raiz do repositório):
  python reference/bosses/lovebird/gen/gen_lovebird.py base SEMENTE FORCA   # 1 geração (com init_image)
  python reference/bosses/lovebird/gen/gen_lovebird.py side SEMENTE         # 1 geração (só texto, de lado)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

LOOK = (
    'evil cyborg lovebird boss, round chubby lovebird body, dark charcoal grey head like a mask, '
    'one glowing red cyber eye with a white metal ring around it, big sharp hooked beak of salmon pink steel, '
    'light grey white chest with a small glowing red energy core, blue feathers partly covered by blue armor plates '
    'with bolts, wing feathers with dark tips, missile launcher pods under the wings, sharp steel talons, '
    'menacing, crisp hard pixels, single color dark outline, no text, no background, no ground, no shadow')

PALETTE = [(24, 24, 34), (52, 54, 64), (84, 86, 98), (122, 124, 136), (170, 172, 180),
           (214, 214 , 218), (244, 244, 246), (32, 64, 120), (52, 102, 176), (92, 146, 214),
           (150, 192, 236), (230, 120, 120), (246, 170, 160), (180, 30, 40), (240, 50, 50),
           (255, 160, 120)]


def p(name: str) -> str:
    return os.path.join(HERE, name)


def palette_image() -> Image.Image:
    out = Image.new('RGB', (len(PALETTE), 1))
    out.putdata(PALETTE)
    out.save(p('lovebird_palette.png'))
    return out


def gen(desc: str, seed: int, out: str, init: str = '', strength: int = 0) -> None:
    body = {'description': desc, 'image_size': {'width': 160, 'height': 160},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'highly detailed',
            'color_image': b64(palette_image()), 'text_guidance_scale': 8, 'seed': seed}
    if init:
        body['init_image'] = b64(Image.open(p(init)).convert('RGBA'))
        body['init_image_strength'] = strength
    r = post('generate-image-pixflux', body)
    img(r['image']).save(p(out))
    print(out, r.get('usage'))


if __name__ == '__main__':
    mode, seed = sys.argv[1], int(sys.argv[2])
    if mode == 'base':
        strength = int(sys.argv[3])
        gen('pixel art boss, three quarter view facing right, ' + LOOK, seed,
            f'base_raw_{seed}_{strength}.png', 'init_160.png', strength)
    elif mode == 'side':
        gen('pixel art boss, side view facing right, full body standing on a perch, ' + LOOK, seed,
            f'side_raw_{seed}.png')
    else:
        raise SystemExit('modo desconhecido: ' + mode)
