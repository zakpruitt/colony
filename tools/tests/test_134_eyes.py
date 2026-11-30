"""Acceptance tests for spec 134 (blinks and the drone): baking records where a Deepglow sheet's
eyes are.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import art  # noqa: E402

ROOT = TOOLS.parent
ASSETS = ROOT / "assets"
HEROES = ASSETS / "sprites" / "heroes"
PALETTE_PATH = ASSETS / "style" / "palette.txt"
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"
CLASSES = ["knight", "mage", "rogue", "cleric", "ranger", "bard", "tinker", "witch_doctor"]

COLOURS = [
    "colour # = fill",
    "colour o = knight",
    "colour e = knight",
    "colour E = knight_hot",
]


def deepglow_text(parts: dict[str, list[str]], colours: list[str] | None = None) -> str:
    """A 4x3 Deepglow `fx` sheet of [parts], in the colours above unless told otherwise."""
    lines = ["category = fx", "size = 4x3", "palette = deepglow"]
    lines += COLOURS if colours is None else colours
    for name, rows in parts.items():
        lines += ["", f"[{name}]", *rows]
    return "\n".join(lines) + "\n"


class EyesTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.folder = Path(self._tmp.name)
        self.palette = art.load_palette(PALETTE_PATH)
        self.deepglow = art.load_colour_list(DEEPGLOW_PATH)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _baked(self, name: str, text: str) -> dict:
        source = self.folder / f"{name}.px"
        source.write_text(text, encoding="utf-8", newline="\n")
        art.bake_file(source, self.palette, self.deepglow)
        return json.loads(source.with_suffix(".json").read_text(encoding="utf-8"))

    def test_r1_eyes_are_baked(self) -> None:
        two = self._baked(
            "two",
            deepglow_text(
                {
                    "body": ["#oo#", "#..#", "####"],
                    "head": ["e#E#", "#..#", "#.e#"],
                    "arm": ["....", ".E..", "...."],
                }
            ),
        )
        self.assertEqual(
            two["eyes"],
            {"head": [[0, 0], [2, 0], [2, 2]], "arm": [[1, 1]]},
            "each part's eye pixels, by part, in canvas pixels, row by row",
        )
        self.assertEqual(list(two["eyes"]), ["head", "arm"], "in the sheet's part order")

        none = self._baked("none", deepglow_text({"body": ["#oo#", "#..#", "####"]}))
        self.assertNotIn("eyes", none, "a Deepglow sheet with no eyes has no key")

        plain = self.folder / "plain.px"
        plain.write_text(
            "category = fx\nsize = 4x3\n\n[body]\neeee\ne..e\neeee\n", encoding="utf-8", newline="\n"
        )
        art.bake_file(plain, self.palette)
        described = json.loads(plain.with_suffix(".json").read_text(encoding="utf-8"))
        self.assertNotIn("eyes", described, "in the master palette `e` is a colour, not an eye")

        with_eyes = []
        for class_id in CLASSES:
            source = HEROES / f"{class_id}.px"
            text = source.read_text(encoding="utf-8")
            sprite = art.parse_px(text, self.palette, self.deepglow)
            width, height, raw = art.decode_png(source.with_suffix(".png").read_bytes())
            self.assertEqual(
                (width, height, art.normalised(raw)),
                art.render(sprite, self.palette),
                f"{class_id}: the sheet is its .px as drawn, eyes in their colours",
            )
            baked = source.with_suffix(".json").read_text(encoding="utf-8")
            self.assertEqual(baked, art.describe(sprite), f"{class_id}: the .json is baked again")
            eyes = json.loads(baked).get("eyes", {})
            for part, pixels in eyes.items():
                rows = dict(sprite.parts)[part]
                for x, y in pixels:
                    self.assertIn(rows[y][x], art.EYE_SYMBOLS, f"{class_id}: {part} {x},{y}")
            if eyes:
                with_eyes.append(class_id)
        self.assertEqual(
            with_eyes, [c for c in CLASSES if c != "tinker"], "seven heroes have eyes, not the Tinker"
        )


if __name__ == "__main__":
    unittest.main()
