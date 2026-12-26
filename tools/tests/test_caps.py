"""devkit/caps.py: a script over its row of the table is named, and one near gdlint's warned of."""

from __future__ import annotations

import unittest

from devkit import caps
from devkit.caps import Cap
from devkit.tree import Tree

TABLE = {
    "game/a.gd": Cap(lines=10, methods=3),
    "game/looks/base_look.gd": Cap(methods=4),
    "game/looks/*_look.gd": Cap(methods=2),
    "tests/*.gd": Cap(lines=20),
}
THERE = {"game/a.gd": "", "game/looks/base_look.gd": ""}


def lines(count: int) -> str:
    """A script of exactly [count] lines."""
    return "extends RefCounted\n" + "var a: int = 1\n" * (count - 1)


def methods(public: int, private: int = 0, static: int = 0) -> str:
    """A script with this many public, private and static functions."""
    names = [f"func shown_{n}" for n in range(public)] + [f"func _made_{n}" for n in range(private)]
    names += [f"static func word_{n}" for n in range(static)]
    return "extends Node\n" + "".join(f"\n\n{name}() -> void:\n\tpass\n" for name in names)


class Caps(unittest.TestCase):
    def problems(self, **scripts: str) -> list[str]:
        return caps.problems(Tree({**THERE, **scripts}), TABLE)

    def test_at_its_caps_a_script_passes(self) -> None:
        # Private and static functions are not counted, as gdlint does not count them.
        self.assertEqual(self.problems(**{"game/a.gd": lines(10)}), [])
        self.assertEqual(self.problems(**{"game/a.gd": "func a() -> void:\n" * 3}), [])
        self.assertEqual(self.problems(**{"game/looks/new_look.gd": methods(2, 30, 4)}), [])
        self.assertEqual(self.problems(**{"game/other.gd": lines(900)}), [], "no row, no cap")

    def test_over_one_it_is_named_with_its_size_and_the_cap(self) -> None:
        for path, text, size, cap in (
            ("game/a.gd", lines(11), "11 lines", "10"),
            ("game/a.gd", "func a() -> void:\n" * 4, "4 public methods", "3"),
            ("game/looks/new_look.gd", methods(3), "3 public methods", "2"),
            ("tests/unit/deep/test_a.gd", lines(21), "21 lines", "20"),
        ):
            with self.subTest(path=path, size=size):
                problems = self.problems(**{path: text})
                self.assertEqual(len(problems), 1, problems)
                self.assertTrue(problems[0].startswith(f"{path}: {size}"), problems[0])
                self.assertIn(f"held to {cap}:", problems[0])

    def test_a_row_that_says_no_number_keeps_clear_of_gdlint_s(self) -> None:
        clear = Tree({"a.gd": lines(caps.LINT_LINES - caps.LINES_WARNING - 1)})
        near = Tree({"a.gd": lines(caps.LINT_LINES - caps.LINES_WARNING)})
        for tree, count in ((clear, 0), (near, 1)):
            self.assertEqual(len(caps.problems(tree, {"a.gd": Cap()})), count)
            self.assertEqual(len(caps.warnings(tree)), count, "what the warnings call near")

    def test_a_script_s_own_row_is_its_only_one(self) -> None:
        self.assertEqual(self.problems(**{"game/looks/base_look.gd": methods(4)}), [])
        self.assertEqual(len(self.problems(**{"game/looks/base_look.gd": methods(5)})), 1)

    def test_a_row_whose_script_is_gone_is_named(self) -> None:
        tree = Tree({"game/a.gd": ""})
        problems = caps.problems(tree, TABLE)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/looks/base_look.gd", problems[0], "and a row for many may hold none")

    def test_near_gdlint_s_caps_a_script_is_warned_of(self) -> None:
        tree = Tree(
            {
                "game/big.gd": lines(caps.LINT_LINES - caps.LINES_WARNING),
                "game/less.gd": lines(caps.LINT_LINES - caps.LINES_WARNING - 1),
                "sim/wide.gd": methods(caps.LINT_METHODS - caps.METHODS_WARNING),
                "sim/narrow.gd": methods(caps.LINT_METHODS - caps.METHODS_WARNING - 1, private=9),
            }
        )
        named = [warning.split(":")[0] for warning in caps.warnings(tree)]
        self.assertEqual(sorted(named), ["game/big.gd", "sim/wide.gd"])
