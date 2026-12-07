"""Monta as poses novas dos chefes a partir das saídas cruas da PixelLab.

As poses foram geradas com `edit-image-pixen` a partir de um quadro do
próprio chefe (o rosto e a armadura ficam iguais). Este script só alinha
cada pose com a origem do chefe no jogo e salva o PNG usado pelo Godot.

Fontes (fora do projeto): reference/bosses/<chefe>/gen/*_raw.png
Saída: my-hero-son/assets/sprites/<chefe>/<chefe>_<pose>.png

Regra de alinhamento: o quadro é centralizado na origem do Sprite do chefe
(o Godot centraliza cada quadro), então a origem do chefe fica sempre no
meio do quadro. Quadros mais largos que o original ganham folga igual dos
dois lados.

Uso: python tools/build_boss_poses.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / 'reference' / 'bosses'
OUT = ROOT / 'my-hero-son' / 'assets' / 'sprites'

# (fonte, saída, largura do quadro, altura, deslocamento x, deslocamento y)
# O deslocamento é onde o canto da imagem crua entra no quadro novo.
POSES = [
    # Tigre (origem no meio do quadro 128x128 original).
    # As fontes de 176 px têm o tigre 16 px para a direita (origem em x = 80):
    # no quadro de 192 entram com +16 (origem em x = 96, o meio).
    ('tiger/gen/cannon_raw.png', 'tiger/tiger_cannon_high.png', 192, 128, 16, 0),
    # As de 192 px já têm a origem no meio (x = 96).
    ('tiger/gen/claw_windup_raw.png', 'tiger/tiger_claw_windup.png', 192, 128, 0, 0),
    ('tiger/gen/claw_strike_raw.png', 'tiger/tiger_claw_strike.png', 192, 128, 0, 0),
    # Girafa: a pose de mira saiu com o corpo 16 px para a esquerda; no quadro
    # de 160 (origem no meio, x = 80) entra com +16 de folga +16 de correção.
    ('giraffe/gen/aim_raw.png', 'giraffe/giraffe_aim.png', 160, 128, 32, 0),
    # Salto (no ar, não precisa casar os pés): +8 centraliza o corpo.
    ('giraffe/gen/leap_raw.png', 'giraffe/giraffe_leap.png', 128, 128, 8, 0),
    # Morcego: grito sônico (asas bem abertas), mesmo quadro da pose de pairar.
    ('bat/gen/scream_raw.png', 'bat/bat_scream.png', 176, 192, 0, 0),
]


def main() -> None:
    for source, target, width, height, dx, dy in POSES:
        raw = Image.open(REF / source).convert('RGBA')
        frame = Image.new('RGBA', (width, height))
        frame.paste(raw, (dx, dy), raw)
        frame.save(OUT / target)
        print('ok', target, frame.size)


if __name__ == '__main__':
    main()
