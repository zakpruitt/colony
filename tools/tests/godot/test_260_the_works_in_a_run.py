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

# Fourteen real hours of seed 2: Ember Deep opens at five, the kiln is built at eight, fires by ten.
PLAYER = (
    "--seed=2",
    "--minutes=1260",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--travel",
    "--recruit",
    "--rotate",
    "--gather",
    "--series=180",
)
WORKS_KEYS = {"trips", "hauled", "batches", "firebrick", "kiln_levels", "beacon_stages"}
# A short run without --works, and the sha256 of its summary, recorded on dev before spec 260.
PLAIN = ("--seed=3", "--minutes=60", "--buy-upgrades", "--spend-talents", "--winding", "--travel")
PLAIN_SHA = "d1ea2cffbcfc25f55ce798ccef0e91624edcf5a11214252d27decc1b481c02b7"


def digest(summary: dict) -> str:
    return hashlib.sha256(json.dumps(summary, sort_keys=True).encode("utf-8")).hexdigest()


class WorksInARunTest(unittest.TestCase):
    def test_r1_r2_the_run_plays_the_works(self) -> None:
        summary = run_sim(*PLAYER, "--works")
        self.assertTrue(WORKS_KEYS <= set(summary), f"the works' keys: {sorted(summary)}")
        self.assertGreater(summary["trips"], 0, "the bench went on trips")
        self.assertGreater(sum(summary["hauled"].values()), 0, "and brought hauls home")
        self.assertGreater(summary["batches"], 0, "the kiln fired")
        self.assertEqual(len(summary["kiln_levels"]), 4, "a time or null for each level")
        self.assertIsNotNone(summary["kiln_levels"][0], "the kiln was built")
        self.assertEqual(len(summary["beacon_stages"]), 4, "a time or null for each stage")
        built = [hours for hours in summary["kiln_levels"] if hours is not None]
        self.assertEqual(built, sorted(built), "levels are built in order")
        rows = summary["series"]
        self.assertTrue(rows, "rows")
        for row in rows:
            self.assertIn("firebrick", row)
            self.assertIn("beacon", row)
        self.assertGreater(
            summary["firebrick"] + summary["batches"], 0, "firebrick made or held at the end"
        )

    def test_r1_the_look_is_an_option(self) -> None:
        summary = run_sim("--seed=2", "--minutes=2", "--works", "--works-look=0.5")
        self.assertTrue(WORKS_KEYS <= set(summary), "--works-look plays the works too")
        done = subprocess.run(
            [sys.executable, str(ROOT / "tools" / "dev.py"), "sim", "--minutes=1", "--works-look=0"],
            cwd=ROOT,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            encoding="utf-8",
            errors="replace",
            timeout=600,
        )
        self.assertNotEqual(done.returncode, 0, "a look of no time is refused")
        self.assertIn("--works-look", done.stdout, "by name")

    def test_r1_without_works_the_summary_is_todays(self) -> None:
        summary = run_sim(*PLAIN)
        self.assertFalse(WORKS_KEYS & set(summary), "no works keys without --works")
        self.assertEqual(digest(summary), PLAIN_SHA, "the same summary as before spec 260")


if __name__ == "__main__":
    unittest.main()
