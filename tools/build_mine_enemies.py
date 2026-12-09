"""Monta os sprites dos inimigos da Mina (área do Rinoceronte).

Fontes (PixelLab, em reference/enemies/mine/, ver gen_mine_enemies.py):
  - miner_raw.png: mineiro robô parado (generate-image-pixflux, 64x64);
  - miner_throw_raw.png: braço erguido para arremessar (edit-image-pixen);
  - digger_raw.png: escavadeira monstro de boca aberta (pixflux, 128x96);
  - digger_closed_raw.png: a mesma de boca fechada (edit-image-pixen).

Saídas (my-hero-son/assets/sprites/mine_miner/ e mine_digger/):
  - mine_miner.png: faixa de 3 quadros 64x64 (pés na última linha,
    centralizados): 0 e 1 andando (o corpo acima do quadril balança 1 px),
    2 arremessando (braço erguido).
  - mine_miner_glow.png: brilho redondo 16x16 (somado) do capacete no aviso.
  - mine_ore.png: pedra de minério violeta (o minério raro), 2 quadros 10x10.
  - mine_ore_burst.png: estouro em lascas violeta, 5 quadros 24x24.
  - mine_digger.png: faixa de 3 quadros 128x96 (esteiras na última linha):
    0 e 1 boca fechada (o corpo balança 1 px: motor), 2 boca aberta.
  - mine_digger_glow.png: brilho 24x24 (somado) do farol-olho no aviso.

Uso: python tools/build_mine_enemies.py
"""
import math
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SRC = os.path.join(ROOT, 'reference', 'enemies', 'mine')
SPRITES = os.path.join(ROOT, 'my-hero-son', 'assets', 'sprites')
CLEAR = (0, 0, 0, 0)

MINER = 64
## Sombra cinza clara que a PixelLab desenhou embaixo dos pés.
MINER_SHADOW = (161, 157, 179)
## Linha (no quadro alinhado) acima da qual o corpo balança na caminhada.
MINER_HIP_Y = 44
DIGGER_W, DIGGER_H = 128, 96
## Linha acima da qual a escavadeira treme com o motor (acima das esteiras).
DIGGER_TREAD_TOP = 58

OUTLINE = (20, 14, 24, 255)
TREAD_DARK = (34, 28, 40, 255)
ORE_DARK = (62, 28, 104, 255)
ORE = (128, 66, 200, 255)
ORE_LIGHT = (196, 146, 255, 255)
ORE_HOT = (240, 220, 255, 255)


def save(im: Image.Image, folder: str, name: str) -> None:
    os.makedirs(os.path.join(SPRITES, folder), exist_ok=True)
    im.save(os.path.join(SPRITES, folder, name))


def align(im: Image.Image, w: int, h: int, cx: int = None) -> Image.Image:
    """Pés na última linha; centraliza na horizontal (ou põe o x da caixa
    em `cx`, para dois quadros ficarem no mesmo lugar)."""
    box = im.getbbox()
    out = Image.new('RGBA', (w, h))
    left = (w - (box[2] - box[0])) // 2 if cx is None else cx
    out.paste(im.crop(box), (left, h - (box[3] - box[1])))
    return out


def shift_upper(im: Image.Image, cut_y: int, dy: int) -> Image.Image:
    """Desloca a parte de cima (acima de `cut_y`) `dy` px na vertical."""
    out = im.copy()
    top = im.crop((0, 0, im.width, cut_y))
    out.paste(CLEAR, (0, 0, im.width, cut_y))
    out.alpha_composite(top, (0, dy))
    return out


def load_mirrored(name: str) -> Image.Image:
    return Image.open(os.path.join(SRC, name)).convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)


def remove_color(im: Image.Image, rgb: tuple) -> Image.Image:
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if px[x, y][3] > 0 and px[x, y][:3] == rgb:
                px[x, y] = CLEAR
    return out


def strip_halo(im: Image.Image, passes: int = 2) -> Image.Image:
    """Tira o contorno laranja/vermelho que a edição pôs em volta da
    escavadeira (pixels claros e quentes encostados no transparente) e
    fecha a borda com o contorno escuro."""
    out = im.copy()
    px = out.load()
    w, h = out.size

    def edge(x: int, y: int) -> bool:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if not (0 <= nx < w and 0 <= ny < h) or px[nx, ny][3] == 0:
                return True
        return False

    for _ in range(passes):
        hits = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a > 0 and edge(x, y) and r > 120 and r > g + 60:
                    hits.append((x, y))
        for x, y in hits:
            px[x, y] = CLEAR
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and edge(x, y) and (r + g + b) > 150:
                px[x, y] = OUTLINE
            elif a > 0 and r > 140 and g < 100 and b > 50:  # risco rosa dentro da esteira
                px[x, y] = TREAD_DARK
    return out


def glow(size: int, color: tuple) -> Image.Image:
    """Brilho redondo suave (para somar por cima, CanvasItemMaterial add)."""
    im = Image.new('RGBA', (size, size))
    px = im.load()
    c = (size - 1) / 2.0
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / c
            if d < 1.0:
                a = int(255 * (1.0 - d) ** 1.6)
                px[x, y] = (*color, a)
    return im


def ore_chunk() -> Image.Image:
    """Pedra de minério raro (violeta), 2 quadros: o brilho troca de lado."""
    strip = Image.new('RGBA', (20, 10))
    shape = ['...####...', '..#ooll#..', '.#oolhlo#.', '#ooollooo#', '#dooooood#',
             '#ddoooodd#', '.#ddoodd#.', '..#dddd#..', '...####...', '..........']
    pal = {'#': OUTLINE, 'o': ORE, 'l': ORE_LIGHT, 'h': ORE_HOT, 'd': ORE_DARK}
    px = strip.load()
    for f in range(2):
        for y, row in enumerate(shape):
            line = row if f == 0 else row[::-1]
            for x, ch in enumerate(line):
                if ch in pal:
                    px[f * 10 + x, y] = pal[ch]
    return strip


def ore_burst() -> Image.Image:
    """Estouro da pedra: lascas violeta que se espalham e somem (5 quadros)."""
    n, s = 5, 24
    strip = Image.new('RGBA', (n * s, s))
    px = strip.load()
    angles = [i * math.tau / 7 + 0.3 for i in range(7)]
    for f in range(n):
        r = 2 + f * 2.2
        for i, a in enumerate(angles):
            x = int(s / 2 + math.cos(a) * r)
            y = int(s / 2 + math.sin(a) * r * 0.8)
            col = ORE_HOT if f == 0 else ORE_LIGHT if f < 3 else ORE
            size = 2 if f < 3 else 1
            for dy in range(size):
                for dx in range(size):
                    if 0 <= x + dx < s and 0 <= y + dy < s:
                        px[f * s + x + dx, y + dy] = col
        if f < 2:  # clarão do miolo
            for dy in range(-2 + f, 3 - f):
                for dx in range(-2 + f, 3 - f):
                    px[f * s + s // 2 + dx, s // 2 + dy] = ORE_HOT if f == 0 else ORE_LIGHT
    return strip


def miner() -> None:
    # A PixelLab desenhou olhando para a esquerda: espelha (o jogo espera a direita).
    base = remove_color(load_mirrored('miner_raw.png'), MINER_SHADOW)
    throw = load_mirrored('miner_throw_raw.png')
    walk_a = align(base, MINER, MINER)
    walk_b = shift_upper(walk_a, MINER_HIP_Y, 1)
    throw_f = align(throw, MINER, MINER)
    strip = Image.new('RGBA', (MINER * 3, MINER))
    for i, frame in enumerate((walk_a, walk_b, throw_f)):
        strip.alpha_composite(frame, (i * MINER, 0))
    save(strip, 'mine_miner', 'mine_miner.png')
    save(glow(16, (255, 214, 120)), 'mine_miner', 'mine_miner_glow.png')
    save(ore_chunk(), 'mine_miner', 'mine_ore.png')
    save(ore_burst(), 'mine_miner', 'mine_ore_burst.png')


def digger() -> None:
    open_raw = load_mirrored('digger_raw.png')
    closed_raw = strip_halo(load_mirrored('digger_closed_raw.png'))
    # Mesmo x para os dois quadros: as esteiras (lado de trás) ficam paradas.
    ob, cb = open_raw.getbbox(), closed_raw.getbbox()
    open_f = align(open_raw, DIGGER_W, DIGGER_H)
    closed_f = align(closed_raw, DIGGER_W, DIGGER_H, (DIGGER_W - (ob[2] - ob[0])) // 2)
    closed_b = shift_upper(closed_f, DIGGER_TREAD_TOP, 1)
    strip = Image.new('RGBA', (DIGGER_W * 3, DIGGER_H))
    for i, frame in enumerate((closed_f, closed_b, open_f)):
        strip.alpha_composite(frame, (i * DIGGER_W, 0))
    save(strip, 'mine_digger', 'mine_digger.png')
    save(glow(24, (255, 220, 120)), 'mine_digger', 'mine_digger_glow.png')


if __name__ == '__main__':
    miner()
    digger()
    print('inimigos da mina montados')
