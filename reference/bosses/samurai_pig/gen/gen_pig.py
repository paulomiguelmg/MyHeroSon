"""Gera na PixelLab o Porco samurai fiel ao conceito do dono (pixflux com
init_image = conceito recortado e espelhado, prep_concept.py -> init_128.png).

Uso (da raiz do repositório):
  python reference/bosses/samurai_pig/gen/gen_pig.py SEMENTE FORCA   # 1 geração -> pig_raw_<semente>_<forca>.png
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

DESC = (
    'pixel art boss, evil cyborg samurai pig, stocky heavy body, three quarter view facing right, '
    'black samurai kabuto helmet with silver crescent horns and red gem, pink pig face with snout and white tusks, '
    'glowing red eyes, layered graphite samurai armor with red lacing, big shoulder plates, red rope belt, '
    'glowing red lights on the chest, katana held low in one hand with red tassel sheath on the back, '
    'graphite grey not pure black, crisp hard pixels, no text, no background, no ground, no shadow')

PALETTE = [(18, 18, 24), (40, 40, 48), (64, 64, 74), (96, 96, 108), (140, 140, 152),
           (196, 196, 204), (244, 244, 246), (110, 16, 24), (170, 26, 34), (226, 40, 44),
           (255, 96, 90), (170, 86, 84), (214, 120, 116), (240, 160, 150), (252, 206, 196),
           (236, 220, 200)]


def p(name: str) -> str:
    return os.path.join(HERE, name)


def main(seed: int, strength: int) -> None:
    pal = Image.new('RGB', (len(PALETTE), 1))
    pal.putdata(PALETTE)
    pal.save(p('pig_palette.png'))
    body = {'description': DESC, 'image_size': {'width': 128, 'height': 128},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'highly detailed',
            'color_image': b64(pal), 'text_guidance_scale': 8, 'seed': seed,
            'init_image': b64(Image.open(p('init_128.png')).convert('RGBA')),
            'init_image_strength': strength}
    r = post('generate-image-pixflux', body)
    img(r['image']).save(p(f'pig_raw_{seed}_{strength}.png'))
    print(seed, strength, r.get('usage'))


if __name__ == '__main__':
    main(int(sys.argv[1]), int(sys.argv[2]))
