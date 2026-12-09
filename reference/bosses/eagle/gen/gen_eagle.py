"""Gera na PixelLab a chefe Águia (fontes cruas nesta pasta; a versão do jogo é
montada por tools/build_eagle_boss.py). Visual fiel ao conceito 1 do dono
(reference/bosses/eagle/eagle_concept_01.jpeg), espelhado para olhar à direita.

Uso (da raiz do repositório):
  python reference/bosses/eagle/gen/prep_concept.py      # init_160.png (grátis)
  python reference/bosses/eagle/gen/gen_eagle.py base [semente] [força]   # 1 geração (pixflux + init_image)
  python reference/bosses/eagle/gen/gen_eagle.py anim NOME N PRIMEIRO [ULTIMO] "ação"
      # animate-with-text-v3: ~1 geração a cada 2 quadros
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post, post2, wait_job, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

BASE_DESC = (
    'pixel art boss, female robot eagle humanoid flying, front view, the white eagle head is turned to the right in side profile, '
    'white feathered eagle head with spiky crest, bright orange hooked beak pointing right, one glowing blue eye, '
    'huge spread mechanical wings with dark graphite feathers and gold bronze armor plates and blue lights, '
    'cream white and graphite armored body, bronze joints, long mechanical bird legs with sharp talons, '
    'graphite gray not pure black, crisp hard pixels, no text, no background, no ground, no shadow')


def p(name: str) -> str:
    return os.path.join(HERE, name)


# Paleta do conceito 1: contorno, grafite das asas, creme do corpo, bronze/
# dourado das placas, laranja do bico e azul do olho e das luzes.
PALETTE = [(22, 22, 32), (44, 46, 58), (68, 70, 84), (98, 100, 114), (134, 136, 150),
           (176, 164, 140), (216, 204, 180), (240, 234, 218), (252, 250, 244),
           (92, 60, 34), (150, 98, 46), (200, 140, 62), (236, 186, 96),
           (244, 150, 30), (60, 150, 230), (150, 220, 255)]


def palette_image() -> Image.Image:
    out = Image.new('RGB', (len(PALETTE), 1))
    out.putdata(PALETTE)
    out.save(p('eagle_palette.png'))
    return out


def gen_base(seed: int, strength: int) -> None:
    init = Image.open(p('init_160.png')).convert('RGBA')
    body = {'description': BASE_DESC, 'image_size': {'width': 160, 'height': 160},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'highly detailed',
            'color_image': b64(palette_image()), 'text_guidance_scale': 8,
            'init_image': b64(init), 'init_image_strength': strength, 'seed': seed}
    r = post('generate-image-pixflux', body)
    img(r['image']).save(p(f'base_raw_{seed}_{strength}.png'))
    print(r.get('usage'))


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
        gen_base(int(sys.argv[2]) if len(sys.argv) > 2 else 31,
                 int(sys.argv[3]) if len(sys.argv) > 3 else 450)
    elif mode == 'anim':
        args = sys.argv[2:]
        last = args[3] if len(args) > 4 else ''
        gen_anim(args[0], int(args[1]), args[2], last, args[-1])
    else:
        raise SystemExit('modo desconhecido: ' + mode)
