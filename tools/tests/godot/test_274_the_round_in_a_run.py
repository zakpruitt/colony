"""Acceptance test for spec 274, R1 and R2: `dev.py sim --works` also plays the camp's second
round (knacks, the apothecary, draughts and the notice board) at its looks, and the summary, the
series and the table tell what it did; without `--works` a run tells none of it, nor of spec 260's
works. The same runs hold spec 312's band for the kiln's hour.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import sys
import unittest
from concurrent.futures import ThreadPoolExecutor

from test_sim_command import ROOT, run_sim

sys.path.insert(0, str(ROOT / "tools"))
import dev  # noqa: E402

# On seed 2 it plays HOURS real hours: the Old Crypt opens near two, the board with the first
# guardian beaten, and the apothecary is built some looks after.
PLAYER = (
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--travel",
    "--recruit",
    "--rotate",
    "--gather",
    "--series=90",
)
HOURS = 27
ROUND_KEYS = {
    "finds",
    "find_gold",
    "tonics",
    "apothecary_levels",
    "draughts",
    "draught_hours",
    "requests",
    "requests_dismissed",
    "request_gold",
    "request_materials",
}
# What the works alone add to a summary (spec 260), and what both add to a row of --series.
WORKS_KEYS = {"trips", "hauled", "salvaged", "batches", "firebrick", "kiln_levels", "beacon_stages"}
ROW_KEYS = {"firebrick", "beacon", "tonics", "draught"}
# Spec 312's band for the hour the kiln is built, over seeds 1 to 3, and the hours seeds 1 and 3
# play for it: no kiln of theirs was built after sixteen.
KILN_BETWEEN = (7.0, 12.0)
KILN_HOURS = 18


def draught_prices() -> dict[str, int]:
    """Each draught's price in tonics, as data/draughts holds it."""
    prices = {}
    for path in sorted((ROOT / "data" / "draughts").glob("*.tres")):
        fields = dict(
            line.split(" = ", 1) for line in path.read_text("utf-8").splitlines() if " = " in line
        )
        prices[fields["id"].strip('&"')] = int(fields["price"])
    return prices


def works_run(seed: int, hours: int) -> dict:
    """PLAYER with --works on [seed] for [hours] real hours."""
    return run_sim(f"--seed={seed}", f"--minutes={hours * 90}", *PLAYER, "--works")


class RoundInARunTest(unittest.TestCase):
    runs: list[dict]
    summary: dict

    @classmethod
    def setUpClass(cls) -> None:
        jobs = ((2, HOURS), (1, KILN_HOURS), (3, KILN_HOURS))
        with ThreadPoolExecutor(len(jobs)) as pool:
            cls.runs = list(pool.map(lambda job: works_run(*job), jobs))
        cls.summary = cls.runs[0]

    def test_r1_the_run_plays_the_round(self) -> None:
        summary = self.summary
        built = [hours for hours in summary["apothecary_levels"] if hours is not None]
        self.assertGreater(len(built), 0, "the apothecary was built")
        self.assertEqual(built, sorted(built), "its levels in order")
        poured = summary["draughts"]
        self.assertGreater(sum(poured.values()), 0, "a draught was poured")
        self.assertGreater(summary["draught_hours"], 0, "and ran")
        self.assertLessEqual(summary["draught_hours"], HOURS - built[0], "only once it could")
        self.assertGreater(sum(summary["requests"].values()), 0, "a request was handed in")
        self.assertGreater(summary["request_gold"], 0, "and paid")
        # The ledgers close: every tonic the store took in, less what the pours cost, is held.
        prices = draught_prices()
        spent = sum(prices[draught] * count for draught, count in poured.items())
        held = summary["series"][-1]["tonics"]
        left = summary["tonics"] - spent - summary["trade_paid"]["tonic"] - summary["tree_tonics"]
        self.assertEqual(left, held, "tonics in, less poured, traded and given, are held")
        self.assertGreater(summary["tree_tonics"], 0, "the tree was watered")
        gold = summary["series"][-1]["gold_gained"]
        earned = gold + summary["request_gold"] + summary["find_gold"]
        self.assertLessEqual(summary["request_gold"] + summary["find_gold"], earned)
        found = summary["finds"]
        self.assertEqual(set(found), {"purse", "windfall", "salvage"}, "every find, by id")
        if found["purse"] == 0:
            self.assertEqual(summary["find_gold"], 0, "only a purse finds gold")
        else:
            self.assertGreaterEqual(summary["find_gold"], found["purse"], "a purse is gold")

    def test_260_r2_274_r1_without_works_the_run_tells_none_of_it(self) -> None:
        plain = run_sim("--seed=2", "--minutes=90", *PLAYER)
        self.assertFalse(WORKS_KEYS & set(plain), "no works keys without --works")
        self.assertFalse(ROUND_KEYS & set(plain), "no round keys without --works")
        self.assertEqual(len(plain["series"]), 1, "setup: a row to look in")
        self.assertFalse(ROW_KEYS & set(plain["series"][0]), "nor in its rows")
        told = set(self.summary["series"][0])
        self.assertTrue(ROW_KEYS <= told, "setup: with --works each is there")

    def test_312_r6_the_kiln_is_built_in_its_band(self) -> None:
        built = [run["kiln_levels"][0] for run in self.runs]
        self.assertNotIn(None, built, "a kiln on every seed")
        self.assertLessEqual(max(built), KILN_HOURS, f"the kiln: {built}")
        mean = sum(built) / len(built)
        self.assertGreaterEqual(mean, KILN_BETWEEN[0], f"the kiln: {built}")
        self.assertLessEqual(mean, KILN_BETWEEN[1], f"the kiln: {built}")

    def test_r2_the_summary_tells_it(self) -> None:
        summary = self.summary
        self.assertTrue(ROUND_KEYS <= set(summary), f"the round's keys: {sorted(summary)}")
        self.assertEqual(len(summary["apothecary_levels"]), 4, "a time or null for each level")
        self.assertEqual(set(summary["draughts"]), set(draught_prices()), "every draught, by id")
        kinds = {"kills", "champions", "caches", "quests", "guardian"}
        self.assertEqual(set(summary["requests"]), kinds, "every kind of request")
        self.assertEqual(set(summary["request_materials"]), {"firebrick", "tonic"}, "by material")
        self.assertGreater(summary["requests_dismissed"], 0, "requests elsewhere taken down")
        rows = summary["series"]
        self.assertEqual(len(rows), HOURS, "a row every real hour, the last at the end")
        for row in rows:
            self.assertIn("tonics", row)
            self.assertIn("draught", row)
            self.assertIn(row["draught"], {"", *draught_prices()}, "the one running, or empty")
        # What `--table` prints, made from the run already played.
        table = dev.sim_table(summary)
        header = table.splitlines()[0].split()
        self.assertIn("tonics", header)
        self.assertIn("draught", header)
        for line in ("apothecary_level 1", "draughts", "draught_hours", "finds", "requests", "requests_dismissed"):
            self.assertIn(line, table, f"the table tells {line}")


if __name__ == "__main__":
    unittest.main()
