"""Gera na PixelLab os corpos dos chutes com garras da Forma Águia (refeitos em
dez/2026: "zero fluidez"). A versão do jogo é montada por
tools/build_eagle_talon.py.

Ideia: poses-chave pelo `edit-image-pixen` (guias desenhadas por código, numa
folha só) e os quadros do meio pelo `animate-with-text-v3` com 1º e último
quadro (golpes encadeados: cada um começa na pose em que o anterior parou).
Os corpos vêm SEM asas: as asas (dobradas, abrindo, batendo) e o rastro
dourado são desenhados por código no build.

Uso (da raiz do repositório):
  python reference/hero_eagle/talon_bodies/gen_talon.py guides | air_guides | dive_guides | rider_guides
      # grátis: folhas de guias (keys_in, air_in, dive_in, rider_in)
  python reference/hero_eagle/talon_bodies/gen_talon.py keys | air | dive | rider [semente]
      # 1 geração (edit-image-pixen) cada: <folha>_out_<semente>.png
  python reference/hero_eagle/talon_bodies/gen_talon.py split
      # grátis: key_<nome>.png e air_<nome>.png (quadros de 96x96, pés na linha 95)
  python reference/hero_eagle/talon_bodies/gen_talon.py tween NOME N PRIMEIRO ULTIMO "ação"
      # animate-with-text-v3: tweens/NOME_<i>.png (N par; volta N+1 quadros).
      # Em 96x96 custou 1 geração por chamada (4 a 6 quadros).

Registro (dez/2026, 11 gerações, 3 descartadas: dive, rider e t7):
  keys (1): chute frontal (key_kick), chute bem alto (key_high, era a guia
      'double') e base larga (key_lunge); a PixelLab trocou as guias no ar
      por chutes de pé.
  air (1): encolhido no ar (air_tuck); 'fly' e 'dive' viraram chutes de pé.
  dive (1, DESCARTADA): repintou até a pose base deitada.
  rider (1, DESCARTADA): "rider kick" em diagonal; capacete virado para trás.
  t1 (1): parado -> chute frontal (key_base -> key_kick).
  t2 (1): joelho erguido (t1_4) -> chute bem alto (key_high).
  t3 (1): chute alto -> corte descendo -> base larga (key_lunge).
  t4 (1): base larga -> agacha e salta encolhido (air_tuck).
  t5 (1): encolhido -> voadora que pousa no chute (key_kick).
  t6 (1): encolhido -> pernas para baixo e para a frente (mergulho).
  t7 (1): voadora -> "rider kick" (saiu sentado com as duas pernas à frente;
      não usado, fica de referência).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, os.path.join(REPO, 'tools'))
from PIL import Image, ImageDraw  # noqa: E402

## Quadro dos corpos (pés na última linha, quadril no meio).
CELL = 96
FEET = 95
## Folha das poses-chave: 3x2 células de 85x96 (a PixelLab edita até 256 px).
SHEET_CELL = (85, 96)
## Quadril da pose parada (no quadro 64x64) e onde ele fica na célula.
STILL_HIP = (34, 46)
HIP_AT = (42, FEET - 17)

OUTLINE = (12, 12, 18, 255)
ARMOR = [(70, 77, 89, 255), (48, 53, 64, 255), (37, 41, 53, 255)]
ARMOR_FAR = [(53, 57, 69, 255), (37, 41, 53, 255), (30, 33, 44, 255)]
GOLD = (236, 186, 96, 255)
GOLD_DARK = (176, 120, 52, 255)

STYLE = ('pixel art, side view facing right, single color black outline, basic shading, '
         'graphite gray armor not pure black, crisp hard pixels, no background')
KEYS_DESC = (
    'repaint every frame as the same hero of the first frame: closed white eagle helmet with orange beak and blue eye, '
    'graphite gray armor with gold trims, armored boots with gold talon claws on the toes, '
    'keep each pose exactly: dynamic martial arts kicks, body leaning into each kick, long straight kicking leg, '
    'side view facing right, black outline, crisp pixels, no wings, no hair, no face skin')

## Poses-chave (guias). hip: deslocamento do quadril; lean: inclinação do
## tronco (graus, + = para trás); front/back: (coxa, canela, pé) em graus
## absolutos (0 = frente, 90 = baixo, -90 = cima). ground: pés no chão.
## 1ª folha (keys_in -> keys_out_7, 1 geração). A PixelLab ignorou as duas
## guias no ar e desenhou chutes altos: a 'double' virou o chute bem alto
## (pico do golpe 2, salvo como key_high.png).
POSES = {
    # Chute frontal na altura do peito (pico do golpe 1).
    'kick': {'hip': (0, 0), 'lean': 14, 'front': (-22, -24, -100), 'back': (96, 92, 0), 'ground': True},
    # Chute crescente alto: a perna passa por cima.
    'crescent': {'hip': (-4, -2), 'lean': 30, 'front': (-52, -70, -150), 'back': (104, 98, 0), 'ground': True},
    # Pisão em base larga (fim do golpe 2): pé da frente plantado à frente.
    'lunge': {'hip': (9, 4), 'lean': -8, 'front': (38, 100, 0), 'back': (115, 135, 10), 'ground': True},
    # Voadora dupla no ar (virou chute bem alto, ver acima).
    'double': {'hip': (-6, -22), 'lean': 38, 'front': (-4, -2, -90), 'back': (8, 6, -80), 'ground': False},
    # Mergulho de garras (virou outro chute alto).
    'dive': {'hip': (-2, -12), 'lean': 10, 'front': (48, 52, -30), 'back': (64, 70, -20), 'ground': False},
}
## 2ª folha (air_in -> air_out, 1 geração): poses no ar, com as pernas mais
## longas, como a PixelLab desenhou os chutes da 1ª folha.
AIR_POSES = {
    # Encolhido no ar (impulso da voadora e preparo do mergulho).
    'tuck': {'hip': (0, -26), 'lean': 4, 'front': (-40, 100, 0), 'back': (-20, 110, 10), 'ground': False},
    # Voadora: perna da frente esticada à frente, a de trás dobrada embaixo.
    'fly': {'hip': (-4, -24), 'lean': 22, 'front': (-6, -6, -90), 'back': (60, 150, 60), 'ground': False},
    # Mergulho de garras: as duas pernas esticadas para baixo e para a frente.
    'dive': {'hip': (-4, -20), 'lean': 12, 'front': (52, 56, -30), 'back': (70, 76, -20), 'ground': False},
}
AIR_DESC = (
    'repaint every frame as the same hero of the first frame: closed white eagle helmet with orange beak and blue eye, '
    'graphite gray armor with gold trims, armored boots with gold talon claws, keep each pose exactly: '
    'hero jumping high in mid-air, airborne flying kicks, feet off the ground, '
    'side view facing right, black outline, crisp pixels, no wings, no hair, no face skin')
## 3ª folha (dive_in -> dive_out, 1 geração): o mergulho de garras, que a
## 2ª folha também transformou em chute de pé.
DIVE_POSES = {
    'stoop': {'hip': (-6, -28), 'lean': 6, 'front': (58, 62, -30), 'back': (74, 80, -20), 'ground': False},
    'stoop2': {'hip': (-8, -28), 'lean': 14, 'front': (44, 50, -40), 'back': (62, 70, -30), 'ground': False},
}
DIVE_DESC = (
    'repaint every frame as the same hero of the first frame: closed white eagle helmet with orange beak and blue eye, '
    'graphite gray armor with gold trims, keep each pose exactly: diving down feet first through the air like an eagle '
    'striking prey, both legs stretched down and forward with gold talon claws open, falling, feet far above the ground, '
    'arms raised back, side view facing right, black outline, no wings, no hair')
## 4ª folha (rider_in -> rider_out, 1 geração): chute voador em diagonal
## ("rider kick", ideia do dono para o mergulho): corpo e perna do chute numa
## linha só, como uma flecha, a outra perna dobrada. Célula 0 = boneco por
## código; célula 1 = chute bem alto (key_high) girado 100° (sentido horário).
RIDER = {'hip': (6, -30), 'lean': 48, 'front': (42, 44, -40), 'back': (92, 175, 100), 'ground': False}
RIDER_DESC = (
    'same eagle armored hero: closed white eagle helmet with orange beak and blue eye, graphite gray armor with gold '
    'trims, keep the pose exactly: flying kick diving diagonally down through the air, body and kicking leg in one '
    'straight line like an arrow, kicking foot forward and down with gold talon claws, other leg bent, airborne, '
    'side view facing right, black outline, crisp pixels, no wings, no hair')
THIGH = 10.0
SHIN = 10.0


def rider_guides() -> None:
    import build_eagle_talon as t
    import build_eagle_form as ef
    global THIGH, SHIN
    THIGH = SHIN = 12.0
    sheet = Image.new('RGBA', (256, 128))
    puppet = guide('rider', {'rider': RIDER})
    cell = Image.new('RGBA', (128, 128))
    cell.alpha_composite(puppet, (16, 24))
    sheet.alpha_composite(cell)
    body = t.body_frame('key_high', (0, 0))[0]
    canvas = Image.new('RGBA', (128, 128))
    canvas.alpha_composite(body, (16, 16))
    spun = ef.rotate_about(canvas, -100, (64, 64))
    box = spun.getbbox()
    sheet.alpha_composite(spun.crop(box), (128 + (128 - box[2] + box[0]) // 2, (128 - box[3] + box[1]) // 2))
    sheet.save(p('rider_in.png'))
    print('rider_in.png', sheet.size)


def p(*names: str) -> str:
    return os.path.join(HERE, *names)


def still() -> Image.Image:
    import build_eagle_form
    return build_eagle_form.still_body()


def _pt(o: tuple, angle: float, dist: float) -> tuple:
    a = math.radians(angle)
    return o[0] + math.cos(a) * dist, o[1] + math.sin(a) * dist


def _limb(d: ImageDraw.ImageDraw, a: tuple, b: tuple, half: float, colors: list, gold: bool) -> None:
    ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    poly = [_pt(a, ang + 90, half), _pt(b, ang + 90, half * 0.9), _pt(b, ang - 90, half * 0.9), _pt(a, ang - 90, half)]
    d.polygon([(round(x), round(y)) for x, y in poly], fill=colors[1], outline=OUTLINE)
    d.line([_pt(a, ang - 90, half - 1.2), _pt(b, ang - 90, half * 0.9 - 1.2)], fill=colors[0], width=1)
    if gold:
        d.line([_pt(a, ang + 90, half - 1.5), _pt(b, ang + 90, half * 0.9 - 1.5)], fill=GOLD, width=1)


def _leg(layer: Image.Image, hip: tuple, spec: tuple, far: bool) -> None:
    d = ImageDraw.Draw(layer)
    colors = ARMOR_FAR if far else ARMOR
    knee = _pt(hip, spec[0], THIGH)
    ankle = _pt(knee, spec[1], SHIN)
    _limb(d, hip, knee, 3.4, colors, not far)
    _limb(d, knee, ankle, 3.0, colors, not far)
    # Joelheira dourada.
    d.ellipse([knee[0] - 2, knee[1] - 2, knee[0] + 2, knee[1] + 2], fill=GOLD_DARK if far else GOLD, outline=OUTLINE)
    # Bota: a sola aponta na direção `spec[2] + 90` (0 = pé chato no chão).
    foot = spec[2]
    toe = _pt(ankle, foot, 5.5)
    heel = _pt(ankle, foot + 180, 2.0)
    sole = _pt(ankle, foot + 90, 2.5)
    d.polygon([(round(x), round(y)) for x, y in (heel, _pt(heel, foot + 90, 2.5), _pt(toe, foot + 90, 1.5), toe,
                                                  _pt(ankle, foot - 90, 2.5))],
              fill=colors[1], outline=OUTLINE)
    # Três garras douradas curvas na ponta do pé.
    for k, spread in enumerate((-30, 0, 30) if not far else ()):
        base = _pt(toe, foot + 90, 1.0 * (k - 1))
        mid = _pt(base, foot + spread * 0.5, 3)
        tip = _pt(mid, foot + spread * 0.5 + 55, 3)
        d.line([base, mid, tip], fill=GOLD_DARK if far else GOLD, width=1)
    del sole


def guide(name: str, poses: dict = POSES) -> Image.Image:
    spec = poses[name]
    body = still()
    upper = Image.new('RGBA', (64, 64))
    upper.alpha_composite(body.crop((0, 0, 64, STILL_HIP[1] + 1)))
    if spec['lean']:
        upper = upper.rotate(spec['lean'], center=STILL_HIP, resample=Image.NEAREST)
    hip = (HIP_AT[0] + spec['hip'][0], HIP_AT[1] + spec['hip'][1])
    tall = (CELL, CELL + 40)
    cell = Image.new('RGBA', tall)
    back = Image.new('RGBA', tall)
    _leg(back, (hip[0] - 3, hip[1]), spec['back'], True)
    cell.alpha_composite(back)
    cell.alpha_composite(upper, (hip[0] - STILL_HIP[0], hip[1] - STILL_HIP[1]))
    front = Image.new('RGBA', tall)
    _leg(front, (hip[0] + 2, hip[1]), spec['front'], False)
    cell.alpha_composite(front)
    dy = FEET - (cell.getbbox()[3] - 1) if spec['ground'] else 0
    moved = Image.new('RGBA', (CELL, CELL))
    moved.alpha_composite(cell, (0, max(dy, 0)), (0, max(-dy, 0)))
    return moved


def base_cell() -> Image.Image:
    cell = Image.new('RGBA', (CELL, CELL))
    cell.alpha_composite(still(), (HIP_AT[0] - STILL_HIP[0], FEET - 63))
    return cell


def guides(poses: dict = POSES, sheet_name: str = 'keys_in.png') -> None:
    cells = [base_cell()] + [guide(n, poses) for n in poses]
    w, h = SHEET_CELL
    sheet = Image.new('RGBA', (256, h * ((len(cells) + 2) // 3)))  # lados múltiplos de 4
    for i, c in enumerate(cells):
        x0 = (CELL - w) // 2 + 2
        sheet.alpha_composite(c.crop((x0, 0, x0 + w, h)), ((i % 3) * w, (i // 3) * h))
    sheet.save(p(sheet_name))
    for name, c in zip(['base'] + list(poses), cells):
        c.save(p(f'guide_{name}.png'))
    print(sheet_name, sheet.size)


def keys(seed: int, src_name: str = 'keys_in.png', desc: str = KEYS_DESC, out_name: str = 'keys_out') -> None:
    from pixellab_api import post2, wait_job, b64, img
    src = Image.open(p(src_name)).convert('RGBA')
    r = post2('edit-image-pixen', {'image': b64(src), 'description': desc, 'width': src.width,
                                   'height': src.height, 'seed': seed, 'no_background': True})
    job = wait_job(r['background_job_id'])
    print('usage', job.get('usage'))
    img(job['last_response']['image']).save(p(f'{out_name}_{seed}.png'))


## Poses que a PixelLab desenhou com um pé no chão: pés na linha FEET.
GROUND_ALIGN = {'double', 'dive', 'fly'}


def clean(cell: Image.Image, min_size: int = 25) -> Image.Image:
    """Tira os pedacinhos soltos (restos da célula vizinha na folha)."""
    px = cell.load()
    w, h = cell.size
    seen = set()
    out = cell.copy()
    opx = out.load()
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or not px[x, y][3]:
                continue
            comp = [(x, y)]
            seen.add((x, y))
            k = 0
            while k < len(comp):
                cx, cy = comp[k]
                k += 1
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        q = (cx + dx, cy + dy)
                        if 0 <= q[0] < w and 0 <= q[1] < h and q not in seen and px[q][3]:
                            seen.add(q)
                            comp.append(q)
            if len(comp) < min_size:
                for q in comp:
                    opx[q] = (0, 0, 0, 0)
    return out


def split(src_name: str, names: list, prefix: str = 'key_') -> None:
    sheet = Image.open(p(src_name)).convert('RGBA')
    w, h = SHEET_CELL
    for i, name in enumerate(names):
        cell = Image.new('RGBA', (CELL, CELL))
        x0 = (CELL - w) // 2 + 2
        cell.alpha_composite(sheet.crop(((i % 3) * w, (i // 3) * h, (i % 3) * w + w, (i // 3) * h + h)), (x0, 0))
        cell = clean(cell)
        if name in GROUND_ALIGN:
            dy = FEET - (cell.getbbox()[3] - 1)
            moved = Image.new('RGBA', (CELL, CELL))
            moved.alpha_composite(cell, (0, max(dy, 0)), (0, max(-dy, 0)))
            cell = moved
        cell.save(p(f'{prefix}{name}.png'))
    print('key_*.png salvos')


def tween(name: str, count: int, first: str, last: str, action: str, seed: int = 7) -> None:
    from pixellab_api import post2, wait_job, b64, img
    body = {'first_frame': b64(Image.open(p(first)).convert('RGBA')), 'action': action,
            'frame_count': count, 'no_background': True, 'seed': seed}
    if last:
        body['last_frame'] = b64(Image.open(p(last)).convert('RGBA'))
    r = post2('animate-with-text-v3', body)
    job = wait_job(r['background_job_id'], 600)
    images = job['last_response']['images']
    os.makedirs(p('tweens'), exist_ok=True)
    for i, data in enumerate(images):
        img(data).save(p('tweens', f'{name}_{i}.png'))
    print(len(images), 'usage', job.get('usage'))


if __name__ == '__main__':
    mode = sys.argv[1]
    if mode == 'guides':
        guides()
    elif mode == 'keys':
        keys(int(sys.argv[2]) if len(sys.argv) > 2 else 7)
    elif mode == 'air_guides':
        THIGH = SHIN = 13.0
        guides(AIR_POSES, 'air_in.png')
    elif mode == 'air':
        keys(int(sys.argv[2]) if len(sys.argv) > 2 else 7, 'air_in.png', AIR_DESC, 'air_out')
    elif mode == 'dive_guides':
        THIGH = SHIN = 12.0
        guides(DIVE_POSES, 'dive_in.png')
    elif mode == 'dive':
        keys(int(sys.argv[2]) if len(sys.argv) > 2 else 7, 'dive_in.png', DIVE_DESC, 'dive_out')
    elif mode == 'rider_guides':
        rider_guides()
    elif mode == 'rider':
        keys(int(sys.argv[2]) if len(sys.argv) > 2 else 7, 'rider_in.png', RIDER_DESC, 'rider_out')
    elif mode == 'split':
        split('keys_out_7.png', ['base'] + list(POSES))
        split('air_out_7.png', ['base'] + list(AIR_POSES), 'air_')
        if os.path.exists(p('dive_out_7.png')):
            split('dive_out_7.png', ['base'] + list(DIVE_POSES), 'dive_')
    elif mode == 'tween':
        a = sys.argv[2:]
        tween(a[0], int(a[1]), a[2], a[3], a[4], int(a[5]) if len(a) > 5 else 7)
    else:
        raise SystemExit('modo desconhecido: ' + mode)
