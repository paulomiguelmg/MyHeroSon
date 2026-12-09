"""Monta as animações do chefe Rinoceronte (o minerador) a partir das saídas
da PixelLab e desenha por código a pedra do teto e os enfeites da arena.

Fontes (fora do projeto): reference/bosses/rhino/gen/ (geradas por
gen_rhino.py na mesma pasta):
  - base.png: pose parada (generate-image-pixflux com init_image = conceito 2
    recortado e espelhado, com uma broca e uma lanterna rabiscadas por cima).
  - charge.png: pose da investida, broca para a frente (edit-image-pixen).
  - run_00..07.png: corrida da investida (animate-with-text-v3, 1º = último
    quadro = charge.png; o 9º quadro, igual ao 1º, foi descartado).
  - leap_raw.png: salto com os punhos no alto (edit-image-pixen).
  - drill_down_raw.png: broca cravada no chão (edit-image-pixen a partir da
    charge.png; a 1ª tentativa, drill_down_fail.png, virou a cabeça).
  Chifre de rinoceronte (dez/2026, o dono achou a broca longa com cara de
  tamanduá): a broca saiu e virou um chifre curvo com a rosca laranja.
  - horn_base_raw.png / horn_charge_raw.png: edit-image-pixen sobre um guia
    desenhado por código (guide_horn_base/charge.png: broca apagada, focinho e
    chifre rabiscados).
  - run_horn_00..07.png: a cabeça nova passada para a corrida antiga por
    transfer_horn.py (deslocamento pela lanterna do capacete).
  - horn_leap.png: salto da PixelLab (horn_leap_raw.png, saiu sem chifre) +
    chifre da pose parada colado por add_leap_horn.py.
  - horn_pound_raw.png: soco duplo no chão (pedras do teto), edit-image-pixen.

Saídas (my-hero-son/assets/sprites/rhino/), quadros de 128x128 com os pés na
última linha e o meio dos pés no meio do quadro (origem do chefe):
  rhino_idle (2: respira), rhino_crouch (3: corpo 3, 6 e 10 px abaixo, por
  código), rhino_charge (4: pose da investida raspando a pata de trás),
  rhino_run (8), rhino_leap, rhino_drill (2: socos no chão tremendo; o nome
  ficou da broca antiga).
  rhino_rock.png: pedra do teto com cristais do minério raro (2 quadros 24x24:
  inteira e rachando), rhino_crate.png (caixote de explosivos 24x20, enfeite) e
  rhino_ore.png (monte de minério 32x14, enfeite).
Também reescreve entities/bosses/rhino/rhino_frames.tres.

Passada da corrida (medida nos pés apoiados, últimas linhas do quadro): o pé
no chão anda ~9 px para trás por quadro. Vai para
`BossRhino.run_stride_per_frame` (velocidade = 9 px x quadros por segundo).

Uso: python tools/build_rhino_boss.py
"""
import colorsys
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / 'reference' / 'bosses' / 'rhino' / 'gen'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites' / 'rhino'
FRAMES_TRES = ROOT / 'my-hero-son' / 'entities' / 'bosses' / 'rhino' / 'rhino_frames.tres'

FRAME = 128
RUN_FRAMES = 8
# Linha do quadril (o corpo acima dela respira) e abaixo dos joelhos (ao
# agachar, tudo acima dela desce).
HIP_Y = 78
KNEE_Y = 102
CROUCH_DEPTHS = (3, 6, 10)
# Caixa da broca na pose da investida (já alinhada) e da pata de trás.
DRILL_BOX = (82, 53, 128, 69)
BACK_FOOT_BOX = (14, 112, 52, 128)
SCRAPE_STEPS = (0, -2, -3, -1)
# Passo (px) da rosca da broca girando, por quadro.
DRILL_SPIN_STEP = 2
# Largura (px) de cada faixa da rosca e comprimento da ponta lisa.
DRILL_STRIPE = 4
DRILL_TIP_LENGTH = 9
# Tons (escuro, médio, claro) das faixas da broca.
DRILL_ORANGE = ((200, 96, 28, 255), (240, 140, 40, 255), (255, 196, 90, 255))
DRILL_STEEL = ((100, 102, 116, 255), (136, 140, 152, 255), (176, 180, 190, 255))

OUTLINE = (26, 24, 32, 255)
ROCK_DARK = (46, 40, 44, 255)
ROCK_MID = (84, 74, 72, 255)
ROCK_LIGHT = (122, 110, 100, 255)
CRYSTAL_DARK = (60, 120, 140, 255)
CRYSTAL = (110, 200, 220, 255)
CRYSTAL_SHINE = (220, 250, 255, 255)
HAZARD = (240, 140, 40, 255)
WOOD = (110, 72, 44, 255)
WOOD_DARK = (70, 44, 30, 255)


def load(name: str) -> Image.Image:
    return Image.open(GEN / name).convert('RGBA')


def feet_center(im: Image.Image, rows: int = 3) -> float:
    xs = [x for y in range(im.height - rows, im.height) for x in range(im.width)
          if im.getpixel((x, y))[3] > 0]
    return (min(xs) + max(xs)) / 2.0


def align(im: Image.Image, dx: int | None = None) -> Image.Image:
    """Pés na última linha e (se dx não vier) meio dos pés no meio do quadro."""
    box = im.getbbox()
    out = Image.new('RGBA', (FRAME, FRAME))
    out.alpha_composite(im, (0, FRAME - box[3]))
    if dx is None:
        dx = round(FRAME / 2 - feet_center(out))
    moved = Image.new('RGBA', (FRAME, FRAME))
    moved.alpha_composite(out, (dx, 0)) if dx >= 0 else moved.alpha_composite(out.crop((-dx, 0, FRAME, FRAME)), (0, 0))
    return moved


def lamp_x(im: Image.Image) -> float:
    """x médio da lanterna do capacete (amarelo claro), para alinhar poses."""
    xs = [x for y in range(im.height) for x in range(im.width)
          if (lambda c: c[3] > 0 and c[0] > 230 and c[1] > 180 and c[2] < 170)(im.getpixel((x, y)))]
    return sum(xs) / len(xs)


def lower_above(im: Image.Image, cut_y: int, depth: int) -> Image.Image:
    out = Image.new('RGBA', im.size)
    out.alpha_composite(im.crop((0, cut_y, im.width, im.height)), (0, cut_y))
    out.alpha_composite(im.crop((0, 0, im.width, cut_y)), (0, depth))
    return out


def shift_region(im: Image.Image, box: tuple, dx: int, dy: int) -> Image.Image:
    out = im.copy()
    piece = im.crop(box)
    ImageDraw.Draw(out).rectangle((box[0], box[1], box[2] - 1, box[3] - 1), fill=(0, 0, 0, 0))
    out.alpha_composite(piece, (box[0] + dx, box[1] + dy))
    return out


def is_drill_color(color: tuple) -> bool:
    r, g, b, a = color
    if a == 0:
        return False
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    orange = 0.03 < h < 0.14 and s > 0.5 and v > 0.45
    steel = s < 0.2 and v > 0.4
    return orange or steel


def spin_drill(im: Image.Image, step: int, box: tuple = DRILL_BOX) -> Image.Image:
    """Gira a broca: redesenha a rosca (faixas laranja e aço inclinadas) com a
    fase andando `step` px para a ponta. Mantém o claro/escuro de cada pixel
    (a luz da broca não muda) e a ponta lisa (DRILL_TIP_LENGTH px)."""
    out = im.copy()
    src = im.load()
    dst = out.load()
    xs = [x for y in range(box[1], box[3]) for x in range(box[0], box[2]) if is_drill_color(src[x, y])]
    if not xs:
        return out
    tip = max(xs) - DRILL_TIP_LENGTH
    center_y = (box[1] + box[3]) // 2
    for y in range(box[1], box[3]):
        for x in range(box[0], min(tip, box[2])):
            color = src[x, y]
            if not is_drill_color(color):
                continue
            v = max(color[:3])
            shade = 0 if v < 150 else (1 if v < 220 else 2)
            phase = ((x - step + abs(y - center_y) // 2) // DRILL_STRIPE) % 2
            dst[x, y] = (DRILL_ORANGE if phase == 0 else DRILL_STEEL)[shade]
    return out


def strip(frames: list, path: Path) -> None:
    out = Image.new('RGBA', (frames[0].width * len(frames), frames[0].height))
    for i, f in enumerate(frames):
        out.paste(f, (i * f.width, 0))
    out.save(path)
    print('ok', path.relative_to(ROOT), len(frames))


def build_rhino() -> None:
    base = align(load('horn_base_raw.png'))
    charge = align(load('horn_charge_raw.png'))
    run_dx = round(FRAME / 2 - feet_center(align(load('run_horn_00.png'), 0)))
    run = [align(load(f'run_horn_{i:02d}.png'), run_dx) for i in range(RUN_FRAMES)]
    # No salto um pé fica mais alto: alinhar pelos pés deslocaria o corpo.
    # Alinha pela lanterna do capacete, no mesmo x da pose parada.
    leap = align(load('horn_leap.png'), 0)
    leap = align(leap, round(lamp_x(base) - lamp_x(leap)))
    drill = align(load('horn_pound_raw.png'))

    strip([base, lower_above(base, HIP_Y, 1)], OUT / 'rhino_idle.png')
    strip([lower_above(base, KNEE_Y, d) for d in CROUCH_DEPTHS], OUT / 'rhino_crouch.png')
    strip([shift_region(charge, BACK_FOOT_BOX, dx, 0) for dx in SCRAPE_STEPS], OUT / 'rhino_charge.png')
    strip(run, OUT / 'rhino_run.png')
    strip([leap], OUT / 'rhino_leap.png')
    strip([drill, lower_above(drill, KNEE_Y, 1)], OUT / 'rhino_drill.png')


def build_rock() -> None:
    """Pedra do teto (24x24): bloco irregular com cristais do minério raro.
    2º quadro: rachada (antes de sumir)."""
    rng = random.Random(4)
    size = 24
    rock = Image.new('RGBA', (size, size))
    d = ImageDraw.Draw(rock)
    poly = [(3, 9), (7, 3), (15, 2), (21, 6), (22, 15), (18, 22), (7, 22), (2, 16)]
    d.polygon(poly, fill=ROCK_MID, outline=OUTLINE)
    # luz em cima à esquerda, sombra embaixo
    d.polygon([(4, 9), (7, 4), (14, 3), (12, 8), (6, 12)], fill=ROCK_LIGHT)
    d.polygon([(8, 21), (17, 21), (21, 15), (16, 17)], fill=ROCK_DARK)
    for _ in range(6):
        x, y = rng.randint(6, 18), rng.randint(6, 18)
        if rock.getpixel((x, y)) == ROCK_MID:
            rock.putpixel((x, y), ROCK_DARK)
    # cristais (o minério raro), saindo da pedra
    for (x, y, h) in ((14, 9, 6), (17, 11, 4), (9, 14, 4)):
        d.polygon([(x - 2, y + 2), (x, y - h), (x + 2, y + 2)], fill=CRYSTAL, outline=CRYSTAL_DARK)
        rock.putpixel((x, y - h + 2), CRYSTAL_SHINE)
    cracked = rock.copy()
    dc = ImageDraw.Draw(cracked)
    dc.line([(12, 2), (11, 9), (14, 14), (12, 22)], fill=OUTLINE)
    dc.line([(2, 12), (8, 13), (11, 9)], fill=OUTLINE)
    strip([rock, cracked], OUT / 'rhino_rock.png')


def build_props() -> None:
    crate = Image.new('RGBA', (24, 20))
    d = ImageDraw.Draw(crate)
    d.rectangle((0, 2, 23, 19), fill=WOOD, outline=OUTLINE)
    d.line([(1, 7), (22, 7)], fill=WOOD_DARK)
    d.line([(1, 13), (22, 13)], fill=WOOD_DARK)
    # faixa de perigo e símbolo de explosivo
    for x in range(1, 23, 4):
        d.line([(x, 17), (x + 2, 15)], fill=HAZARD)
    d.ellipse((8, 4, 15, 11), fill=HAZARD, outline=OUTLINE)
    d.line([(15, 4), (18, 1)], fill=OUTLINE)
    crate.putpixel((19, 0), (255, 236, 150, 255))
    crate.save(OUT / 'rhino_crate.png')
    ore = Image.new('RGBA', (32, 14))
    d = ImageDraw.Draw(ore)
    d.polygon([(0, 13), (5, 6), (12, 3), (20, 4), (27, 8), (31, 13)], fill=ROCK_MID, outline=OUTLINE)
    for (x, y, h) in ((9, 9, 6), (14, 8, 8), (20, 9, 5), (25, 11, 4)):
        d.polygon([(x - 2, y + 2), (x, y - h), (x + 2, y + 2)], fill=CRYSTAL, outline=CRYSTAL_DARK)
        ore.putpixel((x, y - h + 2), CRYSTAL_SHINE)
    ore.save(OUT / 'rhino_ore.png')
    print('ok props')


# (nome, arquivo, quadros (índices na faixa), fps, laço)
ANIMATIONS = [
    ('idle', 'rhino_idle', [0, 1], 2.5, True),
    ('crouch', 'rhino_crouch', [0, 1], 14.0, False),
    ('rise', 'rhino_crouch', [1, 0], 10.0, False),
    ('turn', 'rhino_crouch', [0, 0], 18.0, False),
    ('stunned', 'rhino_crouch', [1], 1.0, False),
    ('collapse', 'rhino_crouch', [0, 1, 2], 8.0, False),
    ('charge', 'rhino_charge', [0, 1, 2, 3], 14.0, True),
    ('run', 'rhino_run', list(range(RUN_FRAMES)), 10.0, True),
    ('leap', 'rhino_leap', [0], 1.0, False),
    ('drill', 'rhino_drill', [0, 1], 16.0, True),
]


def write_frames() -> None:
    files = []
    for _, f, _, _, _ in ANIMATIONS:
        if f not in files:
            files.append(f)
    lines = ['[gd_resource type="SpriteFrames" format=3]', '']
    for i, f in enumerate(files):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/rhino/{f}.png" id="{i + 1}_{f}"]')
    lines.append('')
    used = sorted({(f, k) for _, f, idx, _, _ in ANIMATIONS for k in idx}, key=lambda t: (files.index(t[0]), t[1]))
    for f, k in used:
        lines += [f'[sub_resource type="AtlasTexture" id="{f}_{k}"]',
                  f'atlas = ExtResource("{files.index(f) + 1}_{f}")',
                  f'region = Rect2({k * FRAME}, 0, {FRAME}, {FRAME})', '']
    lines.append('[resource]')
    anims = []
    for name, f, idx, fps, loop in ANIMATIONS:
        frames = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("%s_%d")\n}' % (f, k) for k in idx)
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                     % (frames, 'true' if loop else 'false', name, fps))
    lines.append('animations = [' + ', '.join(anims) + ']')
    FRAMES_TRES.parent.mkdir(parents=True, exist_ok=True)
    FRAMES_TRES.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print('ok', FRAMES_TRES.relative_to(ROOT))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    build_rhino()
    build_rock()
    build_props()
    write_frames()


if __name__ == '__main__':
    main()
