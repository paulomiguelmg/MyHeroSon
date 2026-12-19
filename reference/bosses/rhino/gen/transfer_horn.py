"""Passa a cabeça nova (chifre de rinoceronte, horn_charge_raw.png) para os
quadros da corrida (run_00..07), que vieram da pose antiga com a broca longa.
Acha o deslocamento de cada quadro pela lanterna do capacete e copia a região
que mudou entre charge.png e horn_charge_raw.png. Saída: run_horn_00..07.png.

Uso (da raiz do repositório): python reference/bosses/rhino/gen/transfer_horn.py
"""
import os
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
# Só a cabeça e a broca antiga mudam: o resto da diferença é ruído da PixelLab.
HEAD_BOX = (58, 20, 128, 74)
DRILL_TOLERANCE = 30


def load(name: str) -> Image.Image:
    return Image.open(os.path.join(HERE, name)).convert('RGBA')


def lamp(im: Image.Image) -> tuple:
    pts = [(x, y) for y in range(0, 70) for x in range(im.width)
           if (lambda c: c[3] > 0 and c[0] > 230 and c[1] > 180 and c[2] < 170)(im.getpixel((x, y)))]
    return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))


def changed_mask(old: Image.Image, new: Image.Image) -> Image.Image:
    mask = Image.new('L', old.size, 0)
    for y in range(HEAD_BOX[1], HEAD_BOX[3]):
        for x in range(HEAD_BOX[0], HEAD_BOX[2]):
            a, b = old.getpixel((x, y)), new.getpixel((x, y))
            if (a[3] > 0) != (b[3] > 0) or (a[3] > 0 and sum(abs(a[k] - b[k]) for k in range(3)) > DRILL_TOLERANCE):
                mask.putpixel((x, y), 255)
    return mask.filter(ImageFilter.MaxFilter(3))


def drop_specks(im: Image.Image, min_size: int = 12) -> None:
    """Apaga pedacinhos soltos (restos da broca antiga fora da máscara)."""
    px = im.load()
    seen = set()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] == 0 or (x, y) in seen:
                continue
            group, todo = [], [(x, y)]
            seen.add((x, y))
            while todo:
                cx, cy = todo.pop()
                group.append((cx, cy))
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < im.width and 0 <= ny < im.height and (nx, ny) not in seen and px[nx, ny][3] > 0:
                        seen.add((nx, ny))
                        todo.append((nx, ny))
            if len(group) < min_size:
                for gx, gy in group:
                    px[gx, gy] = (0, 0, 0, 0)


def main() -> None:
    old, new = load('charge.png'), load('horn_charge_raw.png')
    mask = changed_mask(old, new)
    base_lamp = lamp(old)
    m = mask.load()
    for i in range(8):
        run = load(f'run_{i:02d}.png')
        lx, ly = lamp(run)
        dx, dy = round(lx - base_lamp[0]), round(ly - base_lamp[1])
        out = run.copy()
        px = out.load()
        for y in range(old.height):
            for x in range(old.width):
                if m[x, y] and 0 <= x + dx < out.width and 0 <= y + dy < out.height:
                    px[x + dx, y + dy] = new.getpixel((x, y))
        drop_specks(out)
        out.save(os.path.join(HERE, f'run_horn_{i:02d}.png'))
        print(i, dx, dy)


if __name__ == '__main__':
    main()
