"""Acceptance tests for spec 121 (Deepglow sheets): a second colour list, and sprites that name
their own colours.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import art  # noqa: E402

ROOT = TOOLS.parent
ASSETS = ROOT / "assets"
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"
SPEC_LIST = ROOT / "specs" / "121-deepglow-sheets" / "deepglow.txt"

FILL = (0x0B, 0x0A, 0x14, 255)
MID = (0x1A, 0x1A, 0x2E, 255)
KNIGHT = (0xFF, 0x7A, 0x2C, 255)
KNIGHT_HOT = (0xFF, 0xDA, 0xC4, 255)
KNIGHT_DIM = (0x6B, 0x33, 0x12, 255)
CLEAR = (0, 0, 0, 0)

COLOURS = [
    "colour # = fill",
    "colour + = mid",
    "colour o = knight",
    "colour O = knight_hot",
    "colour m = knight_dim",
]


def deepglow_text(category: str, size: str, rows: list[str], colours: list[str] | None = None) -> str:
    """A Deepglow sheet of one part, `body`, with the five colours above unless told otherwise."""
    lines = [f"category = {category}", f"size = {size}", "palette = deepglow"]
    lines += COLOURS if colours is None else colours
    lines += ["", "[body]", *rows]
    return "\n".join(lines) + "\n"


def block(width: int, height: int, symbol: str = "#") -> list[str]:
    """A canvas filled with one symbol: no ink edge anywhere."""
    return [symbol * width for _ in range(height)]


def pixel(width: int, raw: bytes, x: int, y: int) -> tuple[int, ...]:
    i = (y * width + x) * 4
    return tuple(raw[i : i + 4])


class DeepglowTestCase(unittest.TestCase):
    """A made-up tree: assets/ for the sheets, style/ holding a copy of the spec's list."""

    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.assets = self.root / "assets"
        self.assets.mkdir()
        self.list_path = self.root / "style" / "deepglow.txt"
        self.list_path.parent.mkdir()
        shutil.copyfile(SPEC_LIST, self.list_path)
        self.deepglow = art.load_colour_list(self.list_path)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def write(self, relative: str, text: str) -> Path:
        path = self.assets / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    def baked(self, relative: str, text: str) -> Path:
        source = self.write(relative, text)
        art.bake_file(source, self.deepglow)
        return source

    def lint(self) -> list[str]:
        return art.lint(self.assets, self.list_path)

    def parse(self, text: str) -> art.Sprite:
        return art.parse_px(text, self.deepglow)

    def assert_fails_at_line(self, text: str, number: int, words: str) -> None:
        with self.assertRaises(art.ArtError) as raised:
            self.parse(text)
        message = str(raised.exception)
        self.assertIn(f"line {number}:", message, f"names the line: {message}")
        self.assertIn(words, message.lower(), message)

    def assert_problem(self, problems: list[str], file_name: str, words: str) -> None:
        matching = [p for p in problems if file_name in p and words in p.lower()]
        self.assertTrue(matching, f"no problem names {file_name} and says '{words}': {problems}")


class TestR1NothingChanges(unittest.TestCase):
    def test_r1_every_sheet_in_the_game_bakes_to_the_bytes_it_has(self) -> None:
        sources = sorted(ASSETS.rglob("*.px"))
        self.assertTrue(sources, "the game has sheets")
        for source in sources:
            sprite = art.parse_px(source.read_text(encoding="utf-8"))
            png = art.encode_png(*art.render(sprite))
            self.assertEqual(png, source.with_suffix(".png").read_bytes(), f"{source.name}: PNG bytes")
            described = source.with_suffix(".json").read_text(encoding="utf-8")
            self.assertEqual(art.describe(sprite), described, f"{source.name}: JSON")
            self.assertEqual(json.loads(described)["palette"], "deepglow", source.name)
        self.assertEqual(art.lint(ASSETS), [], "the lint passes on the game's art")


class TestR2TheList(DeepglowTestCase):
    def test_r2_the_deepglow_list_is_the_specs_list(self) -> None:
        self.assertTrue(DEEPGLOW_PATH.exists(), "assets/style/deepglow.txt exists")
        listed = DEEPGLOW_PATH.read_bytes()
        spec = SPEC_LIST.read_bytes()
        self.assertEqual(listed[: len(spec)], spec, "the spec's list, byte for byte, comes first")
        lines = DEEPGLOW_PATH.read_text(encoding="utf-8").splitlines()
        self.assertEqual(len(spec.splitlines()), 86)
        # Spec 177 adds the UI's three: a border, quieter text and the quietest.
        self.assertEqual(lines[86:89], ["2f3354 edge", "8d96b8 soft", "535a7c faint"])
        # Spec 231: the cosmetics' lines follow, each a cosmetic's colour, its _hot or its _dim;
        # spec 233 ends them with the hats' stand-in tone, which a wearer's colours replace.
        # Spec 240: the pets' tones come after the hats'.
        cosmetics = {path.stem for path in (ROOT / "data" / "cosmetics").glob("*.tres")}
        pets = {path.stem for path in (ROOT / "data" / "pets").glob("*.tres")}
        hats = lines.index("c8c8d6 hat")
        self.assertEqual(lines[hats : hats + 3], ["c8c8d6 hat", "f0f0fa hat_hot", "5c5c6e hat_dim"])
        for line in lines[89:hats]:
            name = line.split(" ", 1)[1].removesuffix("_hot").removesuffix("_dim")
            self.assertIn(name, cosmetics, f"after the UI's three, only cosmetics: {line}")
        # The camp's keepers' tones come after the pets', each named for its sheet under
        # assets/sprites/keepers/: a keeper wears no class's colour.
        keepers = {path.stem for path in (ASSETS / "sprites" / "keepers").glob("*.px")}
        tones = [line.split(" ", 1)[1].removesuffix("_hot").removesuffix("_dim") for line in lines]
        first_keeper = next(
            (i for i in range(hats + 3, len(lines)) if tones[i] in keepers), len(lines)
        )
        for line, name in zip(lines[hats + 3 : first_keeper], tones[hats + 3 : first_keeper]):
            self.assertIn(name, pets, f"after the hats' tone, only pets: {line}")
        for line, name in zip(lines[first_keeper:], tones[first_keeper:]):
            self.assertIn(name, keepers, f"after the pets, only keepers: {line}")
        colours = art.load_colour_list(DEEPGLOW_PATH)
        self.assertEqual(len(colours), len(lines), "every name different")
        self.assertEqual(len(set(colours.values())), len(lines), "every hex different")
        self.assertEqual(colours["fill"], (0x0B, 0x0A, 0x14))
        self.assertEqual(colours["knight"], (0xFF, 0x7A, 0x2C))

        mistakes = {
            "a repeated name": ("0b0a14 fill\n1a1a2e mid\nff7a2c fill\n", 3),
            "a repeated hex": ("0b0a14 fill\n1a1a2e mid\n0b0a14 dark\n", 3),
            "a bad line": ("0b0a14 fill\nff7a2c\n", 2),
            "a bad hex": ("0b0a14 fill\n1a1a2e mid\nzz7a2c knight\n", 3),
        }
        for what, (text, number) in mistakes.items():
            with self.subTest(what):
                self.list_path.write_text(text, encoding="utf-8")
                with self.assertRaises(art.ArtError) as raised:
                    art.load_colour_list(self.list_path)
                self.assertIn(f"deepglow.txt:{number}:", str(raised.exception))
                problems = self.lint()
                self.assertTrue(
                    any(f"deepglow.txt:{number}:" in p for p in problems),
                    f"the lint fails naming the line: {problems}",
                )


class TestR3Colours(DeepglowTestCase):
    def test_r3_a_sheet_names_its_colours(self) -> None:
        rows = block(4, 4, ".")
        rows[0] = "#+oO"
        rows[1] = "m..."
        source = self.baked("sheet.px", deepglow_text("fx", "4x4", rows))
        width, height, raw = art.decode_png(source.with_suffix(".png").read_bytes())
        self.assertEqual((width, height), (4, 4))
        self.assertEqual(pixel(width, raw, 0, 0), FILL)
        self.assertEqual(pixel(width, raw, 1, 0), MID)
        self.assertEqual(pixel(width, raw, 2, 0), KNIGHT)
        self.assertEqual(pixel(width, raw, 3, 0), KNIGHT_HOT)
        self.assertEqual(pixel(width, raw, 0, 1), KNIGHT_DIM)
        self.assertEqual(pixel(width, raw, 1, 1), CLEAR)
        sprite = self.parse(deepglow_text("fx", "4x4", rows))
        self.assertEqual(sprite.palette, "deepglow")
        self.assertEqual(sprite.colours["o"], (0xFF, 0x7A, 0x2C))
        self.assertEqual(self.lint(), [], "a well-made Deepglow sheet is lint-clean")

        # Header lines: 1 category, 2 size, 3 palette, 4.. the colour lines.
        unknown = COLOURS[:4] + ["colour m = knight_dimmer"]
        self.assert_fails_at_line(deepglow_text("fx", "4x4", rows, unknown), 8, "knight_dimmer")
        twice = COLOURS[:4] + ["colour o = knight_dim"]
        self.assert_fails_at_line(deepglow_text("fx", "4x4", rows, twice), 8, "`o`")
        dot = [*COLOURS, "colour . = bone"]
        self.assert_fails_at_line(deepglow_text("fx", "4x4", rows, dot), 9, "`.`")
        missing = COLOURS[:4]
        # Lines 8 and 9 are the blank line and `[body]`; the row with `m` is line 11.
        self.assert_fails_at_line(deepglow_text("fx", "4x4", rows, missing), 11, "`m`")


class TestR4Rows(DeepglowTestCase):
    def test_r4_a_row_may_begin_with_a_hash(self) -> None:
        rows = ["####", "#oo#", ".oo.", "#..#"]
        text = "# a comment in the header\n" + deepglow_text("fx", "4x4", rows)
        source = self.baked("hash.px", text)
        width, _, raw = art.decode_png(source.with_suffix(".png").read_bytes())
        for y in (0, 1, 3):
            self.assertEqual(pixel(width, raw, 0, y), FILL, f"row {y} begins with a filled pixel")
        self.assertEqual(pixel(width, raw, 0, 2), CLEAR)
        self.assertEqual(pixel(width, raw, 1, 1), KNIGHT)
        self.assertEqual(pixel(width, raw, 1, 3), CLEAR)

        # Without `palette = deepglow` it is no sheet at all.
        with self.assertRaises(art.ArtError) as raised:
            self.parse(text.replace("palette = deepglow\n", ""))
        self.assertIn("palette = deepglow", str(raised.exception))


class TestR5Lint(DeepglowTestCase):
    def test_r5_no_outline_and_free_monster_sizes(self) -> None:
        self.baked("hero.px", deepglow_text("hero", "32x32", block(32, 32)))
        self.baked("big.px", deepglow_text("monster_large", "60x53", block(60, 53)))
        self.baked("small.px", deepglow_text("monster_small", "40x30", block(40, 30)))
        self.baked("item.px", deepglow_text("item", "16x16", block(16, 16)))
        self.assertEqual(self.lint(), [], "no outline asked, monsters free up to 64x64")

        self.baked("wide.px", deepglow_text("hero", "33x32", block(33, 32)))
        self.baked("boss.px", deepglow_text("boss", "65x40", block(65, 40)))
        self.baked("tile.px", deepglow_text("tile", "16x15", block(16, 15)))
        problems = self.lint()
        self.assert_problem(problems, "wide.px", "size")
        self.assert_problem(problems, "boss.px", "size")
        self.assert_problem(problems, "tile.px", "size")
        self.assertEqual(len(problems), 3, problems)


class TestR6Png(DeepglowTestCase):
    def changed(self, source: Path, rgb: tuple[int, int, int]) -> None:
        image = source.with_suffix(".png")
        width, height, raw = art.decode_png(image.read_bytes())
        edited = bytearray(raw)
        edited[0:4] = bytes((*rgb, 255))
        image.write_bytes(art.encode_png(width, height, bytes(edited)))

    def test_r6_a_png_is_checked_against_its_own_list(self) -> None:
        glow = self.baked("glow.px", deepglow_text("fx", "4x4", block(4, 4, "o")))
        self.assertEqual(self.lint(), [])

        self.changed(glow, (0xBE, 0x4A, 0x2F))
        problems = self.lint()
        self.assert_problem(problems, "glow.png", "#be4a2f")
        self.assert_problem(problems, "glow.png", "not in the deepglow list")


class TestR7Json(DeepglowTestCase):
    def test_r7_the_json_names_the_palette(self) -> None:
        glow = self.baked("glow.px", deepglow_text("fx", "4x4", block(4, 4)))
        described = json.loads(glow.with_suffix(".json").read_text(encoding="utf-8"))
        self.assertEqual(described["palette"], "deepglow")


if __name__ == "__main__":
    unittest.main()
