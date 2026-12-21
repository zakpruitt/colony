"""Acceptance tests for spec 236 (character skins), R1: a skin's sheet is held to its class's
sheet by the art lint, and R4: under game/ only HeroLooks builds a hero sheet's path.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import re
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import art  # noqa: E402
import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

ROOT = TOOLS.parent
ASSETS = ROOT / "assets"
SKINS = ASSETS / "sprites" / "cosmetics" / "skins"
COSMETICS = ROOT / "data" / "cosmetics"
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"

# A made-up class's sheet: 6x6, a body and a head with an eye, its crown on the head.
CLASS_BODY = ["......", "......", "......", "..##..", "..##..", "..##.."]
CLASS_HEAD = ["..oo..", ".####.", ".#E#..", "......", "......", "......"]


def sheet_text(
    head: list[str] | None = None,
    skin_of: str | None = None,
    category: str = "fx",
    body: list[str] | None = None,
    size: str = "6x6",
    pivot: str = "2,5",
    head_pivot: str = "2,3",
    crown: str = "2,0",
    colours: list[str] | None = None,
    order: tuple[str, str] = ("body", "head"),
) -> str:
    """A sheet's source: the made-up class's, or with [skin_of] a skin of it, with whatever is
    given in place of the class's own. A hero's sheet by its folder, an `fx` by its category (a
    real one is a 32x32 `hero`, which the lint holds it to apart)."""
    lines = [f"category = {category}", f"size = {size}", "palette = deepglow"]
    if skin_of is not None:
        lines.append(f"class = {skin_of}")
    lines += [f"pivot = {pivot}", f"crown = {crown}"]
    lines += colours or [
        "colour # = fill",
        "colour o = knight",
        "colour E = knight_hot",
        "colour O = knight_hot",
    ]
    grids = {"body": body or CLASS_BODY, "head": head or CLASS_HEAD}
    for name in order:
        header = f"[{name}] pivot={head_pivot}" if name == "head" else f"[{name}]"
        lines += ["", header, *grids[name]]
    return "\n".join(lines) + "\n"


class SkinsTestCase(unittest.TestCase):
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

    def skin(self, name: str, text: str) -> Path:
        return self.baked(f"sprites/cosmetics/skins/{name}.px", text)

    def lint(self) -> list[str]:
        return art.lint(self.assets, self.list_path)

    def assert_problem(self, problems: list[str], file_name: str, words: str) -> None:
        matching = [p for p in problems if file_name in p and words in p.lower()]
        self.assertTrue(matching, f"no problem names {file_name} and says '{words}': {problems}")


class TestR1ASkinIsASheetWithTheClasssRig(SkinsTestCase):
    def test_r1_the_lint_holds_a_skin_to_its_class(self) -> None:
        self.baked("sprites/heroes/knight.px", sheet_text())
        redrawn = ["..O...", ".####.", ".#E#o.", "......", "......", "......"]
        self.skin("good", sheet_text(redrawn, skin_of="knight", colours=[
            "colour # = fill", "colour o = knight", "colour E = knight_hot", "colour O = knight_hot",
        ]))
        self.skin("classless", sheet_text(redrawn))
        self.skin("unknown", sheet_text(redrawn, skin_of="jester"))
        self.skin("item", sheet_text(redrawn, skin_of="knight", category="ui"))
        self.skin("wider", sheet_text(
            [row + "." for row in redrawn], skin_of="knight", size="7x6",
            body=[row + "." for row in CLASS_BODY],
        ))
        self.skin("reordered", sheet_text(redrawn, skin_of="knight", order=("head", "body")))
        self.skin("moved", sheet_text(redrawn, skin_of="knight", pivot="3,5"))
        self.skin("turned", sheet_text(redrawn, skin_of="knight", head_pivot="2,2"))
        self.skin("crowned", sheet_text(redrawn, skin_of="knight", crown="3,0"))
        blind = ["..oo..", ".####.", ".###..", "......", "......", "......"]
        self.skin("blind", sheet_text(blind, skin_of="knight"))
        squint = ["..oo..", ".####.", ".##E..", "......", "......", "......"]
        self.skin("squint", sheet_text(squint, skin_of="knight"))
        self.skin("magely", sheet_text(redrawn, skin_of="knight", colours=[
            "colour # = fill", "colour o = mage", "colour E = knight_hot", "colour O = knight_hot",
        ]))
        self.skin("shaded", sheet_text(redrawn, skin_of="knight", colours=[
            "colour # = mid", "colour o = knight", "colour E = knight_hot", "colour O = knight_hot",
        ]))
        self.skin("dim", sheet_text(redrawn, skin_of="knight", colours=[
            "colour # = fill", "colour o = knight_dim", "colour E = knight_hot", "colour O = knight",
        ]))
        problems = self.lint()
        self.assertFalse([p for p in problems if "/good.px" in p], f"a sound skin passes: {problems}")
        self.assertFalse([p for p in problems if "/dim.px" in p], f"the class's dim is its tone: {problems}")
        self.assert_problem(problems, "classless.px", "no `class = <id>`")
        self.assert_problem(problems, "unknown.px", "no sheet for class `jester`")
        self.assert_problem(problems, "item.px", "category `ui`")
        self.assert_problem(problems, "wider.px", "canvas")
        self.assert_problem(problems, "reordered.px", "parts")
        self.assert_problem(problems, "moved.px", "pivot 3,5")
        self.assert_problem(problems, "turned.px", "part `head`'s pivot")
        self.assert_problem(problems, "crowned.px", "crown 3,0")
        self.assert_problem(problems, "blind.px", "eyes")
        self.assert_problem(problems, "squint.px", "eyes")
        self.assert_problem(problems, "magely.px", "drawn in mage")
        self.assert_problem(problems, "shaded.px", "drawn in mid")

    def test_r1_a_skins_class_is_its_cosmetics(self) -> None:
        self.baked("sprites/heroes/knight.px", sheet_text())
        self.baked("sprites/heroes/mage.px", sheet_text())
        cosmetics = self.root / "data" / "cosmetics"
        cosmetics.mkdir(parents=True)
        for name, hero_class in (("kept", "knight"), ("crossed", "mage")):
            self.skin(name, sheet_text(skin_of="knight"))
            (cosmetics / f"{name}.tres").write_text(
                f'[resource]\nid = &"{name}"\nkind = 3\nhero_class = &"{hero_class}"\n',
                encoding="utf-8",
            )
        self.skin("unlisted", sheet_text(skin_of="knight"))
        problems = self.lint()
        self.assertFalse([p for p in problems if "kept" in p], f"the same class passes: {problems}")
        self.assert_problem(problems, "crossed.px", "its cosmetic's hero_class is `mage`")
        self.assert_problem(problems, "unlisted.px", "no cosmetic")

    def test_r1_a_skin_names_a_class(self) -> None:
        self.assertIn("class", art.KNOWN_FIELDS)
        sprite = art.parse_px(sheet_text(skin_of="knight"), self.deepglow)
        self.assertEqual(sprite.skin_of, "knight")
        self.assertIsNone(art.parse_px(sheet_text(), self.deepglow).skin_of)

    def test_r1_the_games_skins_pass_and_name_their_cosmetics_class(self) -> None:
        sources = sorted(SKINS.glob("*.px"))
        names = [source.stem for source in sources]
        for named in ("knight_warden", "mage_stargazer"):
            self.assertIn(named, names, "the first two skins")
        for source in sources:
            sprite = art.parse_px(source.read_text(encoding="utf-8"))
            cosmetic = (COSMETICS / f"{source.stem}.tres").read_text(encoding="utf-8")
            hero_class = re.search(r'^hero_class = &"(\w+)"', cosmetic, re.MULTILINE)
            self.assertIsNotNone(hero_class, f"{source.stem}: a cosmetic of that id")
            self.assertEqual(sprite.skin_of, hero_class.group(1), f"{source.stem}: its class")
            self.assertIn("kind = 3", cosmetic, f"{source.stem}: a skin")
        problems = [p for p in art.lint(ASSETS) if "skins" in p]
        self.assertEqual(problems, [])


# A script that asks HeroLooks for a sheet, and names a hero's sheet's folder in comments alone.
ASKS = (
    "class_name Thing\n"
    "extends Node2D\n"
    "## Never builds res://assets/sprites/heroes/knight.png itself.\n"
    "\n"
    "\n"
    "func sheet(looks: HeroLooks, class_id: StringName) -> String:\n"
    "\treturn looks.sheet_of(class_id)  # not CharacterSprite.HEROES_DIR + \"/\"\n"
)
# One that builds a hero sheet's path on lines 6, 7, 8 and 9.
BUILDS = (
    "class_name Thing\n"
    "extends Node2D\n"
    "\n"
    "\n"
    "func sheet(class_id: StringName, skin: StringName) -> String:\n"
    "\tvar own: String = \"%s/%s.png\" % [CharacterSprite.HEROES_DIR, class_id]\n"
    "\tvar worn: String = CosmeticDef.SKINS_DIR.path_join(skin + \".png\")\n"
    "\tvar plain: String = \"res://assets/sprites/heroes/knight.png\"\n"
    "\treturn own + worn + plain + \"res://assets/sprites/cosmetics/skins/%s.png\" % skin\n"
)
# One that dodges a pattern of the address on lines 6, 7, 8 and 9: the folder kept in a variable, the
# folder spelled out and joined, a skin's sheet asked of its definition, and the folder handed on.
DODGES = (
    "class_name Thing\n"
    "extends Node2D\n"
    "\n"
    "\n"
    "func sheet(class_id: StringName, skin: StringName) -> String:\n"
    "\tvar folder: String = CharacterSprite.HEROES_DIR\n"
    "\tvar spelled: String = \"res://assets/sprites/heroes\" + \"/\" + class_id\n"
    "\tvar worn: String = Content.cosmetic(skin).skin_sheet()\n"
    "\treturn folder + spelled + worn + _join(CosmeticDef.SKINS_DIR)\n"
)
# The constants' own lines, which name the folders and build nothing.
CONSTANTS = (
    "class_name Thing\n"
    "extends Node2D\n"
    "\n"
    'const HEROES_DIR: String = "res://assets/sprites/heroes"\n'
    'const SKINS_DIR: String = "res://assets/sprites/cosmetics/skins"\n'
)
DRAWERS = (
    "game/entities/character_sprite.gd",
    "game/ui/hero_portrait.gd",
    "game/ui/windows/hero_looks_page.gd",
    "game/art/gallery.gd",
    "game/world/a_new_view.gd",
)
ELSEWHERE = ("game/art/hero_looks.gd", "tools/godot/a_tool.gd", "tests/unit/a_test.gd")


class TestR4OneAnswerForWhichSheet(TempTree):
    def test_r4_a_script_that_builds_a_hero_sheets_path_fails(self) -> None:
        for script in DRAWERS:
            self.write(script, ASKS)
        for script in ELSEWHERE:
            self.write(script, BUILDS)
        found = [p for p in dev.rule_problems(self.root) if "hero's sheet" in p]
        self.assertEqual(found, [], "HeroLooks, and scripts outside game/")

        for script in DRAWERS:
            self.write(script, BUILDS)
            problems = sorted(p for p in dev.rule_problems(self.root) if "hero's sheet" in p)
            self.assertEqual(len(problems), 4, problems)
            for problem, line in zip(problems, (6, 7, 8, 9)):
                self.assertIn(f"{script}:{line}:", problem)
                self.assertIn("HeroLooks.sheet_of", problem)
            self.write(script, ASKS)

    def test_r4_a_dodge_fails_too(self) -> None:
        for script in DRAWERS:
            self.write(script, DODGES)
            problems = sorted(p for p in dev.rule_problems(self.root) if "hero's sheet" in p)
            self.assertEqual(len(problems), 4, problems)
            for problem, line in zip(problems, (6, 7, 8, 9)):
                self.assertIn(f"{script}:{line}:", problem)
            self.write(script, CONSTANTS)
            found = [p for p in dev.rule_problems(self.root) if "hero's sheet" in p]
            self.assertEqual(found, [], "a constant's own line builds nothing")
            self.write(script, ASKS)

    def test_r4_the_home(self) -> None:
        self.assertEqual(dev.SHEET_HOME, "game/art/hero_looks.gd")

    def test_r4_the_game_passes(self) -> None:
        problems = [p for p in dev.rule_problems() if "hero's sheet" in p]
        self.assertEqual(problems, [])


if __name__ == "__main__":
    unittest.main()
