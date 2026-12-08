"""Acceptance tests for spec 192 (the frame's cost, measured by one command): R1 to R4.

`python tools/dev.py perf` plays the main scene headless and prints where each frame's script
time went. These run it for a few seconds, from a new game and from a save the test wrote, and
read its JSON. Timings differ by machine, so nothing here compares a time with a number: only
the table's shape and its sums.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[2]
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402

SECONDS = "5"
# What a SceneTree script prints to make a save the way the game writes one.
MAKE_SAVE = """extends SceneTree


func _init() -> void:
	print("[save] " + JSON.stringify(Simulation.new(3, Labyrinth.Shape.WINDING).to_save()))
	quit(0)
"""
# The player's own files, which a run must leave alone.
PLAYER_FILES = ("colony.save", "colony.settings", "colony.window")


def perf(*options: str) -> dict:
    """The JSON a perf run prints, after checking it ended well."""
    done = subprocess.run(
        [sys.executable, str(TOOLS / "dev.py"), "perf", *options],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf-8",
        errors="replace",
        timeout=600,
    )
    if done.returncode != 0:
        raise AssertionError(f"dev.py perf failed (exit {done.returncode})\n{done.stdout}")
    lines = [line for line in done.stdout.splitlines() if line.strip()]
    if len(lines) != 1:
        raise AssertionError(f"expected one line of JSON, got:\n{done.stdout}")
    return json.loads(lines[0])


def user_folder() -> Path:
    """Where Godot keeps this project's user:// files."""
    if sys.platform == "win32":
        return Path(os.environ.get("APPDATA", "")) / "Godot" / "app_userdata" / "Colony"
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Application Support" / "Godot" / "app_userdata" / "Colony"
    data = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local" / "share")
    return Path(data) / "godot" / "app_userdata" / "Colony"


def player_files() -> dict[str, tuple[int, int] | None]:
    """Each of the player's files with its size and time written, or None where there is none."""
    found: dict[str, tuple[int, int] | None] = {}
    for name in PLAYER_FILES:
        path = user_folder() / name
        found[name] = (path.stat().st_size, path.stat().st_mtime_ns) if path.exists() else None
    return found


def averages(rows: dict) -> float:
    return sum(row["avg_ms"] for row in rows.values())


class PerfFromANewGame(unittest.TestCase):
    """One run from a new game, every frame listed as slow."""

    summary: dict = {}
    player_before: dict = {}

    @classmethod
    def setUpClass(cls) -> None:
        cls.player_before = player_files()
        cls.summary = perf(f"--seconds={SECONDS}", "--slow=0")

    def test_r1_r2_one_command_prints_where_the_frame_goes(self) -> None:
        summary = self.summary
        self.assertGreater(summary["frames"], 30)
        self.assertIn("script_ms", summary)
        parts = summary["parts"]
        self.assertIn("driver", parts)
        self.assertIn("World.sync", parts)
        self.assertTrue([name for name in parts if name.endswith("hud.gd")], list(parts))
        draws = [name for name in parts if name.startswith("draw:")]
        self.assertTrue(draws, list(parts))
        self.assertIn("calls", parts[draws[0]], "a _draw gives its calls a frame")
        for name, row in parts.items():
            self.assertLessEqual(row["avg_ms"], row["worst_ms"] + 1e-3, name)
        self.assertAlmostEqual(
            averages(parts), summary["script_ms"], delta=summary["script_ms"] * 0.01
        )
        self.assertEqual(summary["source"], "new game")
        self.assertEqual(player_files(), self.player_before, "the player's files are untouched")

    def test_r3_the_two_largest_are_broken_into_their_steps(self) -> None:
        parts = self.summary["parts"]
        steps = self.summary["steps"]
        for body, part in (("World.sync", "World.sync"), ("Hud.advance", "process:hud.gd")):
            whole = parts[part]["avg_ms"]
            self.assertGreater(len(steps[body]), 5, body)
            self.assertAlmostEqual(averages(steps[body]), whole, delta=whole * 0.1, msg=body)
        for step in ("events", "class drawers", "sprites", "ambience", "camera", "bubbles"):
            self.assertIn(step, steps["World.sync"])
        for step in ("hero frames", "journal", "shop", "goals", "veil"):
            self.assertIn(step, steps["Hud.advance"])
        self.assertTrue([name for name in steps["Hud.advance"] if name.startswith("piece:")])

    def test_r4_slow_zero_lists_every_frame_up_to_fifty(self) -> None:
        summary = self.summary
        slow = summary["slow"]
        self.assertEqual(len(slow), min(summary["frames"], 50))
        self.assertEqual(summary["slow_count"], summary["frames"])
        numbers = [frame["frame"] for frame in slow]
        self.assertEqual(numbers, sorted(numbers))
        for frame in slow:
            self.assertGreater(frame["frame"], 30, "the first 30 frames are left out")
            self.assertLessEqual(len(frame["top"]), 3)
            self.assertIn("events", frame)
            self.assertIsInstance(frame["ms"], (int, float))
            tops = [part["ms"] for part in frame["top"]]
            self.assertEqual(tops, sorted(tops, reverse=True))


class PerfFromASave(unittest.TestCase):
    def test_r1_a_save_is_read_and_never_written(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / "make_save.gd"
            script.write_text(MAKE_SAVE, encoding="utf-8")
            code, output = dev.godot(["-s", script.as_posix()], timeout=300)
            saved = [line for line in output.splitlines() if line.startswith("[save] ")]
            self.assertEqual(code, 0, output)
            self.assertTrue(saved, output)
            script.unlink()
            save = Path(folder) / "game.save"
            save.write_text(saved[0][len("[save] ") :], encoding="utf-8")
            before = save.read_bytes()
            written = save.stat().st_mtime_ns
            player_before = player_files()
            summary = perf(f"--save={save}", f"--seconds={SECONDS}")
            self.assertEqual(summary["source"], "save")
            self.assertGreater(summary["frames"], 30)
            self.assertEqual(save.read_bytes(), before)
            self.assertEqual(save.stat().st_mtime_ns, written)
            self.assertEqual(sorted(path.name for path in Path(folder).iterdir()), ["game.save"])
            self.assertEqual(player_files(), player_before, "the player's files are untouched")


if __name__ == "__main__":
    unittest.main()
