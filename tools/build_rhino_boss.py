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

Saídas (my-hero-son/assets/sprites/rhino/), quadros montados em 128x128 (160
de largura na investida, corrida, salto e saída do chão) com os pés na última
linha e o meio dos pés no meio do quadro (origem do chefe) e, no fim,
ampliados `SCALE` vezes por vizinho mais próximo (o "brutamontes": quadros de
256x256 e 320x256 no jogo; a pixel art fica com pixels de 2x2):
  rhino_idle (2: respira), rhino_crouch (3: corpo 3, 6 e 10 px abaixo, por
  código), rhino_charge (4: pose da investida raspando a pata de trás e a broca
  girando), rhino_run (8, broca girando), rhino_leap, rhino_drill (2: broca
  cravada tremendo).
  rhino_rock.png: pedra do teto com cristais do minério raro (2 quadros 24x24:
  inteira e rachando), rhino_crate.png (caixote de explosivos 24x20, enfeite) e
  rhino_ore.png (monte de minério 32x14, enfeite).
Também reescreve entities/bosses/rhino/rhino_frames.tres.

Passada da corrida (medida na arte ampliada, pixels nas 6 últimas linhas do
quadro): o pé da frente pousa no quadro 0 em x = 176 e, apoiado, vai até x = 98
no quadro 7, ou seja ~11 px para trás por quadro. Vai para
`BossRhino.run_stride_per_frame` (velocidade = 11 px x quadros por segundo).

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
# Ampliação final da arte do chefe (inteira, vizinho mais próximo). A pedra e os
# enfeites não são ampliados.
SCALE = 2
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


def align(im: Image.Image, dx: int | None = None, width: int = FRAME) -> Image.Image:
    """Pés na última linha e (se dx não vier) meio dos pés no meio do quadro.
    `width` > 128: quadro mais largo (a origem continua no meio)."""
    box = im.getbbox()
    out = Image.new('RGBA', (width, FRAME))
    out.alpha_composite(im, ((width - im.width) // 2, FRAME - box[3]))
    if dx is None:
        dx = round(width / 2 - feet_center(out))
    moved = Image.new('RGBA', (width, FRAME))
    moved.alpha_composite(out, (dx, 0)) if dx >= 0 else moved.alpha_composite(out.crop((-dx, 0, width, FRAME)), (0, 0))
    return moved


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


def upscale(im: Image.Image, factor: int) -> Image.Image:
    """Amplia por vizinho mais próximo (cada pixel vira um bloco factor x factor)."""
    return im.resize((im.width * factor, im.height * factor), Image.NEAREST)


def strip(frames: list, path: Path, scale: int = 1) -> None:
    """Salva os quadros numa faixa horizontal; `scale` > 1 amplia cada quadro."""
    if scale > 1:
        frames = [upscale(f, scale) for f in frames]
    out = Image.new('RGBA', (frames[0].width * len(frames), frames[0].height))
    for i, f in enumerate(frames):
        out.paste(f, (i * f.width, 0))
    out.save(path)
    print('ok', path.relative_to(ROOT), len(frames))


# --- Visual novo (dez/2026): conceito 2 do dono com braços de broca ---------
# Fontes em reference/bosses/rhino/gen/:
#   concept2_drills_raw.png: pose parada (pixflux, init = conceito 2 espelhado
#     com as brocas rabiscadas; gen_concept2_drills.py). As brocas dela saíram
#     chapadas e são redesenhadas aqui (`paint_drills`), girando.
#   c2_charge_raw.png: investida, brocas para a frente (edit-image-pixen).
#   c2_run_00..07.png: corrida (animate-with-text-v3, 1º = último = investida).
# O salto e a saída do chão são a investida girada para cima (RotSprite).
DRILL_OUTLINE = (26, 24, 32, 255)
DRILL_STEELS = ((70, 72, 84, 255), (100, 102, 116, 255), (136, 140, 152, 255),
                (176, 180, 190, 255), (214, 218, 224, 255))
DRILL_ORANGES = ((120, 60, 20, 255), (200, 96, 28, 255), (240, 140, 40, 255),
                 (255, 196, 90, 255), (255, 214, 130, 255))
# Brocas dos braços na pose parada (coordenadas da fonte crua):
# (x esquerdo, x direito, y do colar, ponta x, ponta y).
ARM_DRILLS = [(16, 42, 80, 29, 119), (89, 111, 84, 100, 119)]
DRILL_COLLAR_H = 5
DRILL_STRIPE_W = 3
# Fases da rosca (px) para a broca girando.
SPIN_PHASES = (0, 2, 4)
# Quadro mais largo para a investida e a corrida (as brocas vão à frente).
WIDE_FRAME = 160
CHARGE_SCRAPE_BOX = (40, 112, 74, 128)
# Agachar para cavar: o corpo desce e as brocas entram no chão.
DIG_DEPTH = 10
DIG_DRILL_SINK = 16
# Afundar no chão (quadros) e sair dele.
SINK_STEPS = (0, 20, 44, 72, 104)
EMERGE_STEPS = (96, 56, 20, 0)
LEAP_ANGLE = -30
EMERGE_ANGLE = -50


def clear_arm_drills(im: Image.Image) -> Image.Image:
    """Apaga as brocas chapadas da fonte (cone + colar, 1 px de folga)."""
    out = im.copy()
    mask = Image.new('L', im.size, 0)
    md = ImageDraw.Draw(mask)
    for left, right, top, tip_x, tip_y in ARM_DRILLS:
        md.rectangle((left - 1, top - 1, right + 1, top + DRILL_COLLAR_H + 1), fill=255)
        md.polygon([(left - 1, top + DRILL_COLLAR_H), (right + 1, top + DRILL_COLLAR_H), (tip_x, tip_y + 1)], fill=255)
    out.paste((0, 0, 0, 0), (0, 0), mask)
    return out


def paint_drills(im: Image.Image, dy: int = 0, phase: int = 0, extend: int = 0) -> None:
    """Desenha as brocas dos braços com volume (luz à esquerda, sombra à
    direita), rosca laranja em espiral (`phase` anda a rosca: broca girando) e
    colar de aço com rebites. `dy` desce as brocas; o que passa do quadro some.
    `extend` > 0: as brocas descem num pistão de aço que sai do braço."""
    px = im.load()

    def put(x: int, y: int, c: tuple) -> None:
        if 0 <= x < im.width and 0 <= y < im.height:
            px[x, y] = c

    for left, right, top, tip_x, tip_y in ARM_DRILLS:
        top += dy
        tip_y += dy
        cone_top = top + DRILL_COLLAR_H
        for y in range(cone_top, tip_y + 1):
            t = (y - cone_top) / max(1, tip_y - cone_top)
            lx = left + (tip_x - left) * t
            rx = right + (tip_x - right) * t
            x0, x1 = round(lx), round(rx)
            for x in range(x0, x1 + 1):
                if x in (x0, x1) or y == tip_y:
                    put(x, y, DRILL_OUTLINE)
                    continue
                u = (x - lx) / max(1.0, rx - lx)
                shade = 3 if u < 0.3 else (2 if u < 0.6 else (1 if u < 0.85 else 0))
                if 0.18 < u < 0.3:
                    shade = 4
                band = ((y - dy - phase) + round(u * 4)) // DRILL_STRIPE_W
                put(x, y, (DRILL_ORANGES if band % 2 == 0 else DRILL_STEELS)[shade])
        rod_l, rod_r = left + 6, right - 6
        for y in range(top - extend, top):
            for x in range(rod_l, rod_r + 1):
                if x in (rod_l, rod_r):
                    put(x, y, DRILL_OUTLINE)
                else:
                    u = (x - rod_l) / max(1, rod_r - rod_l)
                    put(x, y, DRILL_STEELS[4 if u < 0.3 else (3 if u < 0.6 else 1)])
        for y in range(top, top + DRILL_COLLAR_H):
            for x in range(left - 1, right + 2):
                edge = y in (top, top + DRILL_COLLAR_H - 1) or x in (left - 1, right + 1)
                c = DRILL_OUTLINE if edge else (DRILL_STEELS[4] if y == top + 1 else
                                                (DRILL_STEELS[1] if y == top + DRILL_COLLAR_H - 2 else DRILL_STEELS[2]))
                put(x, y, c)
        for x in range(left + 2, right - 1, 5):
            put(x, top + 2, DRILL_ORANGES[2])


def body_frame(body: Image.Image, cut: int, depth: int, drill_dy: int, phase: int, extend: int = 0) -> Image.Image:
    out = lower_above(body, cut, depth) if depth else body.copy()
    paint_drills(out, drill_dy, phase, extend)
    return out


def sink(frame: Image.Image, dy: int) -> Image.Image:
    """Desce o quadro `dy` px; o que passa da última linha (o chão) some."""
    out = Image.new('RGBA', frame.size)
    out.alpha_composite(frame.crop((0, 0, frame.width, frame.height - dy)), (0, dy))
    return out


def rotated(pose: Image.Image, degrees: float) -> Image.Image:
    from build_giraffe_rifle import rotate_pixel_art
    pad = 32
    big = Image.new('RGBA', (pose.width + pad * 2, pose.height + pad * 2))
    big.alpha_composite(pose, (pad, pad))
    r = rotate_pixel_art(big, degrees)
    return r.crop(r.getbbox())


def build_rhino() -> None:
    body = clear_arm_drills(load('concept2_drills_raw.png'))
    first = body_frame(body, 0, 0, 0, 0)
    base_dx = round(FRAME / 2 - feet_center(align(first, 0)))

    def stand(depth: int, drill_dy: int, phase: int, cut: int = KNEE_Y, extend: int = 0) -> Image.Image:
        return align(body_frame(body, cut, depth, drill_dy, phase, extend), base_dx)

    idle = [stand(0, 0, 0), stand(1, 1, 0, HIP_Y)]
    crouch = [stand(d, d, 0) for d in CROUCH_DEPTHS]
    dig = [stand(DIG_DEPTH, DIG_DEPTH + DIG_DRILL_SINK, ph, extend=DIG_DRILL_SINK) for ph in SPIN_PHASES]
    strip(idle, OUT / 'rhino_idle.png', SCALE)
    strip(crouch, OUT / 'rhino_crouch.png', SCALE)
    strip(dig, OUT / 'rhino_drill.png', SCALE)
    strip([sink(dig[i % len(dig)], d) for i, d in enumerate(SINK_STEPS)], OUT / 'rhino_dig.png', SCALE)

    charge_raw = load('c2_charge_raw.png')
    charge = align(charge_raw, None, WIDE_FRAME)
    strip([shift_region(charge, CHARGE_SCRAPE_BOX, dx, 0) for dx in SCRAPE_STEPS], OUT / 'rhino_charge.png', SCALE)
    run_dx = round(WIDE_FRAME / 2 - feet_center(align(load('c2_run_00.png'), 0, WIDE_FRAME)))
    strip([align(load(f'c2_run_{i:02d}.png'), run_dx, WIDE_FRAME) for i in range(RUN_FRAMES)], OUT / 'rhino_run.png', SCALE)

    # Salto e saída do chão em quadro largo: girada, a investida passa de 128 px
    # à direita dos pés.
    leap = align(rotated(charge_raw.crop(charge_raw.getbbox()), LEAP_ANGLE), None, WIDE_FRAME)
    strip([leap], OUT / 'rhino_leap.png', SCALE)
    up = align(rotated(charge_raw.crop(charge_raw.getbbox()), EMERGE_ANGLE), None, WIDE_FRAME)
    strip([sink(up, d) for d in EMERGE_STEPS], OUT / 'rhino_emerge.png', SCALE)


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
    ('drill', 'rhino_drill', [0, 1, 2], 16.0, True),
    ('dig', 'rhino_dig', [0, 1, 2, 3, 4], 12.0, False),
    ('emerge', 'rhino_emerge', [0, 1, 2, 3], 16.0, False),
]

# Largura do quadro de cada faixa antes de ampliar (as que não estão aqui têm
# FRAME). No .tres tudo é multiplicado por SCALE.
FRAME_WIDTHS = {'rhino_charge': WIDE_FRAME, 'rhino_run': WIDE_FRAME,
                'rhino_leap': WIDE_FRAME, 'rhino_emerge': WIDE_FRAME}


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
        w = FRAME_WIDTHS.get(f, FRAME) * SCALE
        lines += [f'[sub_resource type="AtlasTexture" id="{f}_{k}"]',
                  f'atlas = ExtResource("{files.index(f) + 1}_{f}")',
                  f'region = Rect2({k * w}, 0, {w}, {FRAME * SCALE})', '']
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
