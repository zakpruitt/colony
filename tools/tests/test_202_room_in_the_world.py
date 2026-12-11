"""Acceptance test for spec 202 (room in the world), R5.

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

WORLD = "game/world/world.gd"
SPRITE = "game/entities/character_sprite.gd"
# The lines each may run to under its cap, and the most it has now.
CAP_LINES = 850
HAS_LINES = {WORLD: 800, SPRITE: 780}
# The public methods each may have under its cap, and the most it has now.
CAP_METHODS = 17
HAS_METHODS = {WORLD: 13, SPRITE: 14}
# The classes moved out of them, which may have no more than MOVED_MOST public methods.
MOVED = (
    "game/world/world_cast.gd",
    "game/world/bolts.gd",
    "game/world/party_feet.gd",
    "game/entities/sprite_look.gd",
    "game/entities/sprite_seat.gd",
    "game/entities/sheet_hulls.gd",
)
MOVED_MOST = 12


def lines(count: int) -> str:
    """A script of this many lines."""
    return "extends Node2D\n" + "var x := 0\n" * (count - 1)


def functions(public: int) -> str:
    """A script with this many public functions."""
    text = "extends Node2D\n"
    for n in range(public):
        text += f"\n\nfunc asked_{n}() -> void:\n\tpass\n"
    return text


class Room(TempTree):
    def _fails(self, path: str, counted: str) -> None:
        problems = dev.cap_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(path, problems[0])
        self.assertIn(counted, problems[0])
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)

    def test_r5_too_many_lines_fail(self) -> None:
        for path in (WORLD, SPRITE):
            with self.subTest(path=path):
                self.write(path, lines(CAP_LINES + 1))
                self._fails(path, f"{CAP_LINES + 1} lines")
                self.write(path, lines(CAP_LINES))
                self.assertEqual(dev.cap_problems(self.root), [], "at the cap it passes")

    def test_r5_too_many_methods_fail(self) -> None:
        for path in (SPRITE, WORLD):
            with self.subTest(path=path):
                self.write(path, functions(CAP_METHODS + 1))
                self._fails(path, f"{CAP_METHODS + 1} public methods")
                self.write(path, functions(CAP_METHODS))
                self.assertEqual(dev.cap_problems(self.root), [], "at the cap it passes")

    def test_r5_the_two_have_room(self) -> None:
        for path in (WORLD, SPRITE):
            self.assertIn((path, dev.LINES, CAP_LINES), dev.CAPS, "a row holds its lines")
            self.assertIn((path, dev.PUBLIC_METHODS, CAP_METHODS), dev.CAPS, "and its methods")
            text = (dev.ROOT / path).read_text(encoding="utf-8")
            self.assertLessEqual(len(text.splitlines()), HAS_LINES[path], f"{path} is short")
            self.assertLessEqual(dev.public_methods(text), HAS_METHODS[path], f"{path}: room")
        held = (WORLD, SPRITE)
        self.assertEqual([p for p in dev.cap_problems() if p.startswith(held)], [])
        warned = [w for w in dev.cap_warnings() if w.startswith(held)]
        self.assertEqual(warned, [], "neither is near a cap")
        for path in MOVED:
            text = (dev.ROOT / path).read_text(encoding="utf-8")
            self.assertLessEqual(dev.public_methods(text), MOVED_MOST, f"{path}: few methods")


if __name__ == "__main__":
    unittest.main()
