"""Gera na PixelLab a pose encolhida (tuck) do Miguel para o mortal para a
frente do golpe no ar (slash_air). A versão do jogo é montada por
tools/build_blade_flip.py (gira a pose por RotSprite e desenha a lâmina e o
rastro por código).

Uso (da raiz do repositório):
  python reference/hero/flip_bodies/gen_flip.py guides   # grátis: flip_in.png (guias por código)
  python reference/hero/flip_bodies/gen_flip.py keys [semente]  # 1 geração (edit-image-pixen): flip_out_<semente>.png
  python reference/hero/flip_bodies/gen_flip.py split NOME_DA_SAIDA  # grátis: tuck_<i>.png (quadros 64x64)
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, os.path.join(REPO, 'tools'))
from PIL import Image, ImageDraw  # noqa: E402

HERO = os.path.join(REPO, 'my-hero-son', 'assets', 'sprites', 'hero')
BODIES = os.path.join(REPO, 'reference', 'hero', 'attack_bodies')
CELL = 64

OUTLINE = (20, 16, 22, 255)
ARMOR = [(78, 80, 90, 255), (51, 52, 60, 255), (34, 34, 40, 255)]
ARMOR_FAR = [(51, 52, 60, 255), (34, 34, 40, 255), (29, 20, 26, 255)]
RED = (220, 30, 40, 255)

DESC = ('repaint every frame as the same boy hero of the first frame: same face, same brown hair, '
        'graphite gray armor suit with small red lights, keep each pose exactly: mid-air front flip, '
        'body curled into a tight ball, both knees pulled up to the chest, one arm stretched straight forward '
        'holding a short sword hilt, airborne, side view facing right, single color black outline, '
        'basic shading, crisp pixels, no blade, not pure black')

## Poses encolhidas: (quadril, inclinação do tronco em graus horários,
## coxa, canela, pé) — ângulos absolutos (0 = frente, 90 = baixo, -90 = cima).
TUCKS = [
    {'lean': 15, 'front': (-12, 100, 175), 'back': (-2, 108, 180)},
    {'lean': 30, 'front': (-25, 90, 170), 'back': (-12, 100, 175)},
    {'lean': 5, 'front': (-5, 105, 180), 'back': (8, 112, 185)},
]
THIGH, SHIN = 14.0, 12.0
HIP = (26, 42)       # quadril no corpo de 64x64 (antes de inclinar)


def p(*names: str) -> str:
    return os.path.join(HERE, *names)


def _pt(o: tuple, angle: float, dist: float) -> tuple:
    a = math.radians(angle)
    return o[0] + math.cos(a) * dist, o[1] + math.sin(a) * dist


def _limb(d: ImageDraw.ImageDraw, a: tuple, b: tuple, half: float, colors: list) -> None:
    ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    poly = [_pt(a, ang + 90, half), _pt(b, ang + 90, half * 0.9), _pt(b, ang - 90, half * 0.9), _pt(a, ang - 90, half)]
    d.polygon([(round(x), round(y)) for x, y in poly], fill=colors[1], outline=OUTLINE)
    d.line([_pt(a, ang - 90, half - 1.2), _pt(b, ang - 90, half * 0.9 - 1.2)], fill=colors[0], width=1)
    d.ellipse([b[0] - half * 0.9, b[1] - half * 0.9, b[0] + half * 0.9, b[1] + half * 0.9], fill=colors[1], outline=OUTLINE)


def _leg(layer: Image.Image, hip: tuple, spec: tuple, far: bool) -> None:
    d = ImageDraw.Draw(layer)
    colors = ARMOR_FAR if far else ARMOR
    knee = _pt(hip, spec[0], THIGH)
    ankle = _pt(knee, spec[1], SHIN)
    _limb(d, hip, knee, 4.2, colors)
    _limb(d, knee, ankle, 3.6, colors)
    d.point([(round(knee[0]), round(knee[1]))], fill=RED)
    toe = _pt(ankle, spec[2], 6.0)
    _limb(d, ankle, toe, 3.0, colors)


def upper_body() -> Image.Image:
    """Cabeça, tronco e braço da frente esticado (corpo 2 do golpe 1, sem as
    pernas), em 64x64."""
    src = Image.open(os.path.join(BODIES, 'slash_1_body.png')).convert('RGBA').crop((256, 0, 384, 64))
    out = Image.new('RGBA', (CELL, CELL))
    top = src.crop((24, 0, 88, 43))
    out.alpha_composite(top, (0, 0))
    return out


def guide(spec: dict) -> Image.Image:
    upper = upper_body()
    hip = HIP
    if spec['lean']:
        upper = upper.rotate(-spec['lean'], center=hip, resample=Image.NEAREST)
    cell = Image.new('RGBA', (CELL, CELL))
    back = Image.new('RGBA', (CELL, CELL))
    _leg(back, (hip[0] - 2, hip[1]), spec['back'], True)
    cell.alpha_composite(back)
    cell.alpha_composite(upper)
    front = Image.new('RGBA', (CELL, CELL))
    _leg(front, (hip[0] + 2, hip[1]), spec['front'], False)
    cell.alpha_composite(front)
    # centraliza no quadro
    box = cell.getbbox()
    out = Image.new('RGBA', (CELL, CELL))
    out.alpha_composite(cell.crop(box), ((CELL - box[2] + box[0]) // 2, (CELL - box[3] + box[1]) // 2))
    return out


def guides() -> None:
    base = Image.open(os.path.join(HERO, 'hero_idle.png')).convert('RGBA').crop((0, 0, CELL, CELL))
    cells = [base] + [guide(t) for t in TUCKS]
    sheet = Image.new('RGBA', (CELL * len(cells), CELL))
    for i, c in enumerate(cells):
        sheet.alpha_composite(c, (i * CELL, 0))
        c.save(p(f'guide_{i}.png'))
    sheet.save(p('flip_in.png'))
    print('flip_in.png', sheet.size)


def keys(seed: int) -> None:
    from pixellab_api import post2, wait_job, b64, img
    src = Image.open(p('flip_in.png')).convert('RGBA')
    r = post2('edit-image-pixen', {'image': b64(src), 'description': DESC, 'width': src.width,
                                   'height': src.height, 'seed': seed, 'no_background': True})
    job = wait_job(r['background_job_id'])
    print('usage', job.get('usage'))
    img(job['last_response']['image']).save(p(f'flip_out_{seed}.png'))


def split(name: str) -> None:
    sheet = Image.open(p(name)).convert('RGBA')
    for i in range(1, sheet.width // CELL):
        sheet.crop((i * CELL, 0, (i + 1) * CELL, CELL)).save(p(f'tuck_{i}.png'))
    print('tuck_*.png salvos')


if __name__ == '__main__':
    mode = sys.argv[1]
    if mode == 'guides':
        guides()
    elif mode == 'keys':
        keys(int(sys.argv[2]) if len(sys.argv) > 2 else 7)
    elif mode == 'split':
        split(sys.argv[2])
    else:
        raise SystemExit('modo desconhecido: ' + mode)
