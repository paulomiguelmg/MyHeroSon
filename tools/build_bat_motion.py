"""Monta as animações de movimento da chefe Morcego a partir das saídas da PixelLab.

Fontes (fora do projeto, faixas de quadros de 176x192):
  reference/bosses/bat/gen/hover_flap_raw.png    bater de asas (animate-with-text-v3,
                                                 1º = último quadro = pose de pairar)
  reference/bosses/bat/gen/scream_windup_raw.png pairar -> grito (puxa e abre as asas)
  reference/bosses/bat/gen/takeoff_raw.png       agachada -> pairar (decolagem; ao
                                                 contrário vira o pouso)

Saídas (my-hero-son/assets/sprites/bat/):
  bat_hover.png         6 quadros 176x192 (o 7º da fonte repete o 1º)
  bat_hover_lean.png    os mesmos 6 inclinados LEAN_DEG para a frente e depois 6
                        para trás (12 quadros). Giro com o truque do RotSprite
                        (Scale2x 8x + giro + redução), em volta da origem no tronco.
  bat_scream_windup.png 6 quadros 176x192 (do 2º da fonte até a pose do grito)
  bat_takeoff.png       9 quadros 176x326: a fonte fica no alto do quadro, assim a
                        origem do chefe (meio do quadro - offset (1, 24) do Sprite)
                        cai no tronco da pose agachada, como na `bat_landed`.

Uso: python tools/build_bat_motion.py
"""
from pathlib import Path

from PIL import Image

from build_giraffe_rifle import scale2x

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / 'reference' / 'bosses' / 'bat' / 'gen'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites' / 'bat'

W, H = 176, 192
# Origem do chefe (tronco) num quadro de 176x192: meio do quadro menos o
# offset (1, 24) do Sprite = (88 - 1, 96 - 24).
PIVOT = (87, 72)
LEAN_DEG = 7.0
HOVER_FRAMES = 6
# Altura do quadro da decolagem: a origem da pose agachada fica na linha 139 da
# fonte; com o quadro centralizado e o offset de 24, 139 = TAKEOFF_H / 2 - 24.
TAKEOFF_H = 326


def frames(name: str) -> list[Image.Image]:
    strip = Image.open(GEN / name).convert('RGBA')
    return [strip.crop((i * W, 0, i * W + W, H)) for i in range(strip.width // W)]


def save_strip(images: list[Image.Image], name: str) -> None:
    w, h = images[0].size
    strip = Image.new('RGBA', (w * len(images), h))
    for i, image in enumerate(images):
        strip.alpha_composite(image, (i * w, 0))
    strip.save(OUT / name)
    print('ok', name, len(images), 'quadros')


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


def main() -> None:
    hover = frames('hover_flap_raw.png')[:HOVER_FRAMES]
    save_strip(hover, 'bat_hover.png')
    save_strip([lean(f, LEAN_DEG) for f in hover] + [lean(f, -LEAN_DEG) for f in hover],
               'bat_hover_lean.png')
    save_strip(frames('scream_windup_raw.png')[1:], 'bat_scream_windup.png')
    tall = []
    for f in frames('takeoff_raw.png'):
        frame = Image.new('RGBA', (W, TAKEOFF_H))
        frame.paste(f, (0, 0), f)
        tall.append(frame)
    save_strip(tall, 'bat_takeoff.png')


if __name__ == '__main__':
    main()
