"""Acceptance tests for spec 221: `python tools/dev.py sim` measures the economy.

`--travel` sends the party to each area as it opens, `--series=E` adds a row every E game minutes,
every summary holds the milestones in real hours, and `--table` prints the rows as text.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import subprocess
import sys
import unittest

from test_sim_command import ROOT, run_sim

AREAS = ["mossy_hollow", "claypits", "old_crypt", "ember_deep"]
# The keys of a plain run's summary before this spec, with --winding (which adds caches_opened).
KEYS_BEFORE = {
    "seed",
    "minutes",
    "final_depth",
    "last_stable_depth",
    "target_depth",
    "deepest_depth",
    "battles_won",
    "battles_lost",
    "wipes",
    "gold",
    "heroes",
    "kills",
    "upgrades",
    "resources",
    "area",
    "stage",
    "areas",
    "open_areas",
    "slime_king_won",
    "wipes_before_slime_king",
    "caches_opened",
}
ROW_KEYS = {
    "game_minutes",
    "real_hours",
    "area",
    "stage",
    "safe",
    "level_lowest",
    "level_highest",
    "gold",
    "gold_gained",
    "gold_an_hour",
    "xp_an_hour",
    "upgrades",
    "resources",
    "resources_gathered",
    "wipes",
    "fights_won",
    "mastery",
}
MILESTONE_KEYS = {
    "area_opened",
    "guardian_beaten",
    "tree_full",
    "level",
    "camp_maxed",
    "colony_maxed",
    "upgrade_maxed",
    "four_capped",
    "all_capped",
}
# The run R2 and R4 read: the player who buys, spends and follows the game, on winding stages.
PLAYER = ("--seed=1", "--minutes=60", "--buy-upgrades", "--spend-talents", "--winding")
# Game minutes the travelling run plays: 7.5 real hours, the end of the window Ember Deep opens in.
TRAVEL_MINUTES = 675


def run_sim_text(*options: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        [sys.executable, str(ROOT / "tools" / "dev.py"), "sim", *options],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf-8",
        errors="replace",
        timeout=600,
    )


class SimSeriesTest(unittest.TestCase):
    _travelled: dict = {}

    @property
    def travelled(self) -> dict:
        """The R2 run with --travel, run once for the tests that read it."""
        if not SimSeriesTest._travelled:
            SimSeriesTest._travelled = run_sim(
                *PLAYER, f"--minutes={TRAVEL_MINUTES}", "--travel"
            )
        return SimSeriesTest._travelled

    def test_r1_plain_run_is_as_it_was(self) -> None:
        summary = run_sim("--seed=1", "--minutes=2", "--winding", "--buy-upgrades")
        self.assertNotIn("series", summary, "no rows without --series")
        self.assertEqual(
            set(summary),
            KEYS_BEFORE
            | {"milestones", "state_hash", "mastery", "level_hours", "champions", "guardians"}
            | {"quests", "skill_ranks"},
            "the keys as before, two, 227's mastery, 229's level hours, 248's champions, "
            "298's guardians, 311's quests and 312's ranks",
        )
        self.assertIsInstance(summary["state_hash"], int)
        self.assertEqual(set(summary["milestones"]), MILESTONE_KEYS)

    def test_r2_travel_follows_the_areas(self) -> None:
        self.assertEqual(self.travelled["area"], "ember_deep", "it followed the areas down")
        self.assertEqual(self.travelled["open_areas"], AREAS, "every area open")
        stayed = run_sim(*PLAYER)
        self.assertEqual(stayed["area"], "mossy_hollow", "without --travel it never leaves")

    def test_r3_a_row_each_span(self) -> None:
        summary = run_sim("--seed=1", "--minutes=60", "--series=15", "--buy-upgrades")
        rows = summary["series"]
        self.assertEqual(len(rows), 4, "one row for each 15 of 60 minutes")
        gained = 0
        for i, row in enumerate(rows):
            self.assertEqual(set(row), ROW_KEYS, f"row {i}'s keys")
            self.assertEqual(row["game_minutes"], 15 * (i + 1))
            self.assertAlmostEqual(row["real_hours"], (i + 1) / 6.0, places=6)
            self.assertGreaterEqual(row["gold_gained"], gained, "gold gained never falls")
            gained = row["gold_gained"]
            self.assertLessEqual(row["level_lowest"], row["level_highest"])
            self.assertGreater(row["xp_an_hour"], 0, f"row {i} gained XP")
            self.assertGreater(row["fights_won"], 0, f"row {i} won fights")
        self.assertGreater(gained, 0, "it gained gold")
        self.assertEqual(rows[-1]["gold"], summary["gold"], "the last row holds the end's gold")
        self.assertEqual(rows[-1]["upgrades"], summary["upgrades"])
        self.assertEqual(rows[-1]["resources"], summary["resources"])
        refused = run_sim_text("--seed=1", "--minutes=1", "--series=0")
        self.assertNotEqual(refused.returncode, 0, "--series=0 fails")
        self.assertIn("--series", refused.stdout, "and names the option")

    def test_r4_milestones_in_real_hours(self) -> None:
        milestones = self.travelled["milestones"]
        self.assertEqual(set(milestones), MILESTONE_KEYS)
        opened = milestones["area_opened"]
        self.assertEqual(set(opened), set(AREAS), "every area listed")
        hours = [opened[area] for area in AREAS]
        self.assertTrue(all(hour is not None for hour in hours), f"every area opened: {hours}")
        self.assertEqual(hours, sorted(hours), "in rising order")
        self.assertEqual(hours[0], 0.0, "the first area is open from the start")
        self.assertLessEqual(hours[-1], TRAVEL_MINUTES / 90, "within the run's real hours")
        self.assertEqual(round(hours[1], 2), hours[1], "to two decimals")
        self.assertEqual(set(milestones["guardian_beaten"]), set(AREAS))
        self.assertIsNotNone(milestones["guardian_beaten"]["mossy_hollow"])
        self.assertEqual(set(milestones["level"]), {"10", "24", "50", "100"})
        self.assertLessEqual(milestones["level"]["10"], 60 / 90, "level 10 within an hour")
        self.assertIsNone(milestones["level"]["100"], "level 100 is far off")
        self.assertIsNone(milestones["camp_maxed"])
        self.assertEqual(set(milestones["upgrade_maxed"]), set(self.travelled["upgrades"]))

    def test_r5_measuring_changes_nothing(self) -> None:
        options = ("--seed=2", "--minutes=20", "--buy-upgrades", "--spend-talents", "--travel")
        plain = run_sim(*options)
        measured = run_sim(*options, "--series=5")
        self.assertEqual(len(measured.pop("series")), 4)
        self.assertEqual(measured, plain, "every other key agrees, the state hash too")

    def test_r6_table(self) -> None:
        done = run_sim_text("--seed=1", "--minutes=30", "--series=10", "--table")
        self.assertEqual(done.returncode, 0, done.stdout)
        lines = [line for line in done.stdout.splitlines() if line.strip()]
        self.assertFalse(any(line.lstrip().startswith("{") for line in lines), "no JSON")
        header = lines[0]
        for word in ("real h", "area", "stage", "levels", "gold", "gold/h", "xp/h", "wipes"):
            self.assertIn(word, header, f"the header names {word}")
        rows = lines[1:4]
        self.assertEqual(len({len(row) for row in [header, *rows]}), 1, "aligned columns")
        self.assertTrue(rows[0].split()[0].startswith("0.11"), "10 game minutes, 0.11 real h")
        self.assertTrue(all("mossy_hollow" in row for row in rows))
        rest = "\n".join(lines[4:])
        for name in sorted(MILESTONE_KEYS):
            self.assertIn(name, rest, f"the milestone {name} on its own line")
        self.assertIn("area_opened mossy_hollow 0.00", rest)


if __name__ == "__main__":
    unittest.main()
