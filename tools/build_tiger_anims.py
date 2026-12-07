"""Monta as animações do chefe Tigre a partir das saídas cruas da PixelLab.

Fontes (fora do projeto): reference/bosses/tiger/gen/anim/
- k_*.png: poses-chave (edit-image-pixen) já alinhadas no quadro de 160x160.
  A pose base (k_base) é o Tigre parado SEM o canhão (o canhão saiu da luta).
- a_<nome>_<n>.png: quadros do animate-with-text-v3 (com 1º e último
  quadro fixos nas poses-chave). O quadro 0 repete a pose inicial.

Saída:
- my-hero-son/assets/sprites/tiger/tiger_<faixa>.png: uma faixa horizontal
  de quadros de 160x160 por animação, com os pés na última linha
  (a origem do chefe fica no meio da borda de baixo do quadro).
- my-hero-son/entities/bosses/tiger/tiger_frames.tres: o SpriteFrames.

Uso: python tools/build_tiger_anims.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'reference' / 'bosses' / 'tiger' / 'gen' / 'anim'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites' / 'tiger'
TRES = ROOT / 'my-hero-son' / 'entities' / 'bosses' / 'tiger' / 'tiger_frames.tres'
FRAME = 160


def a(name: str, *idx: int) -> list:
    return [f'a_{name}_{i}' for i in idx]


# Faixa -> quadros (nomes dos arquivos crus, sem .png). `air` = não alinhar os pés.
STRIPS = {
    'idle': a('idle', *range(8)),
    'drop': a('drop', *range(7)),
    'run': a('run', *range(8)),
    'leap': ['leap_0'],
    'stomp_rise': a('rise', *range(7)),
    'stomp_slam': a('slam', 2, 3, 4),
    'recover': a('recover', *range(7)),
    'claw_windup': a('windup', *range(1, 5)),
    'claw_strike': a('strike', 3, 4),
    'claw_recover': a('back', *range(1, 5)),
}
# No ar: as patas de trás ficam um pouco acima da origem (pousa sem pular de altura).
AIR = {'leap'}
AIR_GAP = 4

# Animação -> (faixa, índices dos quadros na faixa, fps, laço)
ANIMATIONS = [
    ('idle', 'idle', list(range(8)), 6.0, True),
    # Virada: abaixa o corpo um instante (quadros do levantar).
    ('turn', 'recover', [5, 4, 5], 18.0, False),
    ('drop', 'drop', list(range(1, 7)), 14.0, False),
    ('stand_up', 'drop', list(range(5, -1, -1)), 14.0, False),
    ('crouch', 'drop', [6], 5.0, False),
    ('run', 'run', list(range(8)), 16.0, True),
    ('leap', 'leap', [0], 5.0, False),
    ('stomp_rise', 'stomp_rise', [1, 2, 3, 4], 10.0, False),
    # Segura no alto tremendo (aviso) até a hora de bater.
    ('stomp_hold', 'stomp_rise', [4, 5, 6, 5], 10.0, True),
    ('stomp_slam', 'stomp_slam', [0, 1, 2], 20.0, False),
    ('recover', 'recover', list(range(1, 7)), 10.0, False),
    ('claw_windup', 'claw_windup', [0, 1, 2, 3], 12.0, False),
    ('claw_strike', 'claw_strike', [0, 1], 14.0, False),
    ('claw_recover', 'claw_recover', [0, 1, 2, 3], 12.0, False),
    ('collapse', 'recover', list(range(6, -1, -1)), 12.0, False),
]


def feet_down(im: Image.Image, gap: int = 0) -> Image.Image:
    bottom = im.getbbox()[3]
    out = Image.new('RGBA', im.size)
    out.paste(im, (0, im.height - gap - bottom), im)
    return out


def build_strips() -> None:
    for strip, names in STRIPS.items():
        out = Image.new('RGBA', (FRAME * len(names), FRAME))
        for i, name in enumerate(names):
            im = Image.open(SRC / f'{name}.png').convert('RGBA')
            assert im.size == (FRAME, FRAME), (name, im.size)
            im = feet_down(im, AIR_GAP if strip in AIR else 0)
            out.paste(im, (i * FRAME, 0), im)
        out.save(OUT / f'tiger_{strip}.png')
        print('ok', f'tiger_{strip}.png', len(names))


def build_tres() -> None:
    strips = list(STRIPS)
    lines = ['[gd_resource type="SpriteFrames" format=3]', '']
    for i, strip in enumerate(strips):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/tiger/tiger_{strip}.png" id="{i + 1}_{strip}"]')
    lines.append('')
    used = sorted({(s, f) for _, s, frames, _, _ in ANIMATIONS for f in frames})
    for strip, f in used:
        lines += [f'[sub_resource type="AtlasTexture" id="{strip}_{f}"]',
                  f'atlas = ExtResource("{strips.index(strip) + 1}_{strip}")',
                  f'region = Rect2({f * FRAME}, 0, {FRAME}, {FRAME})', '']
    anims = []
    for name, strip, frames, fps, loop in ANIMATIONS:
        fr = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("%s_%d")\n}' % (strip, f) for f in frames)
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                     % (fr, 'true' if loop else 'false', name, fps))
    lines += ['[resource]', 'animations = [' + ', '.join(anims) + ']', '']
    TRES.write_text('\n'.join(lines))
    print('ok', TRES.name)


if __name__ == '__main__':
    build_strips()
    build_tres()
