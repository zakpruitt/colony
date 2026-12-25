"""Acceptance tests for spec 221: `python tools/dev.py sim` measures the economy.

`--travel` sends the party to each area as it opens, `--series=E` adds a row every E game minutes,
every summary holds the milestones in real hours, and `--table` prints the rows as text. The run that
follows the areas (R2) and its milestones (R4) are in test_328_the_game_by_the_hour, with the rest
of what is asked of that player.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import subprocess
import sys
import unittest

from test_sim_command import ROOT, run_sim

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

    def test_r5_measuring_changes_nothing(self) -> None:
        options = ("--seed=2", "--minutes=20", "--buy-upgrades", "--spend-talents", "--travel")
        plain = run_sim(*options)
        measured = run_sim(*options, "--series=5")
        self.assertEqual(len(measured.pop("series")), 4)
        self.assertEqual(measured, plain, "every other key agrees, the state hash too")

    def test_r6_table(self) -> None:
        done = run_sim_text("--seed=4", "--minutes=30", "--series=10", "--table")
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
