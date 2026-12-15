"""Acceptance tests for spec 233 (hats): the art lint's rules for a hero's crown and a hat's sheet.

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
HEROES = ASSETS / "sprites" / "heroes"
HATS = ASSETS / "sprites" / "cosmetics" / "hats"
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"
CLASSES = ["knight", "mage", "rogue", "cleric", "ranger", "bard", "tinker", "witch_doctor"]

HERO_HEAD = [
    "....",
    ".##.",
    "....",
    "....",
]
HAT_ROWS = [
    "..o..",
    ".#O#.",
    "#ddd#",
]


def hero_text(crown: str | None) -> str:
    """A 4x4 sheet with a head part, its crown given or not: a hero's by its folder (a real one
    is 32x32, which the lint holds it to apart)."""
    lines = ["category = fx", "size = 4x4", "palette = deepglow"]
    if crown is not None:
        lines.append(f"crown = {crown}")
    lines += ["colour # = fill", "", "[body]", "....", "....", "####", "####"]
    lines += ["", "[head]", *HERO_HEAD]
    return "\n".join(lines) + "\n"


def hat_text(
    rows: list[str] | None = None,
    category: str = "hat",
    pivot: str | None = None,
    colours: list[str] | None = None,
    parts: int = 1,
) -> str:
    """A hat's source: [rows] (a 5x3 hat by default) in the hat's colours unless told otherwise."""
    rows = HAT_ROWS if rows is None else rows
    lines = [f"category = {category}", f"size = {len(rows[0])}x{len(rows)}", "palette = deepglow"]
    if pivot is not None:
        lines.append(f"pivot = {pivot}")
    lines += colours or [
        "colour # = fill",
        "colour o = hat",
        "colour O = hat_hot",
        "colour d = hat_dim",
    ]
    for index in range(parts):
        lines += ["", f"[part{index}]", *rows]
    return "\n".join(lines) + "\n"


class HatsTestCase(unittest.TestCase):
    """A made-up tree: assets/sprites/ for the sheets, style/ holding a copy of the game's list."""

    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.assets = self.root / "assets"
        self.list_path = self.root / "style" / "deepglow.txt"
        self.list_path.parent.mkdir(parents=True)
        shutil.copyfile(DEEPGLOW_PATH, self.list_path)
        self.deepglow = art.load_colour_list(self.list_path)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def baked(self, relative: str, text: str) -> Path:
        source = self.assets / relative
        source.parent.mkdir(parents=True, exist_ok=True)
        source.write_text(text, encoding="utf-8", newline="\n")
        art.bake_file(source, self.deepglow)
        return source

    def lint(self) -> list[str]:
        return art.lint(self.assets, self.list_path)

    def assert_problem(self, problems: list[str], file_name: str, words: str) -> None:
        matching = [p for p in problems if file_name in p and words in p.lower()]
        self.assertTrue(matching, f"no problem names {file_name} and says '{words}': {problems}")


class TestR1ACrownOnEveryHead(HatsTestCase):
    def test_r1_every_hero_sheet_has_a_crown_over_its_head(self) -> None:
        for class_id in CLASSES:
            source = HEROES / f"{class_id}.px"
            sprite = art.parse_px(source.read_text(encoding="utf-8"))
            described = json.loads(source.with_suffix(".json").read_text(encoding="utf-8"))
            self.assertIn("crown", described, f"{class_id}'s .json has a crown")
            self.assertEqual(described["crown"], list(sprite.crown), f"{class_id}: baked from the .px")
            x, y = described["crown"]
            head = next(rows for name, rows in sprite.parts if name == "head")
            self.assertNotEqual(head[y][x], art.TRANSPARENT, f"{class_id}: a pixel of its head")

    def test_r1_the_lint_holds_a_hero_sheet_to_its_crown(self) -> None:
        self.baked("sprites/heroes/good.px", hero_text("1,1"))
        self.baked("sprites/heroes/bare.px", hero_text(None))
        self.baked("sprites/heroes/astray.px", hero_text("3,1"))
        problems = self.lint()
        self.assert_problem(problems, "bare.px", "no `crown = x,y`")
        self.assert_problem(problems, "astray.px", "outside the columns of its `head`")
        self.assertFalse([p for p in problems if "good" in p], f"a sound crown passes: {problems}")
        # Below the head's pixels, in one of its columns: the rule is the columns.
        self.baked("sprites/heroes/good.px", hero_text("2,3"))
        self.assertFalse([p for p in self.lint() if "good" in p], "a column of the head passes")
        bare = json.loads((self.assets / "sprites/heroes/bare.json").read_text(encoding="utf-8"))
        self.assertNotIn("crown", bare, "no crown given, none baked")
        good = json.loads((self.assets / "sprites/heroes/good.json").read_text(encoding="utf-8"))
        self.assertEqual(good["crown"], [2, 3], "the crown baked")

    def test_r1_a_crown_outside_the_canvas_is_malformed(self) -> None:
        with self.assertRaises(art.ArtError) as raised:
            art.parse_px(hero_text("4,1"), self.deepglow)
        self.assertIn("crown 4,1 is outside the 4x4 canvas", str(raised.exception))


class TestR2AHatIsASheet(HatsTestCase):
    def test_r2_the_games_hats_pass(self) -> None:
        sources = sorted(HATS.glob("*.px"))
        self.assertEqual(
            [source.stem for source in sources],
            sorted(["wide_brim", "crown", "horned_helm", "mushroom_cap"]),
            "the four hats",
        )
        allowed = {self.deepglow[name] for name in art.HAT_COLOURS}
        for source in sources:
            sprite = art.parse_px(source.read_text(encoding="utf-8"))
            self.assertEqual(sprite.category, "hat", source.name)
            self.assertEqual(len(sprite.parts), 1, f"{source.name}: one part")
            self.assertLessEqual((sprite.width, sprite.height), (16, 12), source.name)
            self.assertLessEqual(sprite.height, 12, source.name)
            self.assertEqual(sprite.pivot, (sprite.width // 2, sprite.height - 1), source.name)
            self.assertTrue(set(sprite.colours.values()) <= allowed, f"{source.name}'s colours")
            self.assertEqual(art.style_problems(sprite, self.deepglow), [], source.name)
        self.assertEqual(
            [name for name in art.HAT_COLOURS if name.startswith("hat")],
            ["hat", "hat_hot", "hat_dim"],
            "a tone named hat",
        )

    def test_r2_the_lint_holds_a_hat_to_its_shape_and_colours(self) -> None:
        folder = "sprites/cosmetics/hats"
        self.baked(f"{folder}/good.px", hat_text())
        self.baked(f"{folder}/wide.px", hat_text(["o" * 17] * 3))
        self.baked(f"{folder}/tall.px", hat_text(["ooo"] * 13))
        self.baked(f"{folder}/two.px", hat_text(parts=2))
        self.baked(f"{folder}/aside.px", hat_text(pivot="0,2"))
        self.baked(f"{folder}/raised.px", hat_text(pivot="2,1"))
        self.baked(
            f"{folder}/knightly.px",
            hat_text(colours=["colour # = fill", "colour o = knight", "colour O = hat_hot",
                              "colour d = hat_dim"]),
        )
        self.baked(f"{folder}/item.px", hat_text(category="fx"))
        self.baked(
            f"{folder}/shaded.px",
            hat_text(["#+#", "ooo"], colours=["colour # = fill", "colour + = mid", "colour o = hat"]),
        )
        problems = self.lint()
        self.assertFalse([p for p in problems if "good" in p], f"a sound hat passes: {problems}")
        self.assert_problem(problems, "wide.px", "over 16x12")
        self.assert_problem(problems, "tall.px", "over 16x12")
        self.assert_problem(problems, "two.px", "a hat is one")
        self.assert_problem(problems, "aside.px", "not the middle of its base")
        self.assert_problem(problems, "raised.px", "not the middle of its base")
        self.assert_problem(problems, "knightly.px", "drawn in knight")
        self.assert_problem(problems, "item.px", "every sheet there is a `hat`")
        self.assert_problem(problems, "shaded.px", "drawn in mid")


if __name__ == "__main__":
    unittest.main()
