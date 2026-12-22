"""Acceptance test for spec 260, R1 and R2: `dev.py sim --works` plays the camp works at a look
every two real hours and its summary tells what they did; without `--works` a run prints the
summary it printed before the works were played.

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

# Eighteen real hours of seed 2: Ember Deep opens at five, the kiln is built at eight and fires a
# batch every second look (it holds one), and two batches raise the Beacon's footing.
PLAYER = (
    "--seed=2",
    "--minutes=1620",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--travel",
    "--recruit",
    "--rotate",
    "--gather",
    "--series=180",
)
HOURS = 18
WORKS_KEYS = {"trips", "hauled", "salvaged", "batches", "firebrick", "kiln_levels", "beacon_stages"}
# The sha256 of PLAYER's summary without --works, recorded with dev's code before spec 260 and again
# for spec 274, whose board posts where the party is: the summary moved in its state_hash alone.
PLAYER_SHA = "572be0b07ef86aa0ebb969762ea56ae8ae9839ec64ad6ab1cccc6ec4bca6ce55"
# A batch's firebrick and the Beacon's prices, as data/ holds them.
BATCH = 10
PRICES = (20, 120, 300, 720)


def digest(summary: dict) -> str:
    return hashlib.sha256(json.dumps(summary, sort_keys=True).encode("utf-8")).hexdigest()


def refused(*options: str) -> str:
    done = subprocess.run(
        [sys.executable, str(ROOT / "tools" / "dev.py"), "sim", "--minutes=1", *options],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf-8",
        errors="replace",
        timeout=600,
    )
    if done.returncode == 0:
        raise AssertionError(f"dev.py sim {' '.join(options)} was not refused")
    return done.stdout


class WorksInARunTest(unittest.TestCase):
    def test_r1_r2_the_run_plays_the_works(self) -> None:
        # The works alone: the camp's second round (spec 274) takes gold and bench time of its own.
        summary = run_sim(*PLAYER, "--works", "--no-round")
        self.assertTrue(WORKS_KEYS <= set(summary), f"the works' keys: {sorted(summary)}")
        self.assertGreater(summary["trips"], 0, "the bench went on trips")
        self.assertGreater(sum(summary["hauled"].values()), 0, "and brought hauls home")
        levels = summary["kiln_levels"]
        stages = summary["beacon_stages"]
        self.assertEqual(len(levels), 4, "a time or null for each level")
        self.assertEqual(len(stages), 4, "a time or null for each stage")
        self.assertIsNotNone(levels[0], "the kiln was built")
        self.assertIsNotNone(stages[0], "the footing was raised")
        self.assertGreater(stages[0], levels[0], "after the kiln")
        built = [hours for hours in levels if hours is not None]
        self.assertEqual(built, sorted(built), "levels are built in order")
        # Kept full, a kiln holding one batch fires one every two looks (a batch ends a tick
        # after the look that would queue the next); an unfed one would fire fewer.
        self.assertGreaterEqual(
            summary["batches"], int((HOURS - levels[0]) / 4), "the queue was kept full"
        )
        paid = sum(price for price, hours in zip(PRICES, stages) if hours is not None)
        salvaged = summary["salvaged"]["firebrick"]
        given = summary["request_materials"]["firebrick"]
        self.assertEqual(
            summary["firebrick"] + paid,
            summary["batches"] * BATCH + salvaged + given,
            "every brick, fired, salvaged or given for a request, held or paid",
        )
        rows = summary["series"]
        self.assertEqual(len(rows), HOURS // 2, "a row every two hours")
        for row in rows:
            self.assertIn("firebrick", row)
            self.assertIn("beacon", row)
        self.assertEqual(rows[-1]["beacon"], sum(1 for h in stages if h is not None), "stage")
        self.assertEqual(rows[-1]["firebrick"], summary["firebrick"], "the store at the end")
        # The same hours looked at every eight: long trips, so far fewer of them.
        eight = run_sim(*PLAYER, "--works", "--no-round", "--works-look=8")
        self.assertLess(eight["trips"] * 2, summary["trips"], "a look every 8 hours sends fewer")
        # And without --works the summary is the one dev printed before.
        plain = run_sim(*PLAYER)
        self.assertFalse(WORKS_KEYS & set(plain), "no works keys without --works")
        self.assertEqual(digest(plain), PLAYER_SHA, "the same summary as before spec 260")

    def test_r1_a_look_of_no_time_is_refused(self) -> None:
        self.assertIn("--works-look must be above 0", refused("--works", "--works-look=0"))
        self.assertIn("give --works too", refused("--works-look=2"))


if __name__ == "__main__":
    unittest.main()
