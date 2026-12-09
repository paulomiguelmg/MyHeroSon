"""Monta as animações da chefe Morcego e encolhe a arte para o tamanho do jogo.

Duas etapas:

1. Tamanho cheio (o tamanho em que a PixelLab gerou, quadros de 176 px de
   largura), em reference/bosses/bat/full/:
     bat_hover.png         6 quadros 176x192 (o 7º da fonte repete o 1º)
     bat_hover_lean.png    os mesmos 6 inclinados LEAN_DEG para a frente e depois
                           6 para trás (12 quadros). Giro com o truque do
                           RotSprite (Scale2x 8x + giro + redução), em volta da
                           origem no tronco.
     bat_scream_windup.png 6 quadros 176x192 (do 2º da fonte até a pose do grito)
     bat_scream.png        grito (asas bem abertas), 176x192
     bat_takeoff.png       9 quadros 176x326: a fonte fica no alto do quadro, assim
                           a origem do chefe cai no tronco da pose agachada, como
                           na `bat_landed`.
   As folhas bat_dive, bat_landed e bat_arrive já estão prontas nessa pasta
   (foram alinhadas à mão quando a arte foi feita) e só passam pela etapa 2.
   Fontes cruas: reference/bosses/bat/gen/*_raw.png.

2. Redução (SCALE) de todas as folhas da pasta full/ para
   my-hero-son/assets/sprites/bat/, e reescrita das regiões dos quadros no
   SpriteFrames (entities/bosses/bat/bat_frames.tres).
   Método escolhido (comparado com vizinho mais próximo e com Scale2x 8x +
   amostragem): **moda por área com contorno preservado**. Cada pixel novo
   cobre uma área da arte original; ganha a cor que mais ocupa essa área
   (nada de cor nova misturada), fica transparente se menos de metade da área
   é opaca, o contorno escuro ganha a vez quando ocupa OUTLINE_SHARE da área (o
   contorno não some) e o brilho rosa pesa ACCENT_WEIGHT vezes (olhos e núcleo
   não somem). Foi o que deixou menos pixel solto e o contorno mais inteiro.

   A origem do chefe (tronco) fica no mesmo ponto do desenho em todas as
   folhas: num quadro de LxA ela está em (L/2 - ox, A/2 - oy), onde (ox, oy) é
   o offset do Sprite na cena (SPRITE_OFFSET no tamanho cheio; o novo offset,
   impresso no fim, vai em boss_bat.tscn).

Para mudar o tamanho dela: ajuste SCALE, rode o script e atualize na cena o
offset do Sprite e as medidas que dependem do tamanho (ver boss_bat.gd).

Uso: python tools/build_bat_motion.py
"""
import math
import re
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image

from build_giraffe_rifle import scale2x

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / 'reference' / 'bosses' / 'bat' / 'gen'
FULL = ROOT / 'reference' / 'bosses' / 'bat' / 'full'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites' / 'bat'
FRAMES_TRES = ROOT / 'my-hero-son' / 'entities' / 'bosses' / 'bat' / 'bat_frames.tres'

# Tamanho no jogo em relação à arte cheia (0,625 = 5/8).
SCALE = 0.625

W, H = 176, 192
# Offset do Sprite (cena) no tamanho cheio: a origem do chefe fica no meio do
# quadro menos este offset.
SPRITE_OFFSET = (1, 24)
# Origem do chefe (tronco) num quadro de 176x192.
PIVOT = (W // 2 - SPRITE_OFFSET[0], H // 2 - SPRITE_OFFSET[1])
LEAN_DEG = 7.0
HOVER_FRAMES = 6
# Altura do quadro da decolagem: a origem da pose agachada fica na linha 139 da
# fonte; com o quadro centralizado e o offset de 24, 139 = TAKEOFF_H / 2 - 24.
TAKEOFF_H = 326

# Redução: fração da área em que o contorno escuro ganha a vez, o que conta
# como contorno (soma de R+G+B) e o peso do brilho rosa.
OUTLINE_SHARE = 0.4
OUTLINE_MAX_SUM = 90
ACCENT_WEIGHT = 1.5
ALPHA_MIN_SHARE = 0.5


def frames(name: str) -> list[Image.Image]:
    strip = Image.open(GEN / name).convert('RGBA')
    return [strip.crop((i * W, 0, i * W + W, H)) for i in range(strip.width // W)]


def save_strip(images: list[Image.Image], path: Path) -> None:
    w, h = images[0].size
    strip = Image.new('RGBA', (w * len(images), h))
    for i, image in enumerate(images):
        strip.alpha_composite(image, (i * w, 0))
    strip.save(path)
    print('ok', path.relative_to(ROOT), len(images), 'quadros', f'{w}x{h}')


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


def build_full() -> None:
    """Etapa 1: folhas no tamanho cheio (reference/bosses/bat/full/)."""
    hover = frames('hover_flap_raw.png')[:HOVER_FRAMES]
    save_strip(hover, FULL / 'bat_hover.png')
    save_strip([lean(f, LEAN_DEG) for f in hover] + [lean(f, -LEAN_DEG) for f in hover],
               FULL / 'bat_hover_lean.png')
    save_strip(frames('scream_windup_raw.png')[1:], FULL / 'bat_scream_windup.png')
    save_strip(frames('scream_raw.png')[:1], FULL / 'bat_scream.png')
    tall = []
    for f in frames('takeoff_raw.png'):
        frame = Image.new('RGBA', (W, TAKEOFF_H))
        frame.paste(f, (0, 0), f)
        tall.append(frame)
    save_strip(tall, FULL / 'bat_takeoff.png')


def scaled_offset() -> tuple[int, int]:
    return round(SPRITE_OFFSET[0] * SCALE), round(SPRITE_OFFSET[1] * SCALE)


def scaled_size(size: int) -> int:
    """Tamanho reduzido, sempre par (o Godot centraliza o quadro sem meio pixel)."""
    return 2 * math.ceil(size * SCALE / 2)


def _spans(count: int, src_pivot: float, dst_pivot: float, src_size: int) -> list[list[tuple[int, float]]]:
    """Para cada pixel novo de uma linha/coluna, os pixels da arte cheia que
    ele cobre e quanto de cada um (largura 1/SCALE, centrada na origem)."""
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
    """Reduz um quadro por moda de área, mantendo a origem do chefe no lugar."""
    src = np.array(frame.convert('RGBA')).astype(int)
    h, w = src.shape[:2]
    nw, nh = scaled_size(w), scaled_size(h)
    ox, oy = scaled_offset()
    cols = _spans(nw, w / 2 - SPRITE_OFFSET[0], nw / 2 - ox, w)
    rows = _spans(nh, h / 2 - SPRITE_OFFSET[1], nh / 2 - oy, h)
    opaque = src[..., 3] > 127
    rgb_sum = src[..., :3].sum(axis=2)
    accent = (src[..., 0] > 150) & (src[..., 0] - src[..., 1] > 80)
    full_area = (1.0 / SCALE) ** 2
    out = np.zeros((nh, nw, 4), np.uint8)
    for v, row in enumerate(rows):
        if not row or not opaque[row[0][0]:row[-1][0] + 1].any():
            continue
        for u, col in enumerate(cols):
            if not col:
                continue
            cover: dict[tuple, float] = defaultdict(float)
            area = 0.0
            dark = 0.0
            for sy, wy in row:
                for sx, wx in col:
                    if not opaque[sy, sx]:
                        continue
                    weight = wx * wy
                    area += weight
                    color = tuple(src[sy, sx])
                    is_dark = rgb_sum[sy, sx] < OUTLINE_MAX_SUM
                    if is_dark:
                        dark += weight
                    cover[color] += weight * (ACCENT_WEIGHT if accent[sy, sx] else 1.0)
            if area < ALPHA_MIN_SHARE * full_area:
                continue
            if dark >= OUTLINE_SHARE * area:
                cover = {c: k for c, k in cover.items() if sum(c[:3]) < OUTLINE_MAX_SUM}
            out[v, u] = max(cover, key=cover.get)
    return Image.fromarray(out)


def build_scaled() -> dict[str, tuple[int, int, int, int]]:
    """Etapa 2: reduz cada folha de full/ para assets. Devolve, por arquivo,
    (largura e altura do quadro cheio, largura e altura do quadro novo)."""
    sizes = {}
    for path in sorted(FULL.glob('bat_*.png')):
        strip = Image.open(path).convert('RGBA')
        count = strip.width // W
        small = [downscale(strip.crop((i * W, 0, i * W + W, strip.height))) for i in range(count)]
        save_strip(small, OUT / path.name)
        sizes[path.name] = (W, strip.height, small[0].width, small[0].height)
    return sizes


def rewrite_regions(sizes: dict[str, tuple[int, int, int, int]]) -> None:
    """Atualiza as regiões dos quadros no SpriteFrames para o tamanho novo.
    O índice do quadro sai da posição atual (funciona com qualquer escala)."""
    text = FRAMES_TRES.read_text(encoding='utf-8')
    ext = {m.group(2): Path(m.group(1)).name
           for m in re.finditer(r'path="([^"]+)" id="([^"]+)"', text)}
    out_lines = []
    current = None
    for line in text.split('\n'):
        m = re.match(r'atlas = ExtResource\("([^"]+)"\)', line)
        if m:
            current = ext[m.group(1)]
        m = re.match(r'region = Rect2\(([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)\)', line)
        if m and current in sizes:
            x, w = float(m.group(1)), float(m.group(3))
            index = round(x / w)
            nw, nh = sizes[current][2], sizes[current][3]
            line = f'region = Rect2({index * nw}, 0, {nw}, {nh})'
        out_lines.append(line)
    FRAMES_TRES.write_text('\n'.join(out_lines), encoding='utf-8')
    print('ok', FRAMES_TRES.relative_to(ROOT))


def main() -> None:
    build_full()
    sizes = build_scaled()
    rewrite_regions(sizes)
    print('offset do Sprite na cena (boss_bat.tscn):', scaled_offset())


if __name__ == '__main__':
    main()
