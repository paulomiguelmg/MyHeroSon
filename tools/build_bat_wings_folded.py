"""Põe as asas mecânicas dobradas nas costas da Forma Morcego.

As Asas-lâmina (tools/build_wing_attack.py) agora ficam sempre nas costas do
Miguel: dobradas em todas as animações de movimento e abertas só no golpe e
no rasante. A asa é a mesma do golpe (mesmo desenho e paleta), na pose
dobrada `FOLDED`, presa no ombro de trás de cada quadro e atrás do corpo.

Uso: python tools/build_bat_wings_folded.py [--sheet previa.png] [--debug]
Entrada: reference/hero_bat/no_wings/hero_bat_<anim>.png (quadros sem asas,
gerados pelo build_bat_form.py)
Saída: my-hero-son/assets/sprites/hero_bat/hero_bat_<anim>.png

- O ombro de trás de cada quadro vem de `SHOULDERS` (medido à mão, segue o
  tronco subindo e descendo na corrida).
- `SWAY` gira a asa de leve em cada quadro (balanço na corrida e no ar).
- No wall_slide as costas encostam na parede: a asa é cortada na borda de
  trás do corpo e nunca entra na parede.
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_wing_attack as wa  # noqa: E402

SRC = os.path.join(HERE, '..', 'reference', 'hero_bat', 'no_wings')
OUT = os.path.join(HERE, '..', 'my-hero-son', 'assets', 'sprites', 'hero_bat')
SIZE = 64

## Animações e número de quadros (faixas de 64x64).
ANIMATIONS = {
    'idle': 2, 'run': 8, 'jump': 2, 'fall': 2, 'wall_jump': 2,
    'hurt': 2, 'dash': 1, 'wall_slide': 1, 'shoot': 1,
}

## Onde fica o ombro de trás em relação ao rosto: o rosto (pele) é igual em
## todos os quadros, então o ombro sai dele: `NECK_BACK` px atrás do começo
## do rosto e `NECK_DOWN` px abaixo do queixo.
NECK_BACK = 6
NECK_DOWN = 2
## Linhas (a partir do topo das orelhas) onde o rosto é procurado.
FACE_ROWS = (12, 32)
## Ajuste fino do ombro (dx, dy) por quadro, quando o automático erra.
SHOULDER_FIX = {
    'dash': {0: (-8, -3)},
    'wall_jump': {0: (-5, -2), 1: (-6, -3)},
}
## Ombro usado em cada (animação, quadro), para a prévia com --debug.
ROOTS_USED = {}

## Balanço (graus somados ao ângulo da asa) em cada quadro.
SWAY = {
    'run': [0, -4, -6, -3, 0, -4, -6, -3],
    'jump': [6, 8],
    'fall': [-8, -10],
    'wall_jump': [20, 24],
    'hurt': [12, 16],
    'dash': [85],
}

## Animações em que as costas encostam na parede (a asa não passa da borda).
CLIP_BACK = {'wall_slide'}
## Animações desenhadas olhando para a esquerda (as costas ficam à direita).
FACING_LEFT = {'wall_slide'}


def _is_skin(p: tuple) -> bool:
    return p[3] > 0 and p[0] > 200 and p[1] > 140 and p[2] > 100 and p[0] - p[2] > 40


def shoulder(body: Image.Image, fix: tuple = (0, 0)) -> tuple:
    """Ombro de trás (raiz das asas) de um quadro olhando para a direita."""
    px = body.load()
    top = body.getbbox()[1]
    skin = [(x, y) for y in range(top + FACE_ROWS[0], min(top + FACE_ROWS[1], SIZE))
            for x in range(SIZE) if _is_skin(px[x, y])]
    x = min(p[0] for p in skin) - NECK_BACK
    y = max(p[1] for p in skin) + NECK_DOWN
    return x + fix[0], y + fix[1]


def _frames(name: str) -> list:
    strip = Image.open(os.path.join(SRC, f'hero_bat_{name}.png')).convert('RGBA')
    return [strip.crop((i * SIZE, 0, i * SIZE + SIZE, SIZE)) for i in range(ANIMATIONS[name])]


def wings_layer(root: tuple, sway: float) -> Image.Image:
    """As duas asas dobradas (a de longe um pouco atrás) num quadro 64x64."""
    layer = Image.new('RGBA', (SIZE, SIZE))
    for far in (True, False):
        w = wa.folded(sway, far)
        r = (root[0] + w.get('dx', 0), root[1] + w.get('dy', 0))
        layer.alpha_composite(wa.draw_wing(r, w, SIZE))
    return layer


def with_wings(body: Image.Image, sway: float, clip_back: bool, facing_left: bool,
               fix: tuple = (0, 0)) -> tuple:
    """Quadro com as asas atrás do corpo; devolve (quadro, ombro usado)."""
    if facing_left:
        body = body.transpose(Image.FLIP_LEFT_RIGHT)
    root = shoulder(body, fix)
    layer = wings_layer(root, sway)
    if clip_back:
        left = body.getbbox()[0]
        layer.paste((0, 0, 0, 0), (0, 0, left, SIZE))
    out = Image.new('RGBA', (SIZE, SIZE))
    out.alpha_composite(layer)
    out.alpha_composite(body)
    if facing_left:
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
        root = (SIZE - 1 - root[0], root[1])
    return out, root


def build() -> dict:
    built = {}
    for name in ANIMATIONS:
        sways = SWAY.get(name, [0] * ANIMATIONS[name])
        frames = []
        for i, f in enumerate(_frames(name)):
            fix = SHOULDER_FIX.get(name, {}).get(i, (0, 0))
            frame, root = with_wings(f, sways[i], name in CLIP_BACK, name in FACING_LEFT, fix)
            frames.append(frame)
            ROOTS_USED[(name, i)] = root
        built[name] = frames
    return built


def save_sheet(built: dict, path: str, debug: bool) -> None:
    cols = max(len(f) for f in built.values())
    sheet = Image.new('RGBA', (cols * SIZE, len(built) * SIZE), (52, 58, 84, 255))
    d = ImageDraw.Draw(sheet)
    for row, (name, frames) in enumerate(built.items()):
        for col, f in enumerate(frames):
            sheet.alpha_composite(f, (col * SIZE, row * SIZE))
            if debug:
                x, y = ROOTS_USED[(name, col)]
                d.point((col * SIZE + x, row * SIZE + y), fill=(0, 255, 0, 255))
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(path)


def main() -> None:
    built = build()
    for name, frames in built.items():
        strip = Image.new('RGBA', (SIZE * len(frames), SIZE))
        for i, f in enumerate(frames):
            strip.alpha_composite(f, (i * SIZE, 0))
        strip.save(os.path.join(OUT, f'hero_bat_{name}.png'))
        print(f'{name}: {len(frames)} quadros com asas dobradas')
    if '--sheet' in sys.argv:
        save_sheet(built, sys.argv[sys.argv.index('--sheet') + 1], '--debug' in sys.argv)


if __name__ == '__main__':
    main()
