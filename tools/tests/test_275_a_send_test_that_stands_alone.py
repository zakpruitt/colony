"""Acceptance test for spec 275 (a send test that stands alone), R3: the `harness` step fails on
a test script that reaches into Content's lists (`Content._ids`, `Content._defs`) itself rather
than through ColonyTest._put_content, which lists a kind again as Content does on loading. A test
that built a kind's ids itself left them in another order for every later script of its process.

The test builds a small git repository of made-up scripts in a temporary folder and runs the
harness step's rules on it.

Run: python -m unittest discover tools/tests   (the `tools` check step runs it too)
"""

from __future__ import annotations

import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

BASE = (
    "class_name ColonyTest\n"
    "extends GutTest\n"
    "\n"
    "\n"
    "static func _put_content(kind: Content.Kind, key: StringName, def: Resource) -> void:\n"
    "\tContent._defs[kind][key] = def\n"
    "\tContent._ids[kind] = Content._listed(Content._defs[kind], Content.Order.BY_ID)\n"
)
# A test that puts a trip in and takes it out through the base; Content._ids named only in a
# comment, and Content._ids_of read.
PLAIN = (
    "extends ColonyTest\n"
    "## Never writes Content._ids itself.\n"
    "\n"
    "\n"
    "func test_a() -> void:\n"
    "\t_put_content(Content.Kind.TRIPS, &\"quick\", TripDef.new())\n"
    "\tassert_eq(Content._ids_of(Content.Kind.TRIPS).size(), 4)\n"
    "\t_put_content(Content.Kind.TRIPS, &\"quick\", null)\n"
)
# One that reaches into the lists on lines 6, 7, 8 and 9, each in another way.
REACHES = (
    "extends ColonyTest\n"
    "\n"
    "\n"
    "func test_a() -> void:\n"
    "\tvar ids: Array[StringName] = []\n"
    "\tContent._ids[Content.Kind.TRIPS] = ids\n"
    "\tContent._defs[Content.Kind.GATES].erase(&\"rubble\")\n"
    "\tvar kept: Array = Content._ids.duplicate()\n"
    "\tassert_true(Content._defs[Content.Kind.TALES].is_empty())\n"
)
TESTS = (
    "tests/acceptance/test_001_a.gd",
    "tests/unit/test_b.gd",
    "tests/support/a_fixture.gd",
)


class ContentListsThroughTheBase(TempTree):
    def test_a_test_reaching_into_contents_lists_fails(self) -> None:
        self.write(dev.CONTENT_PUTTER_HOME, BASE)
        for script in TESTS:
            self.write(script, PLAIN)
        self.write("sim/defs/content.gd", REACHES.replace("extends ColonyTest", "extends RefCounted"))
        self.assertEqual(dev.rule_problems(self.root), [], "through the base, and outside the tests")

        for script in TESTS:
            self.write(script, REACHES)
            problems = sorted(dev.rule_problems(self.root))
            self.assertEqual(len(problems), 4, problems)
            for problem, line in zip(problems, (6, 7, 8, 9)):
                self.assertIn(f"{script}:{line}:", problem)
                self.assertIn("reaches into Content's lists", problem)
                self.assertIn(dev.CONTENT_PUTTER, problem)
            self.write(script, PLAIN)

    def test_the_places(self) -> None:
        self.assertEqual(dev.CONTENT_TESTS_FOLDER, "tests/")
        self.assertEqual(dev.CONTENT_PUTTER_HOME, "tests/colony_test.gd")

    def test_the_game_passes(self) -> None:
        problems = [p for p in dev.rule_problems() if "reaches into Content's lists" in p]
        self.assertEqual(problems, [])


if __name__ == "__main__":
    import unittest

    unittest.main()
