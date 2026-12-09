"""Pose base do Rinoceronte fiel ao conceito 2 (escolha do dono), com os
punhos trocados por brocas (ideia do dono). init_image = conceito 2 espelhado,
sem fundo, reduzido a 128 px (concept2_128.png) com as brocas rabiscadas
(guide_concept2_drills.png). 1 geração. Saída: concept2_drills_raw.png.

Uso (da raiz do repositório): python reference/bosses/rhino/gen/gen_concept2_drills.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gen_rhino import post, b64, img, palette_image, p  # noqa: E402
from PIL import Image  # noqa: E402

DESC = (
    'pixel art boss, heavy bipedal robot rhinoceros standing, side view facing right, '
    'armored robot rhino head with a sharp horn pointing up, small orange eye, '
    'bulky white, light gray and graphite armor plates with orange lights, thick round shoulder pad, '
    'both hands are big cone drill bits on the forearms pointing down with orange and steel spiral grooves, '
    'short thick legs, feet on the bottom edge, graphite gray not pure black, crisp hard pixels, '
    'no text, no background, no ground, no fists, no helmet lamp')


def main() -> None:
    init = Image.open(p('guide_concept2_drills.png')).convert('RGBA')
    body = {'description': DESC, 'image_size': {'width': 128, 'height': 128},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'medium detail',
            'color_image': b64(palette_image()), 'text_guidance_scale': 8,
            'init_image': b64(init), 'init_image_strength': 450, 'seed': 31}
    r = post('generate-image-pixflux', body)
    img(r['image']).save(p('concept2_drills_raw.png'))
    print(r.get('usage'))


if __name__ == '__main__':
    main()
