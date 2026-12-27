"""Regressões das ferramentas locais. Use python test_tools.py. Imagens requerem Pillow."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from acervo import CATALOG, GAME, inspect

try:
    from PIL import Image
except ImportError:
    Image = None

TOOLS = Path(__file__).resolve().parent / "gamedev"


class ToolTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def invoke(self, script, *args, expected=0):
        result = subprocess.run(
            [sys.executable, str(TOOLS / script), *map(str, args)],
            cwd=self.root, capture_output=True, timeout=30,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )
        self.assertEqual(result.returncode, expected, result.stderr or result.stdout)
        return result.stdout

    def test_approved_assets(self):
        self.assertEqual(inspect(GAME, json.loads(CATALOG.read_text(encoding="utf8"))), [])

    def test_crossed_prop_and_changed_file(self):
        image = self.root / "desk.png"
        image.write_bytes(b"sample")
        group = {
            "name": "hotel",
            "files": {"desk.png": hashlib.sha256(image.read_bytes()).hexdigest()},
            "usage": {"script": "hotel.gd", "exclusive_against": ["casino"]},
        }
        catalog = {"groups": [group]}
        script = 'const ART = preload("res://desk.png")'
        (self.root / "hotel.gd").write_text(script)
        casino = self.root / "casino"
        casino.mkdir()
        self.assertEqual(inspect(self.root, catalog), [])
        (casino / "cashier.gd").write_text(script)
        self.assertEqual(len(inspect(self.root, catalog)), 1)
        image.write_bytes(b"replacement")
        self.assertEqual(len(inspect(self.root, catalog)), 2)

    def test_broken_scene_reference(self):
        (self.root / "project.godot").write_text("config_version=5\n")
        (self.root / "room.tscn").write_text(
            '[gd_scene format=3]\n[ext_resource type="Script" path="res://room.gd" id="1"]\n'
            '[node name="Room" type="Node"]\nscript = ExtResource("1")\n'
        )
        args = ("check_godot_project.py", self.root, "--json")
        self.assertGreater(json.loads(self.invoke(*args, expected=1))["error_count"], 0)
        (self.root / "room.gd").write_text("extends Node\n")
        self.assertEqual(json.loads(self.invoke(*args))["error_count"], 0)

    def test_jump_log(self):
        args = ("jump_tuner.py", "--height", "3.5", "--tile", "16", "--apex-time", "0.35",
                "--tick", "60", "--log", "measure.csv", "--json")
        for height, expected in [(56, 0), (28, 1)]:
            data = "".join(f"{i/60},{height*((i/21-1)**2-1)}\n" for i in range(43))
            (self.root / "measure.csv").write_text("t,y\n" + data)
            result = json.loads(self.invoke(*args, expected=expected))
            self.assertEqual(result["log_check"]["ok"], expected == 0)

    @unittest.skipUnless(Image, "Pillow ausente")
    def test_alpha_and_output_protection(self):
        art = self.root / "art.png"
        args = ("asset_report.py", art, "--require-alpha", "--expect-size", "8x8", "--json")
        for alpha in (0, 255):
            Image.new("RGBA", (8, 8), (0, 0, 0, alpha)).save(art)
            self.assertFalse(json.loads(self.invoke(*args, expected=1))["ok"])
        sprite = Image.new("RGBA", (8, 8))
        sprite.putpixel((3, 4), (255, 0, 0, 255))
        sprite.save(art)
        self.assertTrue(json.loads(self.invoke(*args))["ok"])
        source = art.read_bytes()
        self.invoke("build_preview_sheet.py", art, "--out", art, expected=2)
        self.assertEqual(source, art.read_bytes())
        self.invoke("build_preview_sheet.py", art, "--out", "sheet.png")
        with Image.open(self.root / "sheet.png") as sheet:
            sheet.verify()


if __name__ == "__main__":
    unittest.main()
