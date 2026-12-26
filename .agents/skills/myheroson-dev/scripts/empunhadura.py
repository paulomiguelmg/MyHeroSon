"""Compara os três golpes ou amplia a transição do combo da campanha. Requer Pillow."""

import argparse
from pathlib import Path
import re

from PIL import Image, ImageDraw, ImageFont

GAME = Path(__file__).resolve().parents[4] / "my-hero-son"


def inspect_grip(game, output, label, combo=False):
    text = (game / "data/forms/base_frames.tres").read_text(encoding="utf-8")
    resources = dict(re.findall(
        r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\s*([^\[]+)', text
    ))
    if combo:
        # Na troca rápida observada, slash_2 termina no quadro 10.
        samples = {1: (5, 8, 12), 2: (3, 7, 10), 3: (7, 12, 16)}
        cols, rows, width, height = 3, 3, 384, 244
    else:
        samples = {2: range(11), 3: range(21)}
        cols, rows, width, height = 4, 8, 315, 264
    sheet = Image.new("RGB", (cols * width, rows * height + 32), "#1b283c")
    pen = ImageDraw.Draw(sheet)
    # A fonte embutida de algumas versões do Pillow omite os acentos.
    for family in ("DejaVuSans.ttf", "arial.ttf", "Arial.ttf"):
        try:
            pen.font = ImageFont.truetype(family, 16)
            break
        except OSError:
            continue
    pen.text((8, 8), label, "#ffd483")
    cell = 0
    for stage, indices in samples.items():
        name = f"slash_{stage}"
        block = text.split(f'"name": &"{name}"')[0].rsplit('"frames": [', 1)[1]
        frames = re.findall(r'SubResource\("([^"]+)"\)', block)
        with Image.open(game / f"assets/sprites/aurora/{name}.png") as atlas:
            for index in indices:
                data = resources[frames[index]]
                region, margin = re.findall(r"Rect2\(([^)]+)\)", data)
                x, y, w, h = map(int, region.split(","))
                left, top, _, _ = map(int, margin.split(","))
                # Mesma origem e escala para toda a sequência. Não recentralizar a mão.
                if combo:
                    cut = Image.new("RGBA", (768, 440))
                    cut.paste(atlas.crop((x, y, x + w, y + h)), (left, top - 110))
                    cut = cut.resize((384, 220), Image.Resampling.LANCZOS)
                else:
                    cut = Image.new("RGBA", (310, 236))
                    cut.paste(atlas.crop((x, y, x + w, y + h)), (left - 278, top - 278))
                row, col = divmod(cell, cols)
                cell += 1
                pos = col * width, row * height + 32
                phase = ("Preparo", "Contato", "Saída")[col] if combo else ""
                pen.text((pos[0] + 8, pos[1] + 5), f"{name}  /  {index:02}   {phase}", "#8eeaff")
                sheet.paste(cut, (pos[0], pos[1] + 24), cut)
    sheet.save(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Prancha PNG de saída")
    parser.add_argument("--game", type=Path, default=GAME, help="Pasta do project.godot")
    parser.add_argument("--label", default="Teste 1 - em andamento | Empunhadura", help="Etapa da revisão")
    parser.add_argument("--combo", action="store_true", help="Comparar preparo, contato e saída dos três golpes")
    args = parser.parse_args()
    inspect_grip(args.game, args.output, args.label, args.combo)
