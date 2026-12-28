"""tools/art.py: reading a `.px` source, baking it, and the list its colours come from."""

from __future__ import annotations

import re
import unittest

import art
from devkit import shell
from tests.sheets import INK, KNIGHT, Sheets, block, px

FILL = (0x0B, 0x0A, 0x14, 255)
MID = (0x1A, 0x1A, 0x2E, 255)
ORANGE = (0xFF, 0x7A, 0x2C, 255)
CLEAR = (0, 0, 0, 0)


class Baking(Sheets):
    def test_the_parts_go_side_by_side_in_their_colours(self) -> None:
        text = px({"a": ["#o.", "..."], "b": ["...", "+.."]}, colours={**KNIGHT, "+": "mid"})
        source = self.baked("two.px", text)
        width, height, raw = art.decode_png(source.with_suffix(".png").read_bytes())
        self.assertEqual((width, height), (6, 2))
        pixels = [tuple(raw[i : i + 4]) for i in range(0, len(raw), 4)]
        self.assertEqual(pixels, [FILL, ORANGE, *[CLEAR] * 4, *[CLEAR] * 3, MID, *[CLEAR] * 2])
        self.assertEqual(
            self.described(source),
            {
                "category": "fx",
                "width": 3,
                "height": 2,
                "pivot": [1, 1],
                "parts": ["a", "b"],
                "palette": "deepglow",
            },
        )
        self.assertEqual(self.lint(), [])

    def test_a_row_may_begin_with_a_hash(self) -> None:
        source = self.baked("hash.px", "# a comment\n" + px(["###", ".#."]))
        self.assertEqual(art.decode_png(source.with_suffix(".png").read_bytes())[1], 2)

    def test_the_same_source_gives_the_same_files(self) -> None:
        both = [self.baked(f"{name}.px", px(["#+", "l."])) for name in ("a", "b")]
        for suffix in (".png", ".json"):
            first, second = (source.with_suffix(suffix).read_bytes() for source in both)
            self.assertEqual(first, second)

    def test_every_source_under_a_folder(self) -> None:
        for path in ("one.px", "sprites/deep/other.px"):
            self.source(path, px(["#"]))
        baked = art.bake_all(self.assets, self.list_path)
        self.assertEqual([source.name for source in baked], ["one.px", "other.px"])
        self.assertTrue((self.assets / "sprites" / "deep" / "other.png").exists())

    def test_what_a_sheet_names_is_described(self) -> None:
        parts = {"body": block(4, 4), "arm] pivot=3,1": block(4, 4), "head": ["e#E#", *block(4, 2), "#.e#"]}
        described = self.described(self.baked("a.px", px(parts, colours=KNIGHT, pivot="1,2", crown="2,0")))
        self.assertEqual(described["pivot"], [1, 2])
        self.assertEqual(described["part_pivots"], {"arm": [3, 1]})
        self.assertEqual(described["crown"], [2, 0])
        self.assertEqual(described["eyes"], {"head": [[0, 0], [2, 0], [2, 3]]}, "by part, row by row")


class Reading(Sheets):
    def refused(self, text: str) -> str:
        """What is said of the source [text], which cannot be used."""
        source = self.source("a.px", text)
        with self.assertRaises(art.ArtError) as raised:
            art.bake_file(source, self.deepglow)
        problems = self.lint()
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("a.px: malformed: ", problems[0], "the lint names the file")
        self.assertTrue(problems[0].endswith(str(raised.exception).partition("a.px: ")[2]))
        return problems[0].partition("malformed: ")[2]

    def test_a_malformed_source_is_refused(self) -> None:
        # Lines 1 to 3 are the category, the size and the palette; the colours are 4 to 7, the
        # part's header is 9 and its first row 10.
        sound = px(["#+", "l."])
        for text, said in (
            (sound.replace("category = fx\n", ""), "missing header field `category`"),
            (sound.replace("= fx", "= dragon"), "unknown category `dragon`"),
            (sound.replace("2x2", "2"), "size `2` is not `<width>x<height>`"),
            (sound.replace("2x2", "0x2"), "size `0x2` is not `<width>x<height>`"),
            (sound.replace("palette = deepglow\n", ""), "no `palette = deepglow` line"),
            (sound.replace("= mid", "= middling"), "line 5: `middling` is not a colour"),
            (sound.replace("colour + =", "colour # ="), "line 5: the symbol `#` is given a colour twice"),
            (sound.replace("colour + =", "colour . ="), "line 5: `.` is transparent"),
            (sound.replace("colour + = mid\n", ""), "line 9: symbol `+` at column 2 has no `colour` line"),
            (sound.replace("size =", "sise ="), "line 2: unknown header field `sise`"),
            (sound.replace("size =", "category = fx\nsize ="), "line 2: header field `category` is given twice"),
            (sound.replace("size = 2x2", "size 2x2"), "line 2: expected `key = value`"),
            (sound.partition("[body]")[0], "no parts"),
            (sound + "[body]\n##\n##\n", "line 12: duplicate part name `body`"),
            (px(["#+", "l"], size="2x2"), "part `body`: ragged rows (lengths [1, 2])"),
            (px(["#+"], size="2x2"), "part `body`: grid is 2x1, the header says 2x2"),
            (px(["#+", "l."], pivot="2,0"), "pivot 2,0 is outside the 2x2 canvas"),
            (px(["#+", "l."], crown="0,2"), "crown 0,2 is outside the 2x2 canvas"),
            (px({"arm] pivot=2,0": ["#+", "l."]}), "part `arm`: pivot 2,0 is outside the 2x2 canvas"),
            (px({"arm] pivot=two": ["#+", "l."]}), "part `arm`: pivot `two` is not `<x>,<y>`"),
        ):
            self.assertTrue(self.refused(text).startswith(said), f"{said}: {self.refused(text)}")

    def test_a_mistake_in_the_colour_list_is_named_by_its_line(self) -> None:
        for text, number in (
            ("0b0a14 fill\n1a1a2e mid\nff7a2c fill\n", 3),
            ("0b0a14 fill\n1a1a2e mid\n0b0a14 dark\n", 3),
            ("0b0a14 fill\nff7a2c\n", 2),
            ("0b0a14 fill\n1a1a2e mid\nzz7a2c knight\n", 3),
        ):
            self.list_path.write_text(text, encoding="utf-8")
            with self.assertRaises(art.ArtError) as raised:
                art.load_colour_list(self.list_path)
            self.assertIn(f"deepglow.txt:{number}: ", str(raised.exception))
            self.assertEqual(self.lint(), [str(raised.exception)])


class APng(unittest.TestCase):
    """decode_png reads Godot's screenshots too, whose rows are filtered."""

    # Two pixels a row, and a row for each of the five ways to filter one.
    ROWS = [bytes((row * 37 + i * 91) % 256 for i in range(8)) for row in range(5)]

    @staticmethod
    def filtered(kind: int, row: bytes, above: bytes) -> bytes:
        """[row] as a PNG that filters it the [kind]th way holds it."""
        out = [kind]
        for i, byte in enumerate(row):
            left, up, corner = (row[i - 4], above[i], above[i - 4]) if i >= 4 else (0, above[i], 0)
            guess = left + up - corner
            nearest = min((left, up, corner), key=lambda near: abs(guess - near))
            out.append((byte - (0, left, up, (left + up) // 2, nearest)[kind]) % 256)
        return bytes(out)

    def test_a_row_filtered_any_way_is_read(self) -> None:
        for first in range(5):
            above, lines = bytes(8), b""
            for number, row in enumerate(self.ROWS):
                lines += self.filtered((first + number) % 5, row, above)
                above = row
            self.assertEqual(art.decode_png(art.pack_png(2, 5, lines)), (2, 5, b"".join(self.ROWS)))

    def test_one_that_cannot_be_read_is_refused(self) -> None:
        sound = art.encode_png(2, 5, b"".join(self.ROWS))
        header = sound.index(b"IHDR") + 4
        for what, data in (
            ("not a PNG file", b"GIF89a"),
            ("truncated or corrupt", sound[: header + 5]),
            ("not 8-bit RGBA", sound[: header + 9] + b"\x02" + sound[header + 10 :]),
            ("image data is corrupt", sound[: sound.index(b"IDAT") + 12]),
            ("wrong length", art.pack_png(2, 6, b"".join(b"\x00" + row for row in self.ROWS))),
            ("unknown row filter 5", art.pack_png(2, 1, b"\x05" + self.ROWS[0])),
        ):
            with self.assertRaises(art.ArtError) as raised:
                art.decode_png(data)
            self.assertIn(what, str(raised.exception))


class TheGames(Sheets):
    """What the lint, which the `art` step runs on the game's own sheets, does not ask."""

    def test_every_colour_past_the_styles_own_belongs_to_something(self) -> None:
        # The style's own end with the UI's three greys (docs/style-bible.md).
        names = list(self.deepglow)
        after = names[names.index("faint") + 1 :]
        owners = {"hat"}
        for folder in ("data/cosmetics/*.tres", "data/pets/*.tres", "assets/sprites/keepers/*.px"):
            owners |= {path.stem for path in shell.ROOT.glob(folder)}
        self.assertEqual({re.sub("_(hot|dim)$", "", name) for name in after} - owners, set())

    def test_every_hero_blinks_but_the_tinker_who_wears_goggles(self) -> None:
        sheets = (shell.ROOT / "assets" / "sprites" / "heroes").glob("*.px")
        drawn = {sheet.stem: art.parse_px(sheet.read_text(encoding="utf-8")) for sheet in sheets}
        heroes = {name: own for name, own in drawn.items() if own.category == "hero"}
        classes = (shell.ROOT / "data" / "heroes").glob("*.tres")
        themselves = {path.stem for path in classes if "\nlooks_like = " not in path.read_text(encoding="utf-8")}
        self.assertEqual(themselves - set(heroes), set(), "drawn as themselves, with no figure")
        self.assertEqual([name for name, own in heroes.items() if not art.eye_pixels(own)], ["tinker"])
