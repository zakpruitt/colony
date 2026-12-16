"""Acceptance tests for spec 240 (a pet at the party's heels), R1: the art lint holds a pet's
sheet to its category, its canvas and its colours.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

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
PETS = ASSETS / "sprites" / "pets"
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"
PET_IDS = ["gloop", "wick", "singe"]

PET_ROWS = [
    "..O..",
    ".#o#.",
    "#####",
    ".d.d.",
]


def pet_text(
    pet_id: str = "gloop",
    rows: list[str] | None = None,
    category: str = "pet",
    colours: list[str] | None = None,
) -> str:
    """A pet's source: [rows] (a 5x4 figure by default) in [pet_id]'s tone unless told otherwise."""
    rows = PET_ROWS if rows is None else rows
    lines = [f"category = {category}", f"size = {len(rows[0])}x{len(rows)}", "palette = deepglow"]
    lines += colours or [
        "colour # = fill",
        f"colour o = {pet_id}",
        f"colour O = {pet_id}_hot",
        f"colour d = {pet_id}_dim",
    ]
    lines += ["", "[rest]", *rows]
    return "\n".join(lines) + "\n"


class PetSheetsTestCase(unittest.TestCase):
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

    def baked(self, name: str, text: str) -> Path:
        source = self.assets / "sprites" / "pets" / name
        source.parent.mkdir(parents=True, exist_ok=True)
        source.write_text(text, encoding="utf-8", newline="\n")
        art.bake_file(source, self.deepglow)
        return source

    def assert_problem(self, problems: list[str], file_name: str, words: str) -> None:
        matching = [p for p in problems if file_name in p and words in p.lower()]
        self.assertTrue(matching, f"no problem names {file_name} and says '{words}': {problems}")


class TestR1ThreeSheets(PetSheetsTestCase):
    def test_r1_the_games_pets_pass(self) -> None:
        deepglow = art.load_colour_list(DEEPGLOW_PATH)
        for pet_id in PET_IDS:
            source = PETS / f"{pet_id}.px"
            sprite = art.parse_px(source.read_text(encoding="utf-8"), deepglow)
            self.assertEqual(sprite.category, "pet", pet_id)
            self.assertLessEqual(sprite.width, 16, pet_id)
            self.assertLessEqual(sprite.height, 16, pet_id)
            self.assertEqual(art.pet_problems(sprite, pet_id, deepglow), [], pet_id)
            for suffix in ("", "_hot", "_dim"):
                self.assertIn(pet_id + suffix, deepglow, "its tone is listed")

    def test_r1_the_lint_holds_a_pet_to_its_canvas_and_colours(self) -> None:
        self.baked("gloop.px", pet_text())
        self.baked("wick.px", pet_text("wick", ["o" * 17] * 3))
        self.baked("singe.px", pet_text("singe", ["#o#"] * 17))
        self.baked("other.px", pet_text("gloop"))
        self.baked("monster.px", pet_text(category="monster_small"))
        self.baked(
            "lent.px",
            pet_text(colours=["colour # = fill", "colour o = knight", "colour O = gloop_hot",
                              "colour d = gloop_dim"]),
        )
        problems = art.lint(self.assets, self.list_path)
        self.assertFalse([p for p in problems if "gloop.px" in p], f"a sound pet passes: {problems}")
        self.assert_problem(problems, "wick.px", "over 16x16")
        self.assert_problem(problems, "singe.px", "over 16x16")
        self.assert_problem(problems, "other.px", "no other, other_hot, other_dim")
        self.assert_problem(problems, "other.px", "drawn in gloop")
        self.assert_problem(problems, "monster.px", "every sheet there is a `pet`")
        self.assert_problem(problems, "lent.px", "drawn in")

    def test_r1_a_pet_outside_its_folder_is_still_held_to_its_canvas(self) -> None:
        source = self.assets / "sprites" / "fx" / "big.px"
        source.parent.mkdir(parents=True)
        source.write_text(pet_text(rows=["o" * 20] * 2), encoding="utf-8", newline="\n")
        art.bake_file(source, self.deepglow)
        problems = art.lint(self.assets, self.list_path)
        self.assert_problem(problems, "big.px", "the most a pet may be")


if __name__ == "__main__":
    unittest.main()
