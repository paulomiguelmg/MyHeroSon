"""Monta os sprites da Forma Morcego a partir das folhas da PixelLab.

Uso: python tools/build_bat_form.py
Entrada: reference/hero_bat/ (pose base com boca e folhas *_out.png)
Saída: reference/hero_bat/no_wings/hero_bat_<anim>.png (quadros sem as asas);
depois chama tools/build_bat_wings_folded.py, que põe as asas dobradas nas
costas e grava my-hero-son/assets/sprites/hero_bat/hero_bat_<anim>.png.

- Cada quadro repintado é alinhado pelos pés com o quadro original do Miguel.
- idle: pose base + corpo acima do quadril 1 px abaixo (respiração).
- shoot: pose base com a boca aberta (o grito sônico sai dela).
"""
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..')
REF = os.path.join(ROOT, 'reference', 'hero_bat')
## Quadros sem asas (fonte do build_bat_wings_folded.py).
OUT = os.path.join(REF, 'no_wings')
HIP = 40
## Boca aberta do grito (pose base): pixels escuros e um mais claro no meio.
MOUTH_DARK = (96, 28, 36, 255)
MOUTH_LIGHT = (150, 60, 64, 255)
MOUTH_PIXELS = [(37, 27), (38, 27), (37, 28), (38, 28)]


def cells(path: str, cols: int, n: int) -> list:
    im = Image.open(path).convert('RGBA')
    return [im.crop(((k % cols) * 64, (k // cols) * 64, (k % cols) * 64 + 64, (k // cols) * 64 + 64)) for k in range(n)]


def align(new: Image.Image, ref: Image.Image) -> Image.Image:
    """Pés na mesma linha do quadro original do Miguel."""
    dy = ref.getbbox()[3] - new.getbbox()[3]
    out = Image.new('RGBA', (64, 64))
    out.alpha_composite(new, (0, max(dy, 0)), (0, max(-dy, 0)))
    return out


def save_strip(frames: list, name: str) -> None:
    strip = Image.new('RGBA', (64 * len(frames), 64))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * 64, 0))
    strip.save(os.path.join(OUT, f'hero_bat_{name}.png'))
    print(name, len(frames))


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    run_new = cells(os.path.join(REF, 'sheet_run_out.png'), 3, 9)[1:]
    run_ref = cells(os.path.join(REF, 'sheet_run_in.png'), 3, 9)[1:]
    save_strip([align(n, r) for n, r in zip(run_new, run_ref)], 'run')
    mv_new = cells(os.path.join(REF, 'sheet_moves_out.png'), 4, 11)[1:]
    mv_ref = cells(os.path.join(REF, 'sheet_moves_in.png'), 4, 11)[1:]
    k = 0
    for name, n in [('jump', 2), ('fall', 2), ('wall_jump', 2), ('hurt', 2), ('dash', 1), ('wall_slide', 1)]:
        save_strip([align(mv_new[k + i], mv_ref[k + i]) for i in range(n)], name)
        k += n
    base = Image.open(os.path.join(REF, 'hero_bat_base.png')).convert('RGBA')
    bottom = base.getbbox()[3]
    feet = Image.new('RGBA', (64, 64))
    feet.alpha_composite(base, (0, 64 - bottom))
    breath = feet.copy()
    top = feet.crop((0, 0, 64, HIP))
    breath.paste((0, 0, 0, 0), (0, 0, 64, HIP + 1))
    breath.alpha_composite(top, (0, 1))
    save_strip([feet, breath], 'idle')
    scream = feet.copy()
    shift = 64 - bottom
    for x, y in MOUTH_PIXELS:
        scream.putpixel((x, y + shift), MOUTH_DARK)
    scream.putpixel((38, 27 + shift), MOUTH_LIGHT)
    save_strip([scream], 'shoot')
    import build_bat_wings_folded
    build_bat_wings_folded.main()


if __name__ == '__main__':
    main()
