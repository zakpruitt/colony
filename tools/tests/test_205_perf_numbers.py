"""Acceptance test for spec 205, R4: `perf` reports the blows and heals numbered and those lost.

The run's JSON carries "numbers" as the game counted it; the table's heading says it in words.
Made-up summaries, so no Godot runs here.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402

SUMMARY = {
    "frames": 3000,
    "script_ms": 2.6,
    "worst_script_ms": 25.4,
    "parts": {"effects": {"avg_ms": 0.12, "worst_ms": 1.3}},
    "steps": {"World.sync": {}, "Hud.advance": {}},
    "slow": [],
}


class PerfNumbersTest(unittest.TestCase):
    def test_r4_the_table_says_how_many_blows_were_lost(self) -> None:
        summary = dict(SUMMARY, numbers={"asked": 4000, "lost": 52})
        heading = dev.perf_table(summary, 5).splitlines()[0]
        self.assertIn("numbers 4000 asked, 52 lost (1.3%)", heading)

    def test_r4_a_run_that_did_not_count_says_nothing_of_numbers(self) -> None:
        self.assertNotIn("numbers", dev.perf_table(SUMMARY, 5).splitlines()[0])

    def test_r4_the_game_puts_its_count_in_the_report(self) -> None:
        source = (dev.ROOT / "tools" / "godot" / "perf.gd").read_text(encoding="utf-8")
        self.assertIn('report["numbers"] = {"asked": numbers.asked, "lost": numbers.lost}', source)


if __name__ == "__main__":
    unittest.main()
