"""Gera na PixelLab opções do chefe Macaco (dupla com o Porco samurai, pedido do
dono, dez/2026). Estilo puxado do conceito do porco
(reference/bosses/samurai_pig/samurai_pig_concept_01.jpeg): armadura grafite e
vermelha, olhos vermelhos, ninja-robô parceiro do samurai.

Uso (da raiz do repositório):
  python reference/bosses/monkey/gen/gen_monkey.py SEMENTE   # 1 geração -> monkey_raw_<semente>.png
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

DESC = (
    'pixel art boss, evil cyborg ninja monkey, side view facing right, full body, agile crouched ape pose, '
    'long mechanical arms, one hand holding a kunai, long curled robotic tail, brown fur on the face and chest, '
    'graphite grey ninja armor with red cords and red trim, red cloth mask scarf flowing behind, '
    'glowing red eyes, metal plates with bolts on shoulders and forearms, menacing grin, '
    'crisp hard pixels, single color dark outline, no text, no background, no ground, no shadow')

PALETTE = [(20, 20, 28), (44, 44, 54), (72, 72, 84), (110, 110, 124), (160, 160, 172),
           (220, 220, 226), (90, 52, 32), (130, 80, 46), (176, 118, 72), (214, 164, 120),
           (110, 18, 26), (170, 28, 36), (226, 48, 48), (255, 110, 100), (250, 200, 190),
           (255, 236, 180)]


def p(name: str) -> str:
    return os.path.join(HERE, name)


def main(seed: int) -> None:
    pal = Image.new('RGB', (len(PALETTE), 1))
    pal.putdata(PALETTE)
    pal.save(p('monkey_palette.png'))
    body = {'description': DESC, 'image_size': {'width': 128, 'height': 128},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'highly detailed',
            'color_image': b64(pal), 'text_guidance_scale': 8, 'seed': seed}
    r = post('generate-image-pixflux', body)
    img(r['image']).save(p(f'monkey_raw_{seed}.png'))
    print(seed, r.get('usage'))


if __name__ == '__main__':
    main(int(sys.argv[1]))
