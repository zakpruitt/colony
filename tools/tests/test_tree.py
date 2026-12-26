"""devkit/tree.py: which files a tree holds, and a script's code and comments apart."""

from __future__ import annotations

import tokenize
import unittest

from devkit.tree import Tree, comments, without_strings
from tests.support import TempRepo


class ATree(TempRepo):
    def test_it_holds_what_git_does_and_what_it_will(self) -> None:
        self.track("game/one.gd", "extends Node\n")
        self.track("game/gone.gd", "extends Node\n")
        self.track(".gitignore", "*.log\n")
        self.track("addons/gut/gut.gd", "extends Node\n")
        (self.root / "game" / "gone.gd").unlink()
        self.write("game/new.gd", "extends Node\n")
        self.write("game/run.log", "")
        tree = Tree.at(self.root)
        self.assertEqual(
            tree.files,
            sorted([".gitignore", "addons/gut/gut.gd", "addons/gut/gut.gd.uid", "game/gone.gd.uid"]
                   + ["game/new.gd", "game/one.gd", "game/one.gd.uid"]),
            "not one deleted, nor one git ignores",
        )
        self.assertEqual(tree.scripts, ["game/new.gd", "game/one.gd"], "none of addons/")
        self.assertIn("game/one.gd", tree.tracked)
        self.assertNotIn("game/new.gd", tree.tracked)
        self.assertEqual(tree.text("game/new.gd"), "extends Node\n")

    def test_folders_and_scripts_of_it(self) -> None:
        tree = Tree({path: "" for path in ("game/hud/a.gd", "game/main.gd", "sim/b.gd", "game/c.tres")})
        self.assertEqual(tree.scripts_under("game/hud/", "game/main.gd"), ["game/hud/a.gd", "game/main.gd"])
        self.assertTrue(tree.has("game/c.tres"))
        self.assertFalse(tree.has("game/d.gd"))

    def test_what_a_script_extends(self) -> None:
        tree = Tree(
            {
                "tests/colony_test.gd": "class_name ColonyTest\nextends GutTest\n",
                "tests/a_fixture.gd": "extends ColonyTest\n",
                "tests/test_a.gd": '## A test.\nextends "res://tests/a_fixture.gd"\n',
                "tests/round.gd": 'extends "res://tests/round.gd"\n',
            }
        )
        self.assertEqual(
            list(tree.lineage("tests/test_a.gd")),
            ["tests/test_a.gd", "tests/a_fixture.gd", "tests/colony_test.gd"],
        )
        self.assertEqual(list(tree.lineage("tests/round.gd")), ["tests/round.gd"], "and it ends")


class CodeAndComments(unittest.TestCase):
    TEXT = (
        "extends Node\n"
        "## A thing held to\n"
        "## what it says.\n"
        'var a: String = "# no comment \\" #"  # but this is\n'
        "\n"
        "# Another.\n"
    )

    def test_code_keeps_its_lines_without_comments(self) -> None:
        tree = Tree({"a.gd": self.TEXT})
        lines = tree.code("a.gd").split("\n")
        self.assertEqual(lines[0:3], ["extends Node", "", ""])
        self.assertEqual(lines[3], 'var a: String = "# no comment \\" #"  ')
        self.assertEqual(lines[4:], ["", ""])

    def test_comments_are_read_whole(self) -> None:
        self.assertEqual(
            comments("a.gd", self.TEXT),
            [(2, "A thing held to what it says."), (4, "but this is"), (6, "Another.")],
        )
        self.assertEqual(comments("a.gd", "# First line.\n"), [(1, "First line.")])
        python = 'X = "# no"  # yes\n# one\n# more\n'
        self.assertEqual(comments("a.py", python), [(1, "yes"), (2, "one more")])
        with self.assertRaises((tokenize.TokenError, SyntaxError)):
            comments("a.py", 'X = """never closed\n')

    def test_strings_are_emptied(self) -> None:
        told = without_strings("Input('a \\' b', \"Node\") + Time")
        self.assertEqual(told, 'Input("", "") + Time')
