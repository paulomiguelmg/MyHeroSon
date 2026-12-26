"""Acabamento offline do Aurora. Recebe a pasta de aurora_render.gd e uma saída vazia."""
import argparse
import json
import re
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter

GAME = Path(__file__).resolve().parents[1] / "my-hero-son"
SCALE = 4
SIZE = 192 * SCALE
Y, X = np.mgrid[:SIZE, :SIZE].astype(np.float32) / SCALE


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def jet(i, px, py, rush):
    """Jato ancorado no bocal de cada sola, no espaço lógico da campanha."""
    power = smooth(.05, .9, rush)
    u, v = px - X, Y - py
    t = np.clip(u / ((53 + 4.1 * np.sin(i * 1.4)) * power), 0, 1)
    d = abs(v - .6 * np.sin(13 * t - i) * t)
    width = (3.5 + 3.7 * np.exp(-65 * (t - .19)**2) + .45 * np.sin(t * 22 + i * 1.7))
    width *= 1 - smooth(.15, 1, t)
    core = 1 - smooth(.25, 1, d / (width + .3))
    shell = 1 - smooth(width * .74, width + .75, d)
    halo = .59 * np.exp(-.023 * d*d - .003 * u*u)
    ring = abs(np.hypot((u - 6) / 3.6, d / 8.1) - 1)
    rim = .82 * (1 - smooth(.04, .29, ring))
    rim += .63 * (1 - smooth(.1, 1.24, abs(d - 7 * (1-t)))) * smooth(.1, .35, t) * (1 - smooth(.4, .91, t))
    alpha = np.clip(core + .78 * halo + .8 * shell + rim, 0, 1)
    alpha *= power * smooth(-5, 0, u) * (1 - smooth(.84, 1.01, t))
    rgb = [.055, .32, .99] + shell[..., None] * [.06, .52, .01] + (core + rim)[..., None] * [.89, .3, .06]
    return np.clip(rgb, 0, 1), alpha[..., None]


def crescent(i, tip):
    """O giro usa o centro de rotação do corpo e a ponta real da lâmina."""
    x, y = X - 96, Y - 99
    dx, dy = tip - [96, 99]
    radius = np.hypot(dx, dy)
    assert radius < 87, "O giro excede a célula"
    arc = 3.8 * smooth(2, 9, i)
    t = np.clip((np.arctan2(dy, dx) - np.arctan2(y, x) + .62) % (2 * np.pi) / arc, 0, 1)
    radial = np.hypot(x, y) - radius - 1.5 * np.sin(t * np.pi)
    width = 31 * np.sin(np.pi * t**.70)
    strength = smooth(4, 7, i) * (1 - smooth(14, 17, i))
    alpha = strength * smooth(0, .026, t) * (1 - smooth(.48, 1, t))
    alpha *= smooth(-width - 3, -width, radial) * (1 - smooth(0, 3, radial))
    mix = 1 - smooth(.2, .8, abs(radial + .43 * width) / (width + .1))
    return ([12, 179, 255] + mix[..., None] * [217, 76, 0]) / 255, alpha[..., None]


def spill(start, end, bow):
    dx, dy = end - start
    x, y = X - start[0], Y - start[1]
    u = np.clip((dx*x + dy*y) / max(dx*dx + dy*dy, .01), 0, 1)
    # Mesmo lado da curvatura da malha, já com o eixo vertical da imagem invertido.
    bend = 4 * bow * u * (1 - u) / max(np.hypot(dx, dy), .01)
    dist = (x - u*dx + dy*bend)**2 + (y - u*dy - dx*bend)**2
    glow = .36 * np.exp(-dist / 45) + .16 * np.exp(-dist / 165)
    return (smooth(2, 18, np.hypot(dx, dy)) * glow)[..., None]


def finish(folder, pose):
    name, index = pose["name"].rsplit("_", 1)
    i = int(index)
    source = Image.new("RGBA", (1152, 1152))
    source.paste(Image.open(folder / (pose["name"] + ".png")), (pose["x"], pose["y"]))
    # A captura já está pré-multiplicada. Reduzir os canais separadamente evita halos.
    image = Image.merge("RGBA", [c.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
                                 for c in source.split()])
    rgba = np.asarray(image, dtype=np.float32) / 255
    a = rgba[..., 3:]
    rgb = np.clip(rgba[..., :3] / np.maximum(a, .002), 0, 1)
    red, green, blue = rgb.transpose(2, 0, 1)
    mask = a[..., 0] * ~((blue > .84) & (green > .6) & (blue > red + .1))
    if name.startswith("slash"):
        mask *= a[..., 0] > .94
        # O dorso azul já delimita o fio. Evitar pontos pretos na borda antisserrilhada.
        if "blade" in pose:
            mask *= ~((blue > .42) & (blue > red + .32) & (green > red + .11))
    lum = rgb @ [.25, .65, .10]
    edge = smooth(.19, .55, maximum_filter(lum, 3) - lum) * (mask > .8)
    rgb = rgb * (1 - .45 * edge[..., None])
    stroke = .72 * maximum_filter(mask, 5) + .28 * maximum_filter(mask, 7)
    border = stroke[..., None] * (1 - a)
    color = rgb * a + [.042, .021, .097] * border
    a = a + border
    for nozzle in pose.get("jets", []):
        if nozzle[2] > .05:
            flame, opacity = jet(i, *nozzle)
            color += (1 - a) * flame * opacity
            a += (1 - a) * opacity
    if "blade" in pose:
        start, end = np.array(pose["blade"])
        light = spill(start, end, pose["bow"])
        color += (1 - a) * light * [.06, .68, 1] + a * light * [0, .52, .87]
        a += (1 - a) * light
        if name == "slash_air" and 4 < i < 17:
            trail, opacity = crescent(i, end)
            color += (1 - a) * trail * opacity
            a += (1 - a) * opacity
    rgba = np.dstack([color / np.maximum(a, .002), a])
    rgba[a[..., 0] < .012] = 0
    result = Image.fromarray(np.clip(255 * rgba + .5, 0, 255).astype("uint8"))
    # Margem transparente para interpolação linear sem vazamento da pose vizinha.
    x, y, right, bottom = result.getbbox()
    box = x-2, y-2, right+2, bottom+2
    assert x >= 2 and y >= 2 and right <= SIZE-2 and bottom <= SIZE-2, pose["name"]
    return result.crop(box), box[:2]


def pack(frames, output):
    # Agrupar por altura e procurar a largura com menor área de textura.
    order = sorted(range(len(frames)), key=lambda i: -frames[i][0].height)
    best = None
    for limit in range(512, 4097, 64):
        x = y = width = height = 0
        positions = {}
        for i in order:
            im = frames[i][0]
            if x + im.width > limit:
                x, y = 0, height
            positions[i] = (x, y)
            x += im.width
            width = max(width, x)
            height = max(height, y + im.height)
        if max(width, height) <= 4096 and (best is None or width * height < best[0]):
            best = width * height, width, height, positions
    _, width, height, positions = best
    sheet = Image.new("RGBA", (width, height))
    layout = []
    for i, (im, (left, top)) in enumerate(frames):
        sheet.paste(im, positions[i])
        region = (*positions[i], im.width, im.height)
        margin = left, top, SIZE - im.width, SIZE - im.height
        layout.append(f"region = Rect2{region}\nmargin = Rect2{margin}")
    sheet.save(output)
    return layout


def build(folder, output, combo=False):
    output.mkdir(parents=True, exist_ok=True)
    if any(output.iterdir()):
        raise ValueError("Use uma pasta de saída vazia")
    poses = defaultdict(list)
    for line in (folder / "poses.jsonl").read_text().splitlines():
        pose = json.loads(line)
        anim, index = pose["name"].rsplit("_", 1)
        assert len(poses[anim]) == int(index)
        poses[anim].append(pose)
    # Reusar os IDs, durações e velocidades do SpriteFrames do jogo.
    resource = (GAME / "data/forms/base_frames.tres").read_text()
    textures = re.findall(r'path="res://assets/sprites/aurora/(\w+)\.png" id="(\w+)"', resource)
    if combo:
        ground = {"slash_1", "slash_2", "slash_3"}
        textures = [(name, uid) for name, uid in textures if name in ground]
        assert set(poses) == ground
    assert {name for name, _ in textures} == set(poses)
    for name, uid in textures:
        frames = [finish(folder, pose) for pose in poses[name]]
        layout = pack(frames, output / (name + ".png"))
        pattern = rf'(atlas = ExtResource\("{uid}"\)\n)region = [^\n]+(?:\nmargin = [^\n]+)?'
        replacements = iter(layout)
        resource, count = re.subn(pattern, lambda match: match[1] + next(replacements), resource)
        assert count == len(layout), name
        print(name, count, flush=True)
    (output / "base_frames.tres").write_text(resource)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--combo", action="store_true", help="Gerar só os três cortes terrestres")
    build(**vars(parser.parse_args()))
