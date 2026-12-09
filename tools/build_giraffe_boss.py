"""Monta as animações da chefe Girafa a partir das saídas da PixelLab.

Fontes (fora do projeto): reference/bosses/giraffe/gen/
  - trot_v2_00..11.png: ciclo de trote (animate-with-text-v3, 1º = último
    quadro = pose parada; o 13º quadro, igual ao 1º, foi descartado).
  - aim_raw.png: pose de mira (edit-image-pixen), que saiu ~8% menor.
  - idle0_game.png: pose parada (1º quadro do idle, base de tudo).

Saídas (my-hero-son/assets/sprites/giraffe/):
  - giraffe_trot.png: 12 quadros de 128x128 (este ciclo veio sem poeira nos
    cascos; o limpador antigo apagava as juntas prateadas, então não é usado).
  - giraffe_aim.png: pose de mira ampliada para o tamanho da pose parada
    (Scale2x 8x + redução, mais limpo que ampliar direto) e com os cascos
    alinhados aos da pose parada (sem "pulinho" na troca).
  - giraffe_idle.png: 6 quadros de "vida" a partir da pose parada: respira
    (corpo acima do quadril 1 px abaixo), a cauda sobe e o pescoço balança,
    cada um num tempo diferente.
  - giraffe_crouch.png: 2 quadros com o corpo abaixado (2 e 4 px), pernas
    dobrando nos joelhos. Antecipação do salto, pouso e pancada do pisão.

Passada do trote (medida nos cascos apoiados, linha 127 do quadro): o casco
no chão anda ~3,9 px para trás por quadro (média de 12 trocas de quadro). Esse número vai para
`BossGiraffe.trot_stride_per_frame`: velocidade = 3,9 px x quadros por segundo.

Uso: python tools/build_giraffe_boss.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / 'reference' / 'bosses' / 'giraffe' / 'gen'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites' / 'giraffe'

FRAME = 128
TROT_FRAMES = 12
# Linha do quadril (o corpo acima dela respira e se abaixa).
HIP_Y = 78
# Linha abaixo dos joelhos: ao agachar, tudo acima dela desce.
KNEE_Y = 100
CROUCH_DEPTHS = (2, 4)
# Cauda (tufo e ponta) e cabeça/pescoço alto, na pose parada.
TAIL_BOX = (0, 70, 22, 92)
HEAD_BOX = (64, 0, 100, 34)
# O Sprite fica 8 px para trás da origem da chefe, então a origem cai em
# x = 72 no quadro de 128 e em x = 88 no quadro de 160 da mira.
IDLE_ORIGIN_X = 72
AIM_FRAME = (160, 128)
AIM_ORIGIN_X = 88


def shift_region(im: Image.Image, box: tuple, dx: int, dy: int) -> Image.Image:
    """Move os pixels de uma caixa (por cima do resto)."""
    piece = im.crop(box)
    out = im.copy()
    out.paste((0, 0, 0, 0), box)
    out.alpha_composite(piece, (box[0] + dx, box[1] + dy))
    return out


def lower_above(im: Image.Image, cut_y: int, depth: int) -> Image.Image:
    """Desce `depth` px tudo acima de `cut_y` (cobre o topo do que está abaixo)."""
    out = Image.new('RGBA', im.size)
    out.alpha_composite(im.crop((0, cut_y, im.width, im.height)), (0, cut_y))
    out.alpha_composite(im.crop((0, 0, im.width, cut_y)), (0, depth))
    return out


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


def resize_pixel_art(im: Image.Image, size: tuple) -> Image.Image:
    big = scale2x(scale2x(scale2x(im)))
    out = Image.new('RGBA', size)
    for y in range(size[1]):
        for x in range(size[0]):
            p = big.getpixel((int((x + 0.5) * big.width / size[0]), int((y + 0.5) * big.height / size[1])))
            out.putpixel((x, y), p if p[3] > 127 else (0, 0, 0, 0))
    return out


def strip(frames: list) -> Image.Image:
    out = Image.new('RGBA', (frames[0].width * len(frames), frames[0].height))
    for i, f in enumerate(frames):
        out.paste(f, (i * f.width, 0))
    return out


def build_trot() -> None:
    frames = [Image.open(GEN / f'trot_v2_{i:02d}.png').convert('RGBA') for i in range(TROT_FRAMES)]
    strip(frames).save(OUT / 'giraffe_trot.png')


def build_idle_and_crouch(base: Image.Image) -> None:
    breathe = lower_above(base, HIP_Y, 1)
    tail_up = lambda im: shift_region(im, TAIL_BOX, 0, -1)
    head_down = lambda im: shift_region(im, (HEAD_BOX[0], HEAD_BOX[1], HEAD_BOX[2], HEAD_BOX[3] + 1), 1, 1)
    frames = [
        base,
        breathe,
        tail_up(breathe),
        head_down(tail_up(breathe)),
        head_down(tail_up(base)),
        tail_up(base),
    ]
    strip(frames).save(OUT / 'giraffe_idle.png')
    strip([lower_above(base, KNEE_Y, d) for d in CROUCH_DEPTHS]).save(OUT / 'giraffe_crouch.png')


def bbox_rows(im: Image.Image) -> tuple:
    box = im.getbbox()
    return box[1], box[3]


def build_aim(base: Image.Image) -> None:
    raw = Image.open(GEN / 'aim_raw.png').convert('RGBA')
    box = raw.getbbox()
    piece = raw.crop(box)
    top, bottom = bbox_rows(base)
    scale = (bottom - top) / piece.height
    size = (round(piece.width * scale), bottom - top)
    piece = resize_pixel_art(piece, size)
    # alinha o centro dos cascos (última linha) com o da pose parada
    def feet_center(im: Image.Image) -> float:
        xs = [x for x in range(im.width) if im.getpixel((x, im.height - 1))[3] > 0]
        return (min(xs) + max(xs)) / 2.0
    base_feet = feet_center(base) - IDLE_ORIGIN_X  # relativo à origem
    frame = Image.new('RGBA', AIM_FRAME)
    x = round(AIM_ORIGIN_X + base_feet - feet_center(piece))
    frame.alpha_composite(piece, (x, AIM_FRAME[1] - piece.height))
    frame.save(OUT / 'giraffe_aim.png')
    # boca do rifle: ponta mais à direita (para BossGiraffe.muzzle_offset)
    tip = max((px, py) for py in range(frame.height) for px in range(frame.width) if frame.getpixel((px, py))[3] > 0)
    print('aim escala %.3f, tamanho %s; boca do rifle (origem nos pés): (%d, %d)'
          % (scale, size, tip[0] - AIM_ORIGIN_X, tip[1] - AIM_FRAME[1]))


def main() -> None:
    base = Image.open(GEN / 'idle0_game.png').convert('RGBA')
    build_trot()
    build_aim(base)
    build_idle_and_crouch(base)
    print('ok')


if __name__ == '__main__':
    main()
