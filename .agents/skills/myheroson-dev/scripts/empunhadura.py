"""Amplia a transição do combo na escala dos atlas da campanha. Requer Pillow."""

import argparse
from pathlib import Path
import re

from PIL import Image, ImageDraw

GAME = Path(__file__).resolve().parents[4] / "my-hero-son"


def inspect_grip(game, output, label):
    text = (game / "data/forms/base_frames.tres").read_text(encoding="utf-8")
    resources = dict(re.findall(
        r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\s*([^\[]+)', text
    ))
    sheet = Image.new("RGB", (4 * 315, 5 * 264 + 32), "#1b283c")
    pen = ImageDraw.Draw(sheet)
    pen.text((8, 8), label, "#ffd483")
    for stage in (2, 3):
        name = f"slash_{stage}"
        block = text.split(f'"name": &"{name}"')[0].rsplit('"frames": [', 1)[1]
        frames = re.findall(r'SubResource\("([^"]+)"\)', block)
        with Image.open(game / f"assets/sprites/aurora/{name}.png") as atlas:
            for index in range(10):
                data = resources[frames[index]]
                region, margin = re.findall(r"Rect2\(([^)]+)\)", data)
                x, y, w, h = map(int, region.split(","))
                left, top, _, _ = map(int, margin.split(","))
                # Mesma origem e escala para toda a sequência. Não recentralizar a mão.
                cut = Image.new("RGBA", (310, 236))
                cut.paste(atlas.crop((x, y, x + w, y + h)), (left - 278, top - 278))
                row, col = divmod((stage - 2) * 10 + index, 4)
                pos = col * 315, row * 264 + 32
                pen.text((pos[0] + 8, pos[1] + 5), f"{name}  /  {index:02}", "#8eeaff")
                sheet.paste(cut, (pos[0], pos[1] + 24), cut)
    sheet.save(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Prancha PNG de saída")
    parser.add_argument("--game", type=Path, default=GAME, help="Pasta do project.godot")
    parser.add_argument("--label", default="Teste 1 - em andamento | Empunhadura", help="Etapa da revisão")
    args = parser.parse_args()
    inspect_grip(args.game, args.output, args.label)
