"""Monta a chefe Águia (robô-águia, fiel ao conceito 1 do dono).

Etapas:

  python tools/build_eagle_boss.py base
      Pose base (reference/bosses/eagle/gen/base.png, 192x192): a saída da
      PixelLab (pixflux com o conceito de init_image, base_raw_31_600.png) com a
      cabeça trocada pela do conceito reduzido (init_160.png), passada para a
      paleta: o pixflux deixou o bico pequeno e a cabeça de frente, e o dono
      quer o rosto do conceito. O quadro ganha folga em volta para as asas
      baterem sem sair dele. É o 1º quadro das animações da PixelLab.

  python tools/build_eagle_boss.py
      Monta as folhas do jogo em my-hero-son/assets/sprites/eagle/ a partir das
      fontes da PixelLab em reference/bosses/eagle/gen/, reduzidas por moda de
      área com contorno preservado (o mesmo método do Morcego), desenha por
      código a pena-lâmina e o fundo provisório da arena, e escreve o
      SpriteFrames (entities/bosses/eagle/eagle_frames.tres).

Fontes (animate-with-text-v3, 1º quadro = base.png):
  hover_00..07  bater de asas pairando (1º = último quadro)
  dive_01..04   asas subindo até o alto (a PixelLab não fechou as asas: o
                quadro final, asas erguidas em "V" e garras para baixo, é a
                pose do mergulho de garras, como a águia que ataca)
  beat_01..04   batida forte: das asas erguidas até a pose base, passando pelas
                asas abertas na horizontal

Poses montadas por código:
  hover_lean    o pairar inclinado LEAN_DEG para a frente e para trás (RotSprite)
  stuck         a pose do mergulho com as garras enterradas: tudo abaixo da
                linha do chão (STUCK_GROUND px abaixo da origem) é cortado

Origem da chefe: o tronco. Num quadro de 192 ela fica em PIVOT; no jogo, o
offset do Sprite é SPRITE_OFFSET (impresso no fim).
"""
import math
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / 'reference' / 'bosses' / 'eagle' / 'gen'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites' / 'eagle'
BG_OUT = ROOT / 'my-hero-son' / 'assets' / 'backgrounds'
FRAMES_TRES = ROOT / 'my-hero-son' / 'entities' / 'bosses' / 'eagle' / 'eagle_frames.tres'

sys.path.insert(0, str(GEN))
sys.path.insert(0, str(ROOT / 'tools'))
from gen_eagle import PALETTE  # noqa: E402
from build_giraffe_rifle import scale2x  # noqa: E402

# Quadro das fontes (base com folga).
FULL = 192
# Onde a saída de 160x160 da PixelLab fica no quadro de 192.
PAD = 16
# Retângulo da cabeça (no quadro de 160) que vem do conceito.
HEAD_BOX = (58, 6, 101, 45)

# Tamanho no jogo em relação às fontes: pairando ela fica com ~106x98 px.
SCALE = 0.7
# Offset do Sprite no tamanho cheio: a origem (tronco) fica no meio do quadro
# menos este offset.
SPRITE_OFFSET_FULL = (0, 10)
PIVOT = (FULL // 2 - SPRITE_OFFSET_FULL[0], FULL // 2 - SPRITE_OFFSET_FULL[1])
LEAN_DEG = 7.0
# Garras enterradas: no jogo, a linha do chão fica esta distância abaixo da
# origem (as garras passam ~7 px dela). Tem que bater com STUCK_GROUND no
# boss_eagle.gd.
STUCK_GROUND = 54
# Cabeça de referência (no 1º quadro do pairar já reduzido, x0, y0, x1, y1),
# o olho azul pintado nela e até onde procurar a cabeça nos outros quadros.
HEAD_PATCH_BOX = (57, 22, 77, 42)
EYE_PIXELS = {(65, 34): (150, 220, 255, 255), (66, 34): (60, 150, 230, 255)}
HEAD_SEARCH = 8

# Redução (ver build_bat_motion.py): fração da área em que o contorno escuro
# ganha a vez, o que conta como contorno (soma de R+G+B), peso dos destaques
# (bico laranja, olho e luzes azuis) e área opaca mínima.
OUTLINE_SHARE = 0.4
OUTLINE_MAX_SUM = 90
ACCENT_WEIGHT = 1.6
ALPHA_MIN_SHARE = 0.5

# Animações do SpriteFrames: nome -> (lista de (folha, quadro), fps, repete).
SHEETS = ['hover', 'hover_lean', 'wings_up', 'strike', 'stuck', 'beat']
ANIMS = {
    'hover': ([('hover', i) for i in range(8)], 10.0, True),
    'hover_lean_fwd': ([('hover_lean', i) for i in range(8)], 10.0, True),
    'hover_lean_back': ([('hover_lean', 8 + i) for i in range(8)], 10.0, True),
    'wings_up': ([('wings_up', i) for i in range(4)], 10.0, False),
    'wings_settle': ([('wings_up', 3 - i) for i in range(4)], 12.0, False),
    'strike': ([('strike', 0)], 5.0, False),
    'stuck': ([('stuck', 0), ('stuck', 1)], 8.0, True),
    'beat': ([('beat', i) for i in range(4)], 12.0, False),
    'gust': ([('wings_up', 1), ('wings_up', 3), ('beat', 0), ('beat', 1), ('beat', 2), ('beat', 3)],
             12.0, True),
}


def quantize(color: tuple) -> tuple:
    r, g, b = color[:3]
    best = min(PALETTE, key=lambda c: (c[0] - r) ** 2 + (c[1] - g) ** 2 + (c[2] - b) ** 2)
    return best + (255,)


def make_base() -> None:
    gen = Image.open(GEN / 'base_raw_31_600.png').convert('RGBA')
    concept = Image.open(GEN / 'init_160.png').convert('RGBA')
    out = gen.copy()
    src = concept.load()
    dst = out.load()
    x0, y0, x1, y1 = HEAD_BOX
    for y in range(y0, y1):
        for x in range(x0, x1):
            c = src[x, y]
            dst[x, y] = quantize(c) if c[3] > 127 else (0, 0, 0, 0)
    frame = Image.new('RGBA', (FULL, FULL))
    frame.alpha_composite(out, (PAD, PAD))
    frame.save(GEN / 'base.png')
    print('ok', (GEN / 'base.png').relative_to(ROOT))


def load(name: str) -> Image.Image:
    return Image.open(GEN / f'{name}.png').convert('RGBA')


def lean(image: Image.Image, degrees: float) -> Image.Image:
    """Inclina o quadro (positivo = topo para a direita) em volta do PIVOT."""
    big = scale2x(scale2x(scale2x(image)))
    big = big.rotate(-degrees, resample=Image.NEAREST, center=(PIVOT[0] * 8 + 4, PIVOT[1] * 8 + 4))
    out = Image.new('RGBA', image.size)
    src = big.load()
    dst = out.load()
    for y in range(image.height):
        for x in range(image.width):
            p = src[x * 8 + 4, y * 8 + 4]
            if p[3] > 127:
                dst[x, y] = p
    return out


def scaled_size(size: int) -> int:
    """Tamanho reduzido, sempre par (o Godot centraliza o quadro sem meio pixel)."""
    return 2 * math.ceil(size * SCALE / 2)


def sprite_offset() -> tuple[int, int]:
    return round(SPRITE_OFFSET_FULL[0] * SCALE), round(SPRITE_OFFSET_FULL[1] * SCALE)


def _spans(count: int, src_pivot: float, dst_pivot: float, src_size: int) -> list:
    out = []
    half = 0.5 / SCALE
    for i in range(count):
        center = src_pivot + (i + 0.5 - dst_pivot) / SCALE
        a, b = center - half, center + half
        cover = []
        for s in range(max(int(math.floor(a)), 0), min(int(math.ceil(b)), src_size)):
            w = min(b, s + 1) - max(a, s)
            if w > 0.0:
                cover.append((s, w))
        out.append(cover)
    return out


def downscale(frame: Image.Image) -> Image.Image:
    """Reduz um quadro por moda de área, mantendo a origem (tronco) no lugar."""
    src = np.array(frame.convert('RGBA')).astype(int)
    h, w = src.shape[:2]
    nw, nh = scaled_size(w), scaled_size(h)
    ox, oy = sprite_offset()
    cols = _spans(nw, w / 2 - SPRITE_OFFSET_FULL[0], nw / 2 - ox, w)
    rows = _spans(nh, h / 2 - SPRITE_OFFSET_FULL[1], nh / 2 - oy, h)
    opaque = src[..., 3] > 127
    rgb_sum = src[..., :3].sum(axis=2)
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    accent = ((r > 200) & (g > 90) & (g < 190) & (b < 90)) | ((b > 170) & (b - r > 70))
    full_area = (1.0 / SCALE) ** 2
    out = np.zeros((nh, nw, 4), np.uint8)
    for v, row in enumerate(rows):
        if not row or not opaque[row[0][0]:row[-1][0] + 1].any():
            continue
        for u, col in enumerate(cols):
            if not col:
                continue
            cover: dict = defaultdict(float)
            area = 0.0
            dark = 0.0
            for sy, wy in row:
                for sx, wx in col:
                    if not opaque[sy, sx]:
                        continue
                    weight = wx * wy
                    area += weight
                    if rgb_sum[sy, sx] < OUTLINE_MAX_SUM:
                        dark += weight
                    cover[tuple(src[sy, sx])] += weight * (ACCENT_WEIGHT if accent[sy, sx] else 1.0)
            if area < ALPHA_MIN_SHARE * full_area:
                continue
            if dark >= OUTLINE_SHARE * area:
                cover = {c: k for c, k in cover.items() if sum(c[:3]) < OUTLINE_MAX_SUM}
            out[v, u] = max(cover, key=cover.get)
    return Image.fromarray(out)


def head_patch(frame: Image.Image) -> Image.Image:
    """Cabeça do 1º quadro do pairar (já reduzido), com o olho azul do
    conceito pintado (a redução e as animações da PixelLab o apagavam)."""
    patch = frame.crop(HEAD_PATCH_BOX)
    x0, y0 = HEAD_PATCH_BOX[:2]
    for (x, y), color in EYE_PIXELS.items():
        patch.putpixel((x - x0, y - y0), color)
    return patch


def paste_head(frame: Image.Image, patch: Image.Image) -> Image.Image:
    """Acha onde está a cabeça no quadro (procura o encaixe mais parecido com
    a cabeça de referência, até HEAD_SEARCH px de cada lado) e cola a cabeça
    de referência ali: o rosto fica igual em todos os quadros (o da PixelLab
    perdia o olho e às vezes o bico)."""
    src = np.array(frame).astype(int)
    ref = np.array(patch).astype(int)
    mask = ref[..., 3] > 127
    x0, y0 = HEAD_PATCH_BOX[:2]
    ph, pw = ref.shape[:2]
    best, best_pos = None, (x0, y0)
    for dy in range(-HEAD_SEARCH, HEAD_SEARCH + 1):
        for dx in range(-HEAD_SEARCH, HEAD_SEARCH + 1):
            x, y = x0 + dx, y0 + dy
            window = src[y:y + ph, x:x + pw]
            diff = np.abs(window[..., :3] - ref[..., :3]).sum(axis=2)
            score = diff[mask & (window[..., 3] > 127)].sum() + 400 * (mask & (window[..., 3] <= 127)).sum()
            if best is None or score < best:
                best, best_pos = score, (x, y)
    out = frame.copy()
    region = out.crop((best_pos[0], best_pos[1], best_pos[0] + pw, best_pos[1] + ph))
    region.alpha_composite(patch)
    out.paste(region, best_pos)
    return out


def stuck_frames(strike: Image.Image) -> list[Image.Image]:
    """Garras enterradas (já no tamanho do jogo): corta abaixo da linha do chão.
    O 2º quadro sobe 1 px (ela puxando as garras)."""
    nh = strike.height
    ground = nh // 2 - sprite_offset()[1] + STUCK_GROUND
    frames = []
    for lift in (0, 1):
        moved = Image.new('RGBA', strike.size)
        moved.alpha_composite(strike, (0, -lift))
        arr = np.array(moved)
        arr[ground:] = 0
        frames.append(Image.fromarray(arr))
    return frames


def save_strip(images: list[Image.Image], name: str) -> None:
    w, h = images[0].size
    strip = Image.new('RGBA', (w * len(images), h))
    for i, image in enumerate(images):
        strip.alpha_composite(image, (i * w, 0))
    path = OUT / f'eagle_{name}.png'
    strip.save(path)
    print('ok', path.relative_to(ROOT), len(images), 'quadros', f'{w}x{h}')


def build_sheets() -> dict[str, tuple[int, int]]:
    hover = [load(f'hover_{i:02d}') for i in range(8)]
    wings_up = [load(f'dive_{i:02d}') for i in range(1, 5)]
    beat = [load(f'beat_{i:02d}') for i in range(1, 5)]
    full = {
        'hover': hover,
        'hover_lean': [lean(f, LEAN_DEG) for f in hover] + [lean(f, -LEAN_DEG) for f in hover],
        'wings_up': wings_up,
        'strike': [wings_up[-1]],
        'beat': beat,
    }
    small = {name: [downscale(f) for f in frames] for name, frames in full.items()}
    head = head_patch(small['hover'][0])
    small = {name: [paste_head(f, head) for f in frames] for name, frames in small.items()}
    small['stuck'] = stuck_frames(small['strike'][0])
    sizes = {}
    for name in SHEETS:
        save_strip(small[name], name)
        sizes[name] = small[name][0].size
    return sizes


def draw_feather() -> None:
    """Pena-lâmina (16x6, ponta para a direita): pena grafite com borda dourada
    e o fio de corte claro. 2º quadro aceso (aviso/brilho)."""
    outline, dark, mid, gold, edge = (22, 22, 32), (68, 70, 84), (98, 100, 114), (236, 186, 96), (252, 250, 244)
    strip = Image.new('RGBA', (32, 6))
    for i, (body, blade) in enumerate(((mid, edge), (gold, (255, 255, 255)))):
        d = ImageDraw.Draw(strip)
        ox = i * 16
        d.polygon([(ox + 0, 3), (ox + 4, 0), (ox + 13, 1), (ox + 15, 3), (ox + 13, 4), (ox + 4, 5)], fill=outline)
        d.line([(ox + 3, 2), (ox + 13, 2)], fill=body)
        d.line([(ox + 3, 3), (ox + 14, 3)], fill=blade)
        d.line([(ox + 4, 4), (ox + 12, 4)], fill=dark)
        d.point([(ox + 1, 3), (ox + 2, 2), (ox + 2, 4)], fill=gold)
    path = OUT / 'eagle_feather.png'
    strip.save(path)
    print('ok', path.relative_to(ROOT))


def draw_sky() -> None:
    """Fundo provisório da arena (base aérea à noite), 640x360: céu em degradê,
    estrelas, lua, silhuetas de hangares, torre de controle e um dirigível."""
    w, h = 640, 360
    img = Image.new('RGBA', (w, h))
    top, bottom = np.array([14, 16, 38]), np.array([46, 44, 78])
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        c = tuple(int(v) for v in top + (bottom - top) * t) + (255,)
        for x in range(w):
            px[x, y] = c
    rng = np.random.default_rng(7)
    for _ in range(90):
        x, y = int(rng.integers(0, w)), int(rng.integers(0, 200))
        b = int(rng.integers(120, 230))
        px[x, y] = (b, b, min(255, b + 20), 255)
    d = ImageDraw.Draw(img)
    d.ellipse((508, 34, 538, 64), fill=(214, 220, 236, 255))
    d.ellipse((516, 38, 544, 62), fill=tuple((top + (bottom - top) * 0.13).astype(int).tolist()) + (255,))
    far, near = (30, 30, 54, 255), (22, 22, 40, 255)
    # dirigível ao longe
    d.ellipse((90, 70, 190, 98), fill=far)
    d.rectangle((126, 96, 150, 102), fill=far)
    d.polygon([(182, 84), (198, 74), (198, 94)], fill=far)
    for lx in (110, 140, 170):
        d.point((lx, 84), fill=(240, 80, 70, 255))
    # hangares (arcos) e torre de controle
    for x0, x1, top_y in ((0, 150, 250), (130, 330, 262), (420, 640, 244)):
        d.rectangle((x0, top_y + 20, x1, h), fill=far)
        d.ellipse((x0, top_y, x1, top_y + 50), fill=far)
    # torre de controle baixa, em cima de um hangar (não pode parecer coluna da arena)
    d.rectangle((230, 236, 242, h), fill=far)
    d.polygon([(224, 236), (248, 236), (244, 226), (228, 226)], fill=far)
    d.rectangle((228, 229, 244, 233), fill=(70, 96, 120, 255))
    d.line([(236, 216), (236, 226)], fill=far)
    d.point((236, 215), fill=(255, 70, 60, 255))
    for x in range(8, w, 24):
        d.point((x, 300), fill=(255, 200, 90, 255))
    path = BG_OUT / 'eagle_arena_sky.png'
    img.save(path)
    print('ok', path.relative_to(ROOT))


def write_tres(sizes: dict[str, tuple[int, int]]) -> None:
    lines = ['[gd_resource type="SpriteFrames" format=3]', '']
    ids = {}
    for i, name in enumerate(SHEETS, start=1):
        ids[name] = f'{i}_{name}'
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/eagle/eagle_{name}.png" '
                     f'id="{ids[name]}"]')
    lines.append('')
    used = sorted({ref for frames, _, _ in ANIMS.values() for ref in frames},
                  key=lambda r: (SHEETS.index(r[0]), r[1]))
    for sheet, index in used:
        w, h = sizes[sheet]
        lines += [f'[sub_resource type="AtlasTexture" id="Atlas_{sheet}_{index}"]',
                  f'atlas = ExtResource("{ids[sheet]}")',
                  f'region = Rect2({index * w}, 0, {w}, {h})', '']
    lines.append('[resource]')
    anims = []
    for name, (frames, fps, loop) in ANIMS.items():
        items = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("Atlas_%s_%d")\n}' % ref for ref in frames)
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'
                     % (items, 'true' if loop else 'false', name, fps))
    lines.append('animations = [' + ', '.join(anims) + ']')
    FRAMES_TRES.parent.mkdir(parents=True, exist_ok=True)
    FRAMES_TRES.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print('ok', FRAMES_TRES.relative_to(ROOT))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sizes = build_sheets()
    draw_feather()
    draw_sky()
    write_tres(sizes)
    print('offset do Sprite na cena (boss_eagle.tscn):', sprite_offset())


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'base':
        make_base()
    else:
        main()
