"""Acceptance test for spec 190 (room in the expedition), R4.

The test builds a small git repository of made-up scripts in a temporary folder and runs the
harness step's caps on it, then runs them on the real tree.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import contextlib
import io
import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

PATH = "sim/expedition/expedition.gd"
# The expedition's caps: its public methods and its lines.
MOST_METHODS = 16
MOST_LINES = 800
# What it may hold after the spec, well under both.
HOLDS_METHODS = 13
HOLDS_LINES = 750
# The two classes moved out of it, and the most public methods each may have.
MOVED = ("sim/expedition/chambers.gd", "sim/expedition/quest_work.gd")
MOVED_MOST = 12


def script(public: int, static: int = 0, padding: int = 0) -> str:
    """A script with this many public and static functions, then [padding] more lines."""
    text = "extends RefCounted\n"
    for n in range(public):
        text += f"\n\nfunc asked_{n}() -> void:\n\tpass\n"
    for n in range(static):
        text += f"\n\nstatic func made_{n}() -> int:\n\treturn 0\n"
    return text + "var a: int = 1\n" * padding


def lines_of(text: str) -> int:
    return len(text.splitlines())


class Room(TempTree):
    def fails_the_step(self) -> None:
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)

    def test_r4_an_expedition_over_its_methods_fails(self) -> None:
        self.write(PATH, script(MOST_METHODS + 1))
        problems = dev.cap_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(PATH, problems[0])
        self.assertIn(f"{MOST_METHODS + 1} public methods", problems[0])
        self.assertIn(f"held to {MOST_METHODS}", problems[0], "the cap is named")
        self.fails_the_step()
        self.write(PATH, script(MOST_METHODS, static=3))
        self.assertEqual(dev.cap_problems(self.root), [], "at the cap it passes")

    def test_r4_an_expedition_over_its_lines_fails(self) -> None:
        short = script(1)
        self.write(PATH, script(1, padding=MOST_LINES + 1 - lines_of(short)))
        problems = dev.cap_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(f"{MOST_LINES + 1} lines", problems[0])
        self.assertIn(f"held to {MOST_LINES}", problems[0], "the cap is named")
        self.fails_the_step()
        self.write(PATH, script(1, padding=MOST_LINES - lines_of(short)))
        self.assertEqual(dev.cap_problems(self.root), [], "at the cap it passes")

    def test_r4_the_caps_leave_room_over_what_it_holds(self) -> None:
        self.assertIn((PATH, dev.PUBLIC_METHODS, MOST_METHODS), dev.CAPS, "a row holds its methods")
        self.assertIn((PATH, dev.LINES, MOST_LINES), dev.CAPS, "and a row its lines")
        self.assertLess(MOST_METHODS, dev.MAX_PUBLIC_METHODS - dev.PUBLIC_METHODS_WARNING)
        self.assertLess(MOST_LINES, 900, "under what it could hold before")

    def test_r4_the_expedition_has_room(self) -> None:
        text = (TOOLS.parent / PATH).read_text(encoding="utf-8")
        self.assertLessEqual(dev.public_methods(text), HOLDS_METHODS, "public methods")
        self.assertLessEqual(lines_of(text), HOLDS_LINES, "lines")
        self.assertEqual([p for p in dev.cap_problems() if p.startswith(PATH)], [])
        warned = [w for w in dev.cap_warnings() if w.startswith(PATH)]
        self.assertEqual(warned, [], "it is not near a cap")
        for moved in MOVED:
            text = (TOOLS.parent / moved).read_text(encoding="utf-8")
            self.assertLessEqual(dev.public_methods(text), MOVED_MOST, moved)


if __name__ == "__main__":
    unittest.main()
