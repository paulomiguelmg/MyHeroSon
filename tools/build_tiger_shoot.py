"""Monta as poses de tiro ("garra arremessada") e a escalada da Forma Tigre.

Corpos (PixelLab, edit-image-pixen, em reference/hero_tiger/shoot_bodies/):
  - shoot_air_raw.png: pulo com o braço esticado à frente (96x64);
  - shoot_wall_raw.png: de costas para a parede, braço esticado (96x64);
  - run_sheet_raw.png: folha 3x3 (1º quadro = pose de exemplo, depois os 8
    quadros da corrida repintados com o braço esticado; a PixelLab acertou 5
    de 8: os outros pegam o tronco do quadro bom mais perto);
  - climb_a_raw.png / climb_b_raw.png: escalando, virado para a parede da
    esquerda (como o wall_slide), garras cravadas (64x64).
A pose parada usa o corpo `thrust` das garras (claw_bodies/thrust.png).

Por código (âmbar da Forma Tigre, como em build_claw_attack.py):
  - nas poses de tiro, 3 garras curtas saindo da mão (acabaram de ser
    arremessadas: no 1º quadro curtinhas e com um brilho, depois crescem);
  - na escalada, faíscas âmbar onde as garras cravam na parede.
Também apaga a cauda que a PixelLab desenhou na pose climb_a.

Saídas (my-hero-son/assets/sprites/hero_tiger/):
  hero_tiger_shoot.png, _shoot_air.png, _shoot_wall.png (2 quadros 96x64),
  hero_tiger_shoot_run.png (8 quadros 96x64), hero_tiger_wall_climb.png
  (4 quadros 64x64). Pés na última linha, corpo centralizado.
Reescreve as animações shoot*, wall_climb de data/forms/tiger_frames.tres e
imprime a mão de cada pose (para o `muzzle_offsets` do tiger_form.tres).

Uso: python tools/build_tiger_shoot.py [--preview saida.png]
"""
import re
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_claw_attack as claw  # noqa: E402

REPO = Path(__file__).resolve().parent.parent
ROOT = REPO / 'my-hero-son'
SRC = REPO / 'reference' / 'hero_tiger' / 'shoot_bodies'
CLAW_BODIES = REPO / 'reference' / 'hero_tiger' / 'claw_bodies'
OUT = ROOT / 'assets' / 'sprites' / 'hero_tiger'
FRAMES_TRES = ROOT / 'data' / 'forms' / 'tiger_frames.tres'

SHOOT_W, SHOOT_H = 96, 64
CLIMB_W = 64
## Linha da cintura da corrida: acima dela vem o tronco repintado.
RUN_HIP_Y = 40
## Quadros da folha da corrida em que a PixelLab esticou o braço.
RUN_GOOD = [0, 3, 4, 5, 6]
## Comprimento das garras na mão: logo depois do arremesso e depois.
CLAW_SHORT, CLAW_REGROW, CLAW_RUN = 5.0, 11.0, 9.0
## Linhas em que se procura a mão (a ponta do braço esticado).
HAND_ROWS = (14, 44)
## Cauda que a PixelLab inventou na pose climb_a: retângulos apagados.
CLIMB_A_TAIL = [(46, 40, 64, 64), (43, 49, 64, 64)]
## Faíscas da escalada: (x, y) de cada garra cravada, por pose.
CLIMB_CLAWS = {'a': [(19, 8), (19, 25)], 'b': [(19, 4)]}

FPS = {'shoot': 10.0, 'shoot_air': 10.0, 'shoot_wall': 10.0, 'shoot_run': 14.0, 'wall_climb': 8.0}
LOOP = {'shoot': False, 'shoot_air': False, 'shoot_wall': False, 'shoot_run': True, 'wall_climb': True}
FRAME_SIZE = {'shoot': SHOOT_W, 'shoot_air': SHOOT_W, 'shoot_wall': SHOOT_W, 'shoot_run': SHOOT_W,
              'wall_climb': CLIMB_W}


def _load(name: str) -> Image.Image:
    return Image.open(SRC / name).convert('RGBA')


def _find_hand(body: Image.Image) -> tuple:
    """Ponta do braço esticado: o pixel mais à direita nas linhas do braço."""
    px = body.load()
    best = (0, 0)
    for y in range(*HAND_ROWS):
        for x in range(body.width - 1, -1, -1):
            if px[x, y][3] > 0:
                if x > best[0]:
                    best = (x, y)
                break
    return best[0] - 2, best[1]


def _with_claws(body: Image.Image, length: float, flash: bool) -> Image.Image:
    """Desenha as 3 garras na mão (num quadro grande, para o desenho das
    garras do build_claw_attack não sair do quadro) e corta de volta."""
    hand = _find_hand(body)
    big = Image.new('RGBA', (claw.FRAME_W, claw.FRAME_H))
    ox, oy = (claw.FRAME_W - body.width) // 2, (claw.FRAME_H - body.height) // 2
    big.alpha_composite(body, (ox, oy))
    claw._ground_y = claw.FRAME_H
    claw._draw_claws(big, (hand[0] + ox, hand[1] + oy), 0.0, length)
    if flash:
        px = big.load()
        hx, hy = hand[0] + ox + 2, hand[1] + oy
        for dx, dy, color in ((1, 0, claw.CORE), (2, 0, claw.CORE), (1, -1, claw.MID), (1, 1, claw.MID),
                              (3, -2, claw.EDGE), (3, 2, claw.EDGE), (4, 0, claw.MID)):
            px[hx + dx, hy + dy] = color
    return big.crop((ox, oy, ox + body.width, oy + body.height))


def _pose_frames(body: Image.Image) -> list:
    return [_with_claws(body, CLAW_SHORT, True), _with_claws(body, CLAW_REGROW, False)]


def _center(frame64: Image.Image) -> Image.Image:
    out = Image.new('RGBA', (SHOOT_W, SHOOT_H))
    out.alpha_composite(frame64, ((SHOOT_W - 64) // 2, 0))
    return out


def _head_top(img: Image.Image) -> int:
    box = img.getbbox()
    return box[1] if box else 0


def _run_frames() -> list:
    sheet = _load('run_sheet_raw.png')
    original = Image.open(OUT / 'hero_tiger_run.png').convert('RGBA')
    cells = [sheet.crop(((k % 3) * 64, (k // 3) * 64, (k % 3) * 64 + 64, (k // 3) * 64 + 64)) for k in range(9)]
    repainted = cells[1:]
    frames = []
    for i in range(8):
        legs = original.crop((i * 64, 0, i * 64 + 64, 64))
        source = min(RUN_GOOD, key=lambda g: (min(abs(g - i), 8 - abs(g - i)), g))
        torso = repainted[source]
        # o tronco acompanha o sobe-e-desce da corrida (topo da cabeça)
        dy = _head_top(legs) - _head_top(original.crop((source * 64, 0, source * 64 + 64, 64)))
        frame = Image.new('RGBA', (64, 64))
        frame.alpha_composite(legs.crop((0, RUN_HIP_Y, 64, 64)), (0, RUN_HIP_Y))
        top = Image.new('RGBA', (64, 64))
        top.alpha_composite(torso, (0, dy))
        frame.alpha_composite(top.crop((0, 0, 64, RUN_HIP_Y)), (0, 0))
        frames.append(_with_claws(_center(frame), CLAW_RUN, False))
    return frames


def _spark(frame: Image.Image, x: int, y: int, phase: int) -> None:
    px = frame.load()
    pattern = [(0, 0, claw.CORE), (1, 1, claw.MID), (-1, 2, claw.EDGE), (2, 3, claw.EDGE)] if phase == 0 else \
        [(0, 1, claw.MID), (1, 3, claw.CORE), (-1, 4, claw.EDGE), (0, 6, claw.DEEP)]
    for dx, dy, color in pattern:
        if 0 <= x + dx < frame.width and 0 <= y + dy < frame.height:
            px[x + dx, y + dy] = color


def _climb_frames() -> list:
    a = _load('climb_a_raw.png')
    px = a.load()
    for x0, y0, x1, y1 in CLIMB_A_TAIL:
        for y in range(y0, y1):
            for x in range(x0, x1):
                px[x, y] = (0, 0, 0, 0)
    b = _load('climb_b_raw.png')
    frames = []
    for key, body in (('a', a), ('b', b)):
        for phase in (0, 1):
            frame = body.copy()
            for x, y in CLIMB_CLAWS[key]:
                _spark(frame, x, y, phase)
            frames.append(frame)
    return frames


def _strip(frames: list) -> Image.Image:
    w, h = frames[0].size
    strip = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * w, 0))
    return strip


def write_frames_tres(counts: dict) -> None:
    """Reescreve as animações shoot*/wall_climb do SpriteFrames do Tigre."""
    text = FRAMES_TRES.read_text()
    names = '|'.join(counts)
    text = re.sub(r'\[ext_resource type="Texture2D" path="res://assets/sprites/hero_tiger/'
                  rf'hero_tiger_({names})\.png" id="\w+"\]\n', '', text)
    text = re.sub(rf'\[sub_resource type="AtlasTexture" id="AtlasTexture_({names})_\d+"\]\n'
                  r'atlas = ExtResource\("\w+"\)\nregion = Rect2\([^)]*\)\n\n', '', text)
    text = re.sub(r', \{\n"frames": \[[^\]]*?\],\n"loop": (true|false),\n"name": &"(' + names + r')",\n'
                  r'"speed": [\d.]+\n\}', '', text, flags=re.S)
    ext_lines, subs, anims = [], [], []
    for n, (name, count) in enumerate(counts.items()):
        ext_id = f'{40 + n}_{name}'
        ext_lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/hero_tiger/'
                         f'hero_tiger_{name}.png" id="{ext_id}"]\n')
        frames = []
        w = FRAME_SIZE[name]
        for i in range(count):
            sub_id = f'AtlasTexture_{name}_{i}'
            subs.append(f'[sub_resource type="AtlasTexture" id="{sub_id}"]\n'
                        f'atlas = ExtResource("{ext_id}")\n'
                        f'region = Rect2({i * w}, 0, {w}, 64)\n\n')
            frames.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sub_id)
        anims.append(', {\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                     % (', '.join(frames), 'true' if LOOP[name] else 'false', name, FPS[name]))
    head_end = text.index('\n\n[sub_resource')
    text = text[:head_end] + '\n' + ''.join(ext_lines).rstrip('\n') + text[head_end:]
    res_at = text.index('[resource]')
    text = text[:res_at] + ''.join(subs) + text[res_at:]
    text = text.rstrip()
    assert text.endswith('}]')
    text = text[:-1] + ''.join(anims) + ']\n'
    FRAMES_TRES.write_text(text)


def main() -> None:
    thrust = Image.open(CLAW_BODIES / 'thrust.png').convert('RGBA')
    shoot_wall = Image.new('RGBA', (SHOOT_W, SHOOT_H))
    # a parede do jogo fica 10 px atrás do centro (meia largura da colisão)
    shoot_wall.alpha_composite(_load('shoot_wall_raw.png'), (3, 0))
    poses = {
        'shoot': _pose_frames(thrust),
        'shoot_air': _pose_frames(_load('shoot_air_raw.png')),
        'shoot_wall': _pose_frames(shoot_wall),
        'shoot_run': _run_frames(),
        'wall_climb': _climb_frames(),
    }
    counts = {}
    strips = []
    for name, frames in poses.items():
        strip = _strip(frames)
        strip.save(OUT / f'hero_tiger_{name}.png')
        strips.append(strip)
        counts[name] = len(frames)
        if name.startswith('shoot'):
            hand = _find_hand(frames[0])
            print(f'{name}: {len(frames)} quadros; mão em relação aos pés: '
                  f'({hand[0] - SHOOT_W // 2}, {hand[1] - SHOOT_H})')
        else:
            print(f'{name}: {len(frames)} quadros')
    write_frames_tres(counts)
    if '--preview' in sys.argv:
        path = sys.argv[sys.argv.index('--preview') + 1]
        width = max(s.width for s in strips)
        sheet = Image.new('RGBA', (width, 64 * len(strips)), (40, 44, 60, 255))
        for row, strip in enumerate(strips):
            sheet.alpha_composite(strip, (0, row * 64))
        sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(path)


if __name__ == '__main__':
    main()
