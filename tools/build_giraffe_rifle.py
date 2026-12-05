"""Separa o rifle da pose de mira da Forma Girafa e gera o rifle girado.

Entrada: my-hero-son/reference/hero_giraffe/hero_giraffe_aim_full.png
  (quadro de 192x64 com o Max segurando o rifle reto; pés na linha 63, centro x=96).
Saídas (em my-hero-son/assets/sprites/hero_giraffe/):
  - hero_giraffe_aim.png: o corpo sem o rifle (64x64, mesma posição dos pés).
  - hero_giraffe_rifle.png: faixa com o rifle (+ mão da frente) girado de
    -MAX_ANGLE a +MAX_ANGLE em passos de STEP graus (negativo = para cima).
    Cada quadro tem 128x128 e o ponto de giro (a mão no cabo) fica no centro.

O giro usa o truque do RotSprite: amplia 8x com Scale2x (suaviza as diagonais),
gira com vizinho mais próximo e reduz pegando o centro de cada bloco.
Uso: python tools/build_giraffe_rifle.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "my-hero-son"
SRC = ROOT / "reference/hero_giraffe/hero_giraffe_aim_full.png"
OUT_BODY = ROOT / "assets/sprites/hero_giraffe/hero_giraffe_aim.png"
OUT_RIFLE = ROOT / "assets/sprites/hero_giraffe/hero_giraffe_rifle.png"

CENTER_X = 96          # centro do corpo no quadro de 192
CUT_X = 103            # daqui para a frente é rifle + mão
PIECE_ROWS = (21, 39)  # linhas do rifle (mira em cima, mão embaixo)
HEAD = (27, 108)       # a cabeça vai até a linha 27 e a coluna 108 (fica no corpo)
PIVOT = (101, 32)      # mão de trás no cabo: o rifle gira em volta dela
STEP = 15
MAX_ANGLE = 45
FRAME = 128
OUTLINE = (12, 12, 16, 255)


def is_piece(x: int, y: int) -> bool:
    if x < CUT_X or not PIECE_ROWS[0] <= y <= PIECE_ROWS[1]:
        return False
    return not (y <= HEAD[0] and x <= HEAD[1])


def scale2x(im: Image.Image) -> Image.Image:
    w, h = im.size
    src = im.load()
    out = Image.new("RGBA", (w * 2, h * 2))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            p = src[x, y]
            a = src[x, y - 1] if y > 0 else p
            b = src[x + 1, y] if x < w - 1 else p
            c = src[x - 1, y] if x > 0 else p
            d = src[x, y + 1] if y < h - 1 else p
            e0 = a if (c == a and c != d and a != b) else p
            e1 = b if (a == b and a != c and b != d) else p
            e2 = c if (d == c and d != b and c != a) else p
            e3 = d if (b == d and b != a and d != c) else p
            dst[2 * x, 2 * y] = e0
            dst[2 * x + 1, 2 * y] = e1
            dst[2 * x, 2 * y + 1] = e2
            dst[2 * x + 1, 2 * y + 1] = e3
    return out


def rotate_pixel_art(piece: Image.Image, degrees: float) -> Image.Image:
    big = scale2x(scale2x(scale2x(piece)))
    # PIL gira no sentido anti-horário; ângulo negativo (mira para cima) = anti-horário.
    big = big.rotate(-degrees, resample=Image.NEAREST)
    out = Image.new("RGBA", piece.size)
    for y in range(piece.height):
        for x in range(piece.width):
            p = big.getpixel((x * 8 + 4, y * 8 + 4))
            out.putpixel((x, y), p if p[3] > 127 else (0, 0, 0, 0))
    return out


def main() -> None:
    full = Image.open(SRC).convert("RGBA")
    body = full.copy()
    piece = Image.new("RGBA", (FRAME, FRAME))
    ox, oy = FRAME // 2 - PIVOT[0], FRAME // 2 - PIVOT[1]
    for y in range(full.height):
        for x in range(full.width):
            p = full.getpixel((x, y))
            if p[3] and is_piece(x, y):
                piece.putpixel((x + ox, y + oy), p)
                body.putpixel((x, y), (0, 0, 0, 0))
    # Fecha o corte do corpo com contorno.
    for y in range(PIECE_ROWS[0], PIECE_ROWS[1] + 1):
        p = body.getpixel((CUT_X - 1, y))
        if p[3] and p[:3] != OUTLINE[:3] and not is_piece(CUT_X - 1, y):
            if body.getpixel((CUT_X, y))[3] == 0:
                body.putpixel((CUT_X, y), OUTLINE)
    body.crop((CENTER_X - 32, 0, CENTER_X + 32, 64)).save(OUT_BODY)
    angles = list(range(-MAX_ANGLE, MAX_ANGLE + 1, STEP))
    strip = Image.new("RGBA", (FRAME * len(angles), FRAME))
    for i, angle in enumerate(angles):
        strip.alpha_composite(rotate_pixel_art(piece, angle), (i * FRAME, 0))
    strip.save(OUT_RIFLE)
    print("pivô em relação aos pés:", (PIVOT[0] - CENTER_X, PIVOT[1] - 63))
    print("ângulos:", angles)


if __name__ == "__main__":
    main()
