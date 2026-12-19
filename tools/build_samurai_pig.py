"""Monta as animações do chefe Porco samurai (visão de lado) a partir das saídas da PixelLab.

Fontes (fora do projeto): reference/bosses/samurai_pig/gen/
  - side_base.png: pose de lado aprovada (128x128, pés na linha 117).
  - anim/walk_side_0..8: andar (0 = 8 = side_base; usamos 0..7 em loop).
  - anim/t_<nome>_0..8: animações do animate-with-text-v3 (run, iai, cut1, cut2,
    cut3b, jump, dive, throw, catch, spin), 0 = 1º quadro, 8 = último.
  - anim/k_<nome>_21: poses-chave do edit-image-pixen (k_hurt, k_iai_end...).
  - anim/cut_down_*: reserva (usamos 2 quadros para erguer a katana).

Saídas (my-hero-son/assets/sprites/samurai_pig/):
  - samurai_pig_<anim>.png: uma faixa horizontal por animação, quadros de
    160x128, pés na última linha (127) e o meio do corpo em x = 80. A PixelLab
    não move o personagem no quadro, então todas as fontes usam o mesmo
    deslocamento (+29, +10); nas poses com os pés no chão, a linha dos pés de
    cada quadro é medida e encostada na linha 127 (ela varia 1-2 px).
  - samurai_pig_katana.png: a katana sozinha (lâmina recortada do side_base +
    cabo desenhado por código), apontando para a direita.
  - samurai_pig_katana_spin.png: 16 quadros da katana girando em volta do cabo
    (RotSprite: Scale2x 8x + giro + redução, passos de 22,5°) com rastro vermelho.
  - entities/bosses/police_duo/samurai_pig_frames.tres: SpriteFrames com tudo.

Limpeza: tira o "pó" ciano que a PixelLab desenha, os pedacinhos soltos
(< 30 px) e, no arremesso/pega, os riscos brancos da katana voando (ela é um nó
à parte no jogo).

Uso: python tools/build_samurai_pig.py [--sheet]
  --sheet: grava reference/bosses/samurai_pig/gen/preview_sheet.png e GIFs de
           cada animação na pasta passada em --gifs (opcional).
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / 'reference' / 'bosses' / 'samurai_pig' / 'gen'
ANIM = GEN / 'anim'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites' / 'samurai_pig'
TRES = ROOT / 'my-hero-son' / 'entities' / 'bosses' / 'police_duo' / 'samurai_pig_frames.tres'
RES_DIR = 'res://assets/sprites/samurai_pig/'

FRAME_W, FRAME_H = 160, 128
# Deslocamento das fontes 128x128 para o quadro: pés (linha 117) -> 127 e o
# meio dos pés do side_base (x ~ 51) -> 80.
SHIFT = (29, 10)
SRC_FEET_Y = 117
# Colunas do corpo na fonte (fora delas fica a ponta da katana, que pode
# descer até o chão e enganar a medida dos pés).
BODY_COLS = (8, 96)
# Linha do quadril na fonte (acima dela o corpo respira).
HIP_Y = 80
# Linha dos joelhos (acima dela o corpo desce na guarda).
KNEE_Y = 100
MIN_BLOB = 30
SPIN_STEPS = 16

PALETTE_RED = ((255, 96, 90), (226, 40, 44), (170, 26, 34), (110, 16, 24))
OUTLINE = (18, 18, 24)


# ---------------------------------------------------------------- fontes

def load(name: str) -> Image.Image:
    path = GEN / name if (GEN / name).exists() else ANIM / name
    return Image.open(path).convert('RGBA')


def clean(im: Image.Image, erase_right_blobs: bool = False) -> Image.Image:
    """Alfa 0/255, sem pó ciano nem pedaços soltos."""
    a = np.array(im).astype(int)
    mask = a[:, :, 3] > 127
    cyan = (a[:, :, 2] - a[:, :, 0] > 25) & (a[:, :, 1] - a[:, :, 0] > 15)
    mask &= ~cyan
    lab, count = ndimage.label(mask, structure=np.ones((3, 3)))
    if count:
        sizes = ndimage.sum(mask, lab, range(1, count + 1))
        biggest = int(np.argmax(sizes)) + 1
        boxes = ndimage.find_objects(lab)
        for i, size in enumerate(sizes, start=1):
            if i == biggest:
                continue
            ys, xs = boxes[i - 1]
            # Riscos da katana voando: soltos, à direita do punho, acima da cintura.
            arc = erase_right_blobs and xs.start >= 92 and ys.stop <= 76
            if size < MIN_BLOB or arc:
                mask[lab == i] = False
    a[:, :, 3] = np.where(mask, 255, 0)
    a[~mask] = 0
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def feet_row(im: Image.Image) -> int:
    a = np.array(im)[:, BODY_COLS[0]:BODY_COLS[1], 3] > 0
    return int(np.where(a.any(1))[0].max())


def place(src: Image.Image, ground: bool = True) -> Image.Image:
    """Põe a fonte 128x128 no quadro 160x128 (pés na linha 127 se `ground`)."""
    dy = SHIFT[1] + (SRC_FEET_Y - feet_row(src) if ground else 0)
    out = Image.new('RGBA', (FRAME_W, FRAME_H))
    out.alpha_composite(src, (SHIFT[0], dy)) if dy >= 0 else out.alpha_composite(src.crop((0, -dy, 128, 128)), (SHIFT[0], 0))
    return out


def lower_above(im: Image.Image, cut_y: int, depth: int) -> Image.Image:
    """Desce `depth` px tudo acima de `cut_y` (cobre o topo do que está abaixo)."""
    out = Image.new('RGBA', im.size)
    out.alpha_composite(im.crop((0, cut_y, im.width, im.height)), (0, cut_y))
    out.alpha_composite(im.crop((0, 0, im.width, cut_y)), (0, depth))
    return out


def erase_smear(im: Image.Image) -> Image.Image:
    """Apaga o risco branco da katana voando colado ao punho (cinza-claro neutro
    à direita do punho; o punho é rosa e fica)."""
    a = np.array(im).astype(int)
    rgb = a[:, :, :3]
    light = (rgb.min(2) >= 150) & (rgb.max(2) - rgb.min(2) <= 40)
    zone = np.zeros(light.shape, bool)
    zone[28:72, 101:] = True
    a[light & zone] = 0
    # O contorno do risco sai junto: à frente do punho, logo acima do braço
    # e logo abaixo do punho (o braço fica nas linhas 58-66, o punho até x 102).
    a[28:72, 103:] = 0
    a[40:58, 86:] = 0
    a[67:74, 88:] = 0
    return clean(Image.fromarray(a.astype(np.uint8), 'RGBA'), True)


def seq(prefix: str, idx, ground: bool = True, smear=()) -> list:
    """Quadros `idx` de uma animação; nos de `smear` tira os riscos da katana voando."""
    out = []
    for i in idx:
        im = clean(load(f'{prefix}_{i}.png'))
        if i in smear:
            im = erase_smear(im)
        out.append(place(im, ground))
    return out


# ---------------------------------------------------------------- katana

def scale2x(im: Image.Image) -> Image.Image:
    w, h = im.size
    src = im.load()
    out = Image.new('RGBA', (w * 2, h * 2))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            p = src[x, y]
            a = src[x, y - 1] if y > 0 else p
            b = src[x + 1, y] if x < w - 1 else p
            c = src[x - 1, y] if x > 0 else p
            d = src[x, y + 1] if y < h - 1 else p
            dst[2 * x, 2 * y] = a if (c == a and c != d and a != b) else p
            dst[2 * x + 1, 2 * y] = b if (a == b and a != c and b != d) else p
            dst[2 * x, 2 * y + 1] = c if (d == c and d != b and c != a) else p
            dst[2 * x + 1, 2 * y + 1] = d if (b == d and b != a and d != c) else p
    return out


def rotate_pixel_art(piece: Image.Image, degrees: float) -> Image.Image:
    """RotSprite: Scale2x 8x, gira em volta do centro (horário na tela) e reduz."""
    big = scale2x(scale2x(scale2x(piece))).rotate(-degrees, resample=Image.NEAREST)
    out = Image.new('RGBA', piece.size)
    for y in range(piece.height):
        for x in range(piece.width):
            p = big.getpixel((x * 8 + 4, y * 8 + 4))
            out.putpixel((x, y), p if p[3] > 127 else (0, 0, 0, 0))
    return out


def build_katana() -> tuple:
    """Lâmina do side_base (da guarda até a ponta) + cabo por código.

    Devolve (imagem, ponto da mão no meio do cabo)."""
    base = clean(load('side_base.png'))
    blade = base.crop((77, 54, 128, 74))
    a = np.array(blade)
    cols = np.where(a[:, :, 3].any(0))[0]
    rows = np.where(a[:, :, 3].any(1))[0]
    blade = blade.crop((cols.min(), rows.min(), cols.max() + 1, rows.max() + 1))
    a = np.array(blade)
    # Linha do meio da lâmina junto à guarda.
    guard_rows = np.where(a[:, 0:3, 3].any(1))[0]
    mid = int(round(guard_rows.mean()))
    grip_len = 16
    kat = Image.new('RGBA', (blade.width + grip_len + 1, blade.height))
    kat.alpha_composite(blade, (grip_len + 1, 0))
    px = kat.load()
    dark, red, steel = (40, 40, 48, 255), PALETTE_RED[2] + (255,), (140, 140, 152, 255)
    for x in range(0, grip_len + 1):
        for dy in (-2, -1, 0, 1, 2):
            y = mid + dy
            if not 0 <= y < kat.height:
                continue
            if abs(dy) == 2:
                px[x, y] = OUTLINE + (255,)
            elif x <= 1:
                px[x, y] = steel  # pomo
            else:
                px[x, y] = red if (x + dy) % 4 == 0 else dark
    for dy in (-1, 0, 1):
        px[0, mid + dy] = OUTLINE + (255,)
    return kat, (grip_len // 2, mid)


def build_katana_spin(kat: Image.Image, hand: tuple) -> tuple:
    """Faixa de quadros da katana girando em volta da mão, com rastro vermelho."""
    reach = math.ceil(max(math.hypot(x - hand[0], y - hand[1])
                          for y in range(kat.height) for x in range(kat.width)
                          if kat.getpixel((x, y))[3]))
    size = 2 * reach + 6
    c = size // 2
    centered = Image.new('RGBA', (size, size))
    centered.alpha_composite(kat, (c - hand[0], c - hand[1]))
    frames = []
    trail_span = 2.5 * 22.5
    for k in range(SPIN_STEPS):
        ang = k * 22.5
        blade = rotate_pixel_art(centered, ang)
        trail = Image.new('RGBA', (size, size))
        tp = trail.load()
        for y in range(size):
            for x in range(size):
                dx, dy = x + 0.5 - c, y + 0.5 - c
                r = math.hypot(dx, dy)
                if r > reach - 1 or r < reach * 0.55:
                    continue
                behind = (ang - math.degrees(math.atan2(dy, dx))) % 360
                if behind > trail_span:
                    continue
                age = behind / trail_span
                # O rastro fica mais fino com a idade (só a ponta deixa marca no fim).
                if r < reach * (0.55 + 0.4 * age):
                    continue
                tone = 0 if age < 0.3 else 1 if age < 0.65 else 2
                if r > reach - 3 and tone > 0:
                    tone -= 1
                tp[x, y] = PALETTE_RED[tone] + (255,)
        trail.alpha_composite(blade)
        frames.append(trail)
    return frames, (c, c)


# ---------------------------------------------------------------- animações

def build_animations() -> dict:
    base = clean(load('side_base.png'))
    anims = {}
    breathe = lower_above(base, HIP_Y, 1)
    anims['idle'] = ([place(base), place(breathe)], 3.0, True)
    anims['walk'] = (seq('walk_side', range(8)), 10.0, True)
    guard = lower_above(base, KNEE_Y, 2)
    anims['guard'] = ([place(guard), place(lower_above(guard, HIP_Y, 1))], 3.0, True)
    anims['run'] = (seq('t_run', range(8), ground=False), 14.0, True)
    anims['iai_ready'] = (seq('t_iai', range(0, 3)), 8.0, False)
    anims['iai_dash'] = (seq('t_iai', range(3, 9)), 18.0, False)
    raise_pre = seq('cut_down', (1, 2))
    anims['cut_1'] = (raise_pre + seq('t_cut1', range(9)), 18.0, False)
    anims['cut_2'] = (seq('t_cut2', range(9)), 18.0, False)
    # Estocada: puxa a katana para trás e estoca com passo longo (0 = side_base, 8 = k_iai_end).
    anims['cut_3'] = (seq('t_cut3b', range(9)), 16.0, False)
    anims['overhead_raise'] = (seq('cut_down', (0, 1, 2)) + seq('t_cut1', (0,)), 8.0, False)
    slam = seq('t_cut1', range(2, 9))
    # Impacto: o corpo afunda 2 px no quadro em que a katana crava.
    slam.append(place(lower_above(clean(load('t_cut1_8.png')), KNEE_Y, 2)))
    slam.append(slam[-2])
    anims['overhead_slam'] = (slam, 16.0, False)
    anims['spin'] = (seq('t_spin', range(8)), 16.0, True)
    # throw: o quadro 5 tinha uma mancha branca na barriga; catch: o 7 tinha duas
    # lâminas em leque. Os dois repetem o quadro vizinho.
    anims['throw'] = (seq('t_throw', (0, 1, 2, 3, 4, 4, 6, 7, 8), smear=range(5, 9)), 14.0, False)
    anims['catch'] = (seq('t_catch', (0, 1, 2, 3, 4, 5, 6, 6, 8), smear=range(0, 4)), 14.0, False)
    jump = seq('t_jump', range(9), ground=False)
    anims['jump'] = (jump, 16.0, False)
    anims['fall'] = ([jump[-1]], 1.0, False)
    anims['dive'] = (seq('t_dive', range(9), ground=False), 14.0, False)
    hurt = place(clean(load('k_hurt_21.png')))
    anims['hurt'] = ([hurt, place(lower_above(clean(load('k_hurt_21.png')), HIP_Y, 1))], 10.0, False)
    return anims


def strip(frames: list) -> Image.Image:
    out = Image.new('RGBA', (frames[0].width * len(frames), frames[0].height))
    for i, f in enumerate(frames):
        out.paste(f, (i * f.width, 0))
    return out


# Fases de apoio de cada ciclo (quadro em que o pé pousa, último quadro em que
# ainda está no chão), conferidas nas fontes.
CONTACTS = {'walk_side': ((0, 3), (4, 7)), 't_run': ((1, 3), (4, 7))}


def measure_stride(prefix: str) -> float:
    """Passada: quanto o pé apoiado anda para trás por quadro.

    Em cada fase de apoio segue a ponta do pé (fim do trecho opaco 3 linhas
    acima da sola, nas colunas do corpo) do pouso até a saída e divide o
    caminho pelos quadros. Média das fases."""
    def toes(i: int) -> list:
        a = np.array(clean(load(f'{prefix}_{i}.png')))[:, BODY_COLS[0]:BODY_COLS[1], 3] > 0
        y = int(np.where(a.any(1))[0].max()) - 3
        row = list(a[y]) + [False]
        ends = [x + BODY_COLS[0] for x in range(len(row) - 1) if row[x] and not row[x + 1]]
        return ends
    travel, frames = 0.0, 0
    for first, last in CONTACTS[prefix]:
        toe = max(toes(first))
        start = toe
        for i in range(first + 1, last + 1):
            toe = min(toes(i), key=lambda t: abs(t - (toe - 10)))
        travel += start - toe
        frames += last - first
    return travel / frames


def write_tres(anims: dict) -> None:
    names = list(anims)
    lines = [f'[gd_resource type="SpriteFrames" load_steps={len(names) * 0 + 1 + len(names) + sum(len(anims[n][0]) for n in names)} format=3]', '']
    for i, n in enumerate(names, start=1):
        lines.append(f'[ext_resource type="Texture2D" path="{RES_DIR}samurai_pig_{n}.png" id="{i}_{n}"]')
    lines.append('')
    sub = {}
    for i, n in enumerate(names, start=1):
        for k in range(len(anims[n][0])):
            sid = f'{n}_{k}'
            sub[(n, k)] = sid
            lines += [f'[sub_resource type="AtlasTexture" id="{sid}"]',
                      f'atlas = ExtResource("{i}_{n}")',
                      f'region = Rect2({k * FRAME_W}, 0, {FRAME_W}, {FRAME_H})', '']
    lines.append('[resource]')
    parts = []
    for n in names:
        frames, fps, loop = anims[n]
        fr = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sub[(n, k)] for k in range(len(frames)))
        parts.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'
                     % (fr, 'true' if loop else 'false', n, fps))
    lines.append('animations = [' + ', '.join(parts) + ']')
    TRES.write_text('\n'.join(lines) + '\n')
    # load_steps é opcional no Godot 4; tiramos para não errar a conta.
    text = TRES.read_text()
    first, rest = text.split('\n', 1)
    TRES.write_text('[gd_resource type="SpriteFrames" format=3]\n' + rest)


def save_preview(anims: dict, gif_dir: Path = None) -> None:
    bg = (70, 82, 96, 255)
    rows = []
    for n, (frames, fps, _) in anims.items():
        row = Image.new('RGBA', (FRAME_W * 11, FRAME_H), bg)
        for k, f in enumerate(frames[:11]):
            row.alpha_composite(f, (k * FRAME_W, 0))
        # Linha do chão e da origem, para conferir pés fixos.
        for x in range(row.width):
            if row.getpixel((x, FRAME_H - 1)) == bg:
                row.putpixel((x, FRAME_H - 1), (255, 255, 0, 255))
        for k in range(min(11, len(frames))):
            for y in range(FRAME_H - 6, FRAME_H):
                row.putpixel((k * FRAME_W + 80, y), (0, 255, 255, 255))
        rows.append(row)
    sheet = Image.new('RGBA', (FRAME_W * 11, FRAME_H * len(rows)))
    for i, r in enumerate(rows):
        sheet.paste(r, (0, i * FRAME_H))
    sheet.save(GEN / 'preview_sheet.png')
    if gif_dir:
        gif_dir.mkdir(parents=True, exist_ok=True)
        for n, (frames, fps, _) in anims.items():
            imgs = []
            for f in frames:
                im = Image.new('RGBA', f.size, bg)
                im.alpha_composite(f)
                for x in range(FRAME_W):
                    im.putpixel((x, FRAME_H - 1), (255, 255, 0, 255)) if not f.getpixel((x, FRAME_H - 1))[3] else None
                imgs.append(im.convert('RGB').resize((FRAME_W * 3, FRAME_H * 3), Image.NEAREST))
            imgs[0].save(gif_dir / f'{n}.gif', save_all=True, append_images=imgs[1:],
                         duration=int(1000 / fps), loop=0)


def hand_positions() -> dict:
    """Mão da katana (relativa à origem nos pés) nas poses que soltam/giram a lâmina.

    Medido nas fontes: punho fechado no k_spin_hold (97, 62) e no fim do
    arremesso t_throw_8 (98, 61)."""
    def rel(p):
        return (p[0] + SHIFT[0] - FRAME_W // 2, p[1] + SHIFT[1] - FRAME_H)
    return {'spin': rel((97, 62)), 'throw': rel((98, 61)), 'catch': rel((98, 61)),
            'idle/guard (cabo)': rel((75, 64))}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    anims = build_animations()
    for n, (frames, _, _) in anims.items():
        strip(frames).save(OUT / f'samurai_pig_{n}.png')
    write_tres(anims)
    kat, hand = build_katana()
    kat.save(OUT / 'samurai_pig_katana.png')
    spin, pivot = build_katana_spin(kat, hand)
    strip(spin).save(OUT / 'samurai_pig_katana_spin.png')
    print('animações:', ', '.join(f'{n} ({len(f)} q, {fps:g} fps{", loop" if lp else ""})' for n, (f, fps, lp) in anims.items()))
    print(f'quadro {FRAME_W}x{FRAME_H}; Sprite centrado em (0, {-FRAME_H // 2}) põe os pés na origem')
    print(f'walk_stride_per_frame = {measure_stride("walk_side"):.1f}')
    print(f'run_stride_per_frame = {measure_stride("t_run"):.1f}')
    print(f'katana: {kat.size}, mão (meio do cabo) em {hand}; katana_spin: {SPIN_STEPS} quadros {spin[0].size}, pivô {pivot}')
    for k, v in hand_positions().items():
        print(f'mão {k}: {v}')
    if '--sheet' in sys.argv:
        gif = None
        if '--gifs' in sys.argv:
            gif = Path(sys.argv[sys.argv.index('--gifs') + 1])
        save_preview(anims, gif)


if __name__ == '__main__':
    main()
