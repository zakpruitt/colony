"""Acceptance tests for spec 187 (the master palette leaves): the fonts are Deepglow sheets, every
sheet says its palette, and there is one list of colours.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import hashlib
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import art  # noqa: E402

ROOT = TOOLS.parent
FONTS = ROOT / "assets" / "fonts"
# Each font's baked PNG as it was before the fonts moved over, by SHA-256.
FONT_PNGS = {
    "pixel": "f3844f0d1ad49577ee9be636a5c6cb88c9ad26f75cfc430e396b9cd881e863b8",
    "ui": "c8faa6cee530d59ed0361626db370a293f555db0c314960cea2ac0f1e914eff2",
    "ui_bold": "0bf3065cd33813e769321be3dbb976d585174b3896d541049aa9a9faa9748074",
}
GLYPH_I = ["j....", ".....", "j....", "j....", "j....", ".....", ".....", "....."]


def font_text(glyph: list[str], size: str = "5x8", palette: bool = True) -> str:
    lines = ["category = font", f"size = {size}"]
    if palette:
        lines += ["palette = deepglow", "colour j = white", "colour l = soft"]
    lines += ["", "[i]", *glyph]
    return "\n".join(lines) + "\n"


class MadeUpTree(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.assets = Path(self._tmp.name) / "assets"
        self.assets.mkdir()

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def write(self, relative: str, text: str) -> Path:
        path = self.assets / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8", newline="\n")
        return path


class TestR1TheFonts(MadeUpTree):
    def test_r1_the_fonts_are_deepglow_sheets(self) -> None:
        white = art.load_colour_list(art.DEEPGLOW_PATH)["white"]
        for name, digest in FONT_PNGS.items():
            source = FONTS / f"{name}.px"
            text = source.read_text(encoding="utf-8")
            self.assertIn("\npalette = deepglow\n", text, f"{name}: a Deepglow sheet")
            sprite = art.parse_px(text)
            self.assertEqual(sprite.category, "font", name)
            self.assertEqual(set(sprite.colours.values()), {white}, f"{name}: drawn in white")
            self.assertEqual(art.style_problems(sprite, art.load_colour_list(art.DEEPGLOW_PATH)), [])
            png = art.encode_png(*art.render(sprite))
            self.assertEqual(hashlib.sha256(png).hexdigest(), digest, f"{name}: the same PNG bakes")
            committed = source.with_suffix(".png").read_bytes()
            self.assertEqual(hashlib.sha256(committed).hexdigest(), digest, f"{name}: as committed")

    def test_r1_the_font_lint_still_fails_a_bad_glyph(self) -> None:
        art.bake_file(self.write("fonts/good.px", font_text(GLYPH_I)))
        self.assertEqual(art.lint(self.assets), [], "a glyph in white passes")

        tinted = list(GLYPH_I)
        tinted[2] = "l...."
        art.bake_file(self.write("fonts/tinted.px", font_text(tinted)))
        problems = art.lint(self.assets)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("assets/fonts/tinted.px", problems[0].replace("\\", "/"))
        self.assertIn("white", problems[0])
        self.assertIn("0,2", problems[0], "names the pixel")
        (self.assets / "fonts" / "tinted.px").unlink()
        (self.assets / "fonts" / "tinted.png").unlink()
        (self.assets / "fonts" / "tinted.json").unlink()

        # A glyph that is not the cell its header gives.
        self.write("fonts/short.px", font_text(GLYPH_I[:7]))
        problems = art.lint(self.assets)
        self.assertTrue(any("short.px" in p and "grid is 5x7" in p for p in problems), problems)


class TestR2EverySheetSaysItsPalette(MadeUpTree):
    def test_r2_a_source_with_no_palette_line_fails_named(self) -> None:
        self.write("fonts/plain.px", font_text(GLYPH_I, palette=False))
        problems = art.lint(self.assets)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("assets/fonts/plain.px", problems[0].replace("\\", "/"))
        self.assertIn("palette = deepglow", problems[0])
        with self.assertRaises(art.ArtError) as raised:
            art.bake_file(self.assets / "fonts" / "plain.px")
        self.assertIn("plain.px", str(raised.exception))
        self.assertIn("palette = deepglow", str(raised.exception))


class TestR3OneList(unittest.TestCase):
    def test_r3_the_master_palette_is_gone(self) -> None:
        self.assertFalse((ROOT / "assets" / "style" / "palette.txt").exists(), "the file is deleted")
        self.assertTrue(art.DEEPGLOW_PATH.is_file(), "the one list stays")
        for tool in ("art.py", "dev.py"):
            text = (TOOLS / tool).read_text(encoding="utf-8")
            self.assertNotIn("palette.txt", text, f"{tool} does not name it")
            self.assertNotIn("master palette", text.lower(), tool)
            self.assertNotIn("master-palette", text.lower(), tool)
        for gone in ("PALETTE_PATH", "load_palette", "Colour", "OUTLINE_NAME", "outline_gaps"):
            self.assertFalse(hasattr(art, gone), f"art.{gone} is gone")


if __name__ == "__main__":
    unittest.main()
