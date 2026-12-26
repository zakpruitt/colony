"""`dev.py perf` for real: the main scene played headless, from a new game and from a save, and where
each frame's script time went. Times differ from machine to machine, so none is held to a number:
only the summary's shape and its sums are."""

from __future__ import annotations

import json
import os
import re
import sys
import tempfile
import unittest
from pathlib import Path

from devkit import shell
from tests.runs.playing import dev, side_by_side, sim

SECONDS = "--seconds=5"
# Makes the bodies it names stale to perf_steps.gd, whatever their text.
STALE = "COLONY_PERF_STALE"
# The player's own files, which a run leaves alone.
PLAYER_FILES = ("colony.save", "colony.settings", "colony.window")


def user_folder() -> Path:
    """Where Godot keeps this project's user:// files."""
    project = (shell.ROOT / "project.godot").read_text(encoding="utf-8")
    name = re.search(r'^config/name="(.+)"$', project, re.MULTILINE)[1]
    if sys.platform == "win32":
        base = Path(os.environ.get("APPDATA", "")) / "Godot"
    elif sys.platform == "darwin":
        base = Path.home() / "Library" / "Application Support" / "Godot"
    else:
        base = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share") / "godot"
    return base / "app_userdata" / name


def written(paths: list[Path]) -> list[tuple[int, int] | None]:
    """The size of each file and when it was written, None where there is none."""
    stats = [path.stat() if path.exists() else None for path in paths]
    return [stat and (stat.st_size, stat.st_mtime_ns) for stat in stats]


def average(rows: dict[str, dict]) -> float:
    return sum(row["avg_ms"] for row in rows.values())


class TheFrame(unittest.TestCase):
    """Three runs: every frame of a new game listed as slow; a save's; a low party's, with the copy
    of a body in perf_steps.gd out of date."""

    runs: dict[str, dict]
    said: dict[str, str]
    left_alone: bool
    beside_the_save: list[str]

    @classmethod
    def setUpClass(cls) -> None:
        with tempfile.TemporaryDirectory() as folder:
            save = Path(folder) / "game.save"
            sim("--seed=3", "--minutes=0.1", "--winding", f"--write-save={save}")
            jobs = {
                "new": (["--slow=0"], ""),
                "save": ([f"--save={save}"], ""),
                "stale": (["--level=10"], "World.sync"),
            }
            kept = [save, *(user_folder() / name for name in PLAYER_FILES)]
            before = written(kept)
            ends = side_by_side(
                lambda job: dev("perf", SECONDS, *job[0], **{STALE: job[1]}), jobs.values()
            )
            cls.left_alone = written(kept) == before
            cls.beside_the_save = [path.name for path in Path(folder).iterdir()]
        cls.runs, cls.said = {}, {}
        for name, done in zip(jobs, ends):
            if done.returncode != 0:
                raise AssertionError(f"perf, {name}: {done.stdout}\n{done.stderr}")
            cls.runs[name], cls.said[name] = json.loads(done.stdout), done.stderr

    def test_it_reads_and_never_writes_what_is_the_players(self) -> None:
        self.assertTrue(self.left_alone, "the save, and the files under user://")
        self.assertEqual(self.beside_the_save, ["game.save"])
        self.assertEqual(self.runs["new"]["source"], "new game")
        self.assertEqual(self.runs["save"]["source"], "save")
        for name, run in self.runs.items():
            self.assertGreater(run["frames"], 30, name)
            self.assertGreater(run["pace"], 0, "played at the game's pace")

    def test_the_parts_sum_to_the_frame(self) -> None:
        run = self.runs["new"]
        parts = run["parts"]
        for part in ("driver", "World.sync", "process:hud.gd"):
            self.assertIn(part, parts)
        draws = [name for name in parts if name.startswith("draw:")]
        self.assertTrue(draws)
        self.assertIn("calls", parts[draws[0]], "a _draw gives its calls a frame")
        for name, row in parts.items():
            self.assertLessEqual(row["avg_ms"], row["worst_ms"] + 1e-3, name)
        self.assertAlmostEqual(average(parts), run["script_ms"], delta=run["script_ms"] * 0.01)
        self.assertGreaterEqual(run["numbers"]["asked"], run["numbers"]["lost"])

    def test_the_two_largest_are_broken_into_their_steps(self) -> None:
        run = self.runs["new"]
        self.assertEqual(run["stale"], [], "perf_steps.gd's copies are the bodies'")
        for body, part, some in (
            ("World.sync", "World.sync", "events, class drawers, sprites, ambience, camera, bubbles"),
            ("Hud.advance", "process:hud.gd", "hero frames, journal, shop, goals, veil"),
        ):
            steps, whole = run["steps"][body], run["parts"][part]["avg_ms"]
            self.assertLessEqual(set(some.split(", ")), set(steps), body)
            self.assertAlmostEqual(average(steps), whole, delta=whole * 0.1, msg=body)
        self.assertTrue([name for name in run["steps"]["Hud.advance"] if name.startswith("piece:")])

    def test_the_slow_frames_are_listed_up_to_fifty(self) -> None:
        run = self.runs["new"]
        slow = run["slow"]
        self.assertEqual(run["slow_count"], run["frames"], "every one is over 0 ms")
        self.assertEqual(len(slow), min(run["frames"], 50))
        numbers = [frame["frame"] for frame in slow]
        self.assertEqual(numbers, sorted(numbers))
        self.assertGreater(numbers[0], 30, "the first 30 frames are left out")
        for frame in slow:
            self.assertLessEqual({"ms", "events", "top"}, set(frame))
            tops = [part["ms"] for part in frame["top"]]
            self.assertLessEqual(len(tops), 3)
            self.assertEqual(tops, sorted(tops, reverse=True))

    def test_a_stale_copy_is_said_and_its_body_timed_whole(self) -> None:
        run, said = self.runs["stale"], self.said["stale"]
        self.assertEqual(run["stale"], ["World.sync"])
        self.assertIn("World.sync", run["parts"])
        self.assertNotIn("World.sync", run["steps"])
        self.assertIn("Hud.advance", run["steps"])
        self.assertIn("perf_steps.gd", said)
        self.assertRegex(said, r"md5 to [0-9a-f]{32}")

    def test_a_new_game_s_party_is_raised_with_every_point_spent(self) -> None:
        for name, level, nodes in (("new", 60, 23), ("stale", 10, 9)):
            party = self.runs[name]["party"]
            self.assertTrue(party)
            for hero in party:
                self.assertEqual((hero["level"], hero["nodes"], hero["unspent"]), (level, nodes, 0))
