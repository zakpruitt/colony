"""Acceptance test for spec 274, R1 and R2: `dev.py sim --works` also plays the camp's second
round (knacks, the apothecary, draughts and the notice board) at its looks, and the summary, the
series and the table tell what it did; without `--works` a run prints what it printed before.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import hashlib
import json
import subprocess
import sys
import unittest

from test_sim_command import ROOT, run_sim

# Twenty-seven real hours of seed 2: the Old Crypt opens near two, the board with the first
# guardian beaten, and the apothecary is built some looks after.
PLAYER = (
    "--seed=2",
    "--minutes=2430",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--travel",
    "--recruit",
    "--rotate",
    "--gather",
    "--series=90",
)
# The same player with the works, two hours on: seed 2 sees its first draught and waters the tree at
# twenty-eight, spec 323 having moved its apothecary from the look at six hours to the one at ten.
HOURS = 29
ROUND = tuple(f"--minutes={HOURS * 90}" if "--minutes" in option else option for option in PLAYER)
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
# What digest() rounds, wherever the summary holds it.
ROUNDED = ("gold", "xp", "xp_an_hour")
# The sha256 of PLAYER's summary without --works, as digest() takes it: recorded with spec 310's
# code, whose heroes hold one skill each and work quicker in their class's own. Recorded again
# with spec 309's, whose party walks well into a room before its quest begins, and with
# spec 311's, whose fine and grand quests pay more and take longer.
# And with spec 312's, whose practised skills work quicker and pay more and whose summary has
# "skill_ranks". And with spec 323's, whose areas remember their chambers and caches while the
# party gathers elsewhere.
PLAYER_SHA = "ac414fdcdeb36f52b4a6cfee343a6eb1bfe225b56d7640665e902ca6e8b1e89f"


def rounded(counts: dict) -> dict:
    """[counts] with what it holds of gold and XP to the nearest hundred."""
    return {key: round(n, -2) if key in ROUNDED else n for key, n in counts.items()}


def digest(summary: dict) -> str:
    """The sha256 of [summary] with its gold and its XP (each hero's, an hour's and the quests') to
    the nearest hundred and no state_hash (which holds both): the last digit of pow() differs
    between Windows and CI's Linux, and in this many hours a kill's rounded reward lands a coin or
    a point of XP apart."""
    told = {
        **rounded(summary),
        "quests": rounded(summary["quests"]),
        "heroes": [rounded(hero) for hero in summary["heroes"]],
        "bench": [rounded(hero) for hero in summary["bench"]],
        "series": [rounded(row) for row in summary["series"]],
    }
    del told["state_hash"]
    return hashlib.sha256(json.dumps(told, sort_keys=True).encode("utf-8")).hexdigest()


def draught_prices() -> dict[str, int]:
    """Each draught's price in tonics, as data/draughts holds it."""
    prices = {}
    for path in sorted((ROOT / "data" / "draughts").glob("*.tres")):
        fields = dict(
            line.split(" = ", 1) for line in path.read_text("utf-8").splitlines() if " = " in line
        )
        prices[fields["id"].strip('&"')] = int(fields["price"])
    return prices


def sim_text(*options: str) -> str:
    done = subprocess.run(
        [sys.executable, str(ROOT / "tools" / "dev.py"), "sim", *options],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf-8",
        errors="replace",
        timeout=600,
    )
    if done.returncode != 0:
        raise AssertionError(f"dev.py sim failed (exit {done.returncode})\n{done.stdout}")
    return done.stdout


class RoundInARunTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.summary = run_sim(*ROUND, "--works")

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

    def test_r1_without_works_the_run_is_unchanged(self) -> None:
        plain = run_sim(*PLAYER)
        self.assertFalse(ROUND_KEYS & set(plain), "no round keys without --works")
        told = json.dumps(plain, sort_keys=True)
        self.assertEqual(digest(plain), PLAYER_SHA, f"the same summary as before spec 274: {told}")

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
        table = sim_text(*ROUND, "--works", "--table")
        header = table.splitlines()[0].split()
        self.assertIn("tonics", header)
        self.assertIn("draught", header)
        for line in ("apothecary_level 1", "draughts", "draught_hours", "finds", "requests", "requests_dismissed"):
            self.assertIn(line, table, f"the table tells {line}")


if __name__ == "__main__":
    unittest.main()
