"""Acceptance test for spec 199 (room in the frame), R4.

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

# The two pieces of the frame given room, and the most public methods each may have.
HELD = ("game/ui/frame/hero_frame_view.gd", "game/ui/frame/stage_list.gd")
MOST = 17
# What each has now at most, and the lines the stage list may run to.
HAS_AT_MOST = 13
STAGE_LIST = "game/ui/frame/stage_list.gd"
MOST_LINES = 780
# The classes moved out of them, which may have no more than MOVED_MOST public methods.
MOVED = (
    "game/ui/frame/hero_frame_shown.gd",
    "game/ui/frame/stage_scroll.gd",
    "game/ui/frame/stage_layout.gd",
)
MOVED_MOST = 12


def functions(public: int, static: int = 0) -> str:
    """A script with this many public and static functions."""
    text = "extends Control\n"
    for n in range(public):
        text += f"\n\nfunc asked_{n}() -> void:\n\tpass\n"
    for n in range(static):
        text += f"\n\nstatic func made_{n}() -> int:\n\treturn 0\n"
    return text


class Room(TempTree):
    def test_r4_pieces_over_their_cap_fail(self) -> None:
        for path in HELD:
            with self.subTest(path=path):
                self.write(path, functions(MOST + 1))
                problems = dev.cap_problems(self.root)
                self.assertEqual(len(problems), 1, problems)
                self.assertIn(path, problems[0])
                self.assertIn(f"{MOST + 1} public methods", problems[0])
                self.assertIn(f"held to {MOST}", problems[0], "the cap is named")
                with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
                    dev.step_harness(self.root)
                self.write(path, functions(MOST, static=3))
                self.assertEqual(dev.cap_problems(self.root), [], "at the cap it passes")

    def test_r4_the_pieces_have_room(self) -> None:
        for path in HELD:
            self.assertIn((path, dev.PUBLIC_METHODS, MOST), dev.CAPS, "a row of CAPS holds it")
            text = (dev.ROOT / path).read_text(encoding="utf-8")
            self.assertLessEqual(dev.public_methods(text), HAS_AT_MOST, f"{path} has room")
        lines = len((dev.ROOT / STAGE_LIST).read_text(encoding="utf-8").splitlines())
        self.assertLessEqual(lines, MOST_LINES, "the stage list is short enough")
        self.assertEqual([p for p in dev.cap_problems() if p.startswith(HELD)], [])
        warned = [w for w in dev.cap_warnings() if w.startswith(HELD)]
        self.assertEqual(warned, [], "neither is near a cap")
        for path in MOVED:
            text = (dev.ROOT / path).read_text(encoding="utf-8")
            self.assertLessEqual(dev.public_methods(text), MOVED_MOST, f"{path}: few methods")


if __name__ == "__main__":
    unittest.main()
