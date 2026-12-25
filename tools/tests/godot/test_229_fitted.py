"""Acceptance tests for spec 229: the sim plays the whole of the game, and its early shape holds.

R1: `--rotate` sends the benched heroes down once the four are at the level cap, `--gather` goes
back to an area for the resource the next Colony rank cannot be paid without, and the summary's
milestones name when the four, and then all eight, stood at the cap. Each is off by default.
R6: on the mean of seeds 1 to 3 the first five milestones fall inside their windows. Spec 226's R8,
the bench that grows behind the four, reads the same player's run on seed 1.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import copy
import json
import re
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from test_sim_command import ROOT, run_sim

AREAS = ["mossy_hollow", "claypits", "old_crypt", "ember_deep"]
BENCH = ["bard", "tinker", "witch_doctor"]
CAP = 100
# The Ember Deep stage where a capped party of the four starting classes, with no upgrade or
# talent, wins its fights hurt and so rests at camp, where a swap is made.
ROTATE_STAGE = 8
# R6's windows in real hours, each milestone's path in the summary's milestones.
WINDOWS = {
    ("area_opened", "claypits"): (0.25, 0.45),
    # 2.5 until spec 310, whose starting four go without one of the five skills.
    ("area_opened", "old_crypt"): (1.6, 2.6),
    ("tree_full", None): (2.2, 3.8),
    ("area_opened", "ember_deep"): (5.0, 7.5),
    ("guardian_beaten", "ember_deep"): (12.5, 18.0),
}
# Game minutes R6's runs play at most: the Deep Maw's window ends at 18 real hours. A run ends once
# the Deep Maw falls (near 13 hours).
EARLY_MINUTES = 18 * 90
PLAYER = ("--buy-upgrades", "--spend-talents", "--winding", "--travel", "--recruit")
STOP = "--stop-beaten=ember_deep"
EARLY_SEEDS = (1, 2, 3)
# Game minutes between the rows of R6's runs, and the row spec 226 reads.
SPAN = 90
BENCH_MINUTES = 900
BENCH_ABOVE = 10


def cap_xp() -> int:
    """The XP of the level cap, by the curve in sim/party/hero.gd."""
    text = (ROOT / "sim" / "party" / "hero.gd").read_text(encoding="utf-8")
    linear, squared = (
        int(re.search(rf"^const _XP_{name}: int = (\d+)$", text, re.MULTILINE).group(1))
        for name in ("LINEAR", "SQUARED")
    )
    steep = (CAP - 1) * CAP
    return linear * (CAP - 1) + squared * steep * steep // 10


def hero(class_id: str, level: int) -> dict:
    """A saved hero of `class_id` at `level`, nothing spent (the loader gives it the level's XP)."""
    return {"class": class_id, "level": level, "paragon": {}, "talents": [], "used": [], "xp": 0}


class FittedTest(unittest.TestCase):
    _save: dict = {}
    _early: list[dict] = []

    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)

    @property
    def fresh(self) -> dict:
        """The save of a minute of a new game, made once, a copy for each test to change."""
        if not FittedTest._save:
            path = Path(self.folder.name) / "fresh.save"
            run_sim("--seed=9", "--minutes=1", f"--write-save={path}")
            FittedTest._save = json.loads(path.read_text(encoding="utf-8"))
        return copy.deepcopy(FittedTest._save)

    @property
    def early(self) -> list[dict]:
        """PLAYER's runs on EARLY_SEEDS until the Deep Maw falls, played once."""
        if not FittedTest._early:
            options = (f"--minutes={EARLY_MINUTES}", *PLAYER, STOP, f"--series={SPAN}")
            with ThreadPoolExecutor(len(EARLY_SEEDS)) as pool:
                runs = pool.map(lambda seed: run_sim(f"--seed={seed}", *options), EARLY_SEEDS)
                FittedTest._early = list(runs)
        return FittedTest._early

    def write(self, save: dict, name: str) -> str:
        path = Path(self.folder.name) / name
        path.write_text(json.dumps(save), encoding="utf-8")
        return f"--save={path}"

    def everything_open(self, save: dict, area: str, stage: int) -> None:
        """Opens every area of `save` and beats every guardian, the party in `area` at `stage`."""
        save["open_areas"] = AREAS
        save["guardians_beaten"] = AREAS
        save["area"] = area
        save["areas"] = {other: {"safe": 1, "furthest": 1} for other in AREAS if other != area}
        for key in ("last_stable_depth", "deepest_depth", "target_depth"):
            save[key] = stage

    def test_r1_flags_are_off_by_default(self) -> None:
        summary = run_sim("--seed=1", "--minutes=2", "--winding")
        self.assertNotIn("gathers", summary, "no gathering without --gather")
        self.assertNotIn("bench", summary, "no bench listed without --recruit or --rotate")
        milestones = summary["milestones"]
        self.assertIsNone(milestones["four_capped"], "the four are far from the cap")
        self.assertIsNone(milestones["all_capped"], "and the eight further")

    def test_r1_rotate_sends_the_bench_down(self) -> None:
        save = self.fresh
        for each in save["heroes"]:
            each["level"] = CAP
        save["bench"] = [hero(class_id, 50) for class_id in BENCH]
        save["artifacts"] = BENCH
        self.everything_open(save, "ember_deep", ROTATE_STAGE)
        option = self.write(save, "capped.save")
        stayed = run_sim(option, "--minutes=10", "--winding")
        fielded = sorted(each["class"] for each in stayed["heroes"])
        self.assertNotIn("bard", fielded, f"without --rotate the four stay: {fielded}")
        rotated = run_sim(option, "--minutes=10", "--winding", "--rotate")
        fielded = sorted(each["class"] for each in rotated["heroes"])
        self.assertTrue(set(BENCH) <= set(fielded), f"the three benched went down: {fielded}")
        benched = [each["level"] for each in rotated["bench"]]
        self.assertEqual(benched, [CAP, CAP, CAP], "three capped heroes went to the bench")

    def test_r1_capped_milestones(self) -> None:
        save = self.fresh
        # One XP short of the cap, so the four reach it with their first kill, not at the start.
        for each in save["heroes"]:
            each["level"] = CAP - 1
            each["xp"] = cap_xp() - 1
        save["bench"] = [hero(class_id, CAP) for class_id in [*BENCH, "ranger"]]
        save["artifacts"] = ["bard", "ranger", "tinker", "witch_doctor"]
        summary = run_sim(self.write(save, "near.save"), "--minutes=60", "--winding")
        milestones = summary["milestones"]
        self.assertIsNotNone(milestones["four_capped"], "the four reached the cap")
        self.assertEqual(milestones["all_capped"], milestones["four_capped"], "all eight with them")
        self.assertEqual(milestones["level"]["100"], milestones["four_capped"])
        for each in save["heroes"]:
            each["xp"] = 0
        summary = run_sim(self.write(save, "far.save"), "--minutes=2", "--winding")
        self.assertIsNone(summary["milestones"]["four_capped"], "at the start of 99, not yet")
        self.assertIsNone(summary["milestones"]["all_capped"], "nor the eight")
        three = self.fresh
        for each in three["heroes"]:
            each["level"] = CAP
        three["bench"] = [hero(class_id, CAP) for class_id in BENCH]
        three["artifacts"] = BENCH
        summary = run_sim(self.write(three, "seven.save"), "--minutes=2", "--winding")
        self.assertIsNotNone(summary["milestones"]["four_capped"], "four at the cap")
        self.assertIsNone(summary["milestones"]["all_capped"], "seven heroes are not all eight")

    def test_r1_gather_goes_back_for_a_resource(self) -> None:
        save = self.fresh
        for each in save["heroes"]:
            each["level"] = 60
        self.everything_open(save, "ember_deep", 1)
        save["gold"] = 10_000_000
        save["resources"] = {}
        save["gathered"] = []
        option = self.write(save, "short.save")
        options = (option, "--minutes=60", "--winding", "--buy-upgrades", "--series=2")
        plain = run_sim(*options)
        self.assertEqual({row["area"] for row in plain["series"]}, {"ember_deep"}, "it stays")
        gathered = run_sim(*options, "--gather")
        areas = [row["area"] for row in gathered["series"]]
        self.assertGreaterEqual(gathered["gathers"], 1, "it went to gather")
        away = [i for i, area in enumerate(areas) if area != "ember_deep"]
        self.assertTrue(away, f"to another area: {areas}")
        self.assertIn("ember_deep", areas[away[0] :], f"then back to Ember Deep: {areas}")
        self.assertGreater(gathered["upgrades"]["colony_banner"], 0, "and bought a War Banner")

    def test_r6_the_early_shape(self) -> None:
        told = [run["milestones"] for run in self.early]
        for (name, part), (low, high) in WINDOWS.items():
            hours = [m[name] if part is None else m[name][part] for m in told]
            with self.subTest(milestone=name, part=part):
                self.assertNotIn(None, hours, f"{name} {part} within {EARLY_MINUTES} minutes")
                mean = sum(hours) / len(hours)
                self.assertGreaterEqual(mean, low, f"{name} {part}: {hours}")
                self.assertLessEqual(mean, high, f"{name} {part}: {hours}")

    def test_226_r8_the_bench_grows_behind_the_four(self) -> None:
        # The Drill Yard teaches the bench, never past the four.
        row = self.early[0]["series"][BENCH_MINUTES // SPAN - 1]
        self.assertEqual(row["game_minutes"], BENCH_MINUTES, "setup: the row of that minute")
        bench, lowest = row["bench_levels"], row["level_lowest"]
        self.assertTrue(bench, "someone is benched")
        self.assertGreater(max(bench), BENCH_ABOVE, f"the bench has grown: {bench}")
        self.assertLess(max(bench), lowest, f"below the four (lowest {lowest}): {bench}")
        self.assertGreater(row["upgrades"]["drill_yard"], 0, "the Drill Yard was bought")


if __name__ == "__main__":
    unittest.main()
