"""Acceptance test for spec 260, R2: `sim --table` prints the works' columns and lines.

The table is made from a made-up summary, so no Godot runs here.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402


def row(hours: float, firebrick: int | None, beacon: int | None) -> dict:
    made = {
        "real_hours": hours,
        "area": "ember_deep",
        "stage": 3,
        "safe": 2,
        "level_lowest": 40,
        "level_highest": 41,
        "gold": 1000,
        "gold_an_hour": 500,
        "xp_an_hour": 70,
        "wipes": 0,
        "mastery": [1, 2, 3, 4],
    }
    if firebrick is not None:
        made["firebrick"] = firebrick
        made["beacon"] = beacon
    return made


WORKS = {
    "series": [row(10.0, 0, 0), row(20.0, 30, 1)],
    "milestones": {"camp_maxed": 38.5},
    "kiln_levels": [8.0, 30.0, None, None],
    "beacon_stages": [16.0, None, None, None],
    "trips": 42,
    "hauled": {"clay": 300, "embers": 0, "glowcaps": 12, "old_bones": 0},
    "batches": 5,
    "firebrick": 30,
}


class SimWorksTableTest(unittest.TestCase):
    def test_r2_the_table_tells_the_works(self) -> None:
        lines = dev.sim_table(WORKS).splitlines()
        header = lines[0].split()
        self.assertEqual(header[-2:], ["firebrick", "beacon"], "the works' columns last")
        self.assertEqual(lines[1].split()[-2:], ["0", "0"], "the first row's firebrick, stage")
        self.assertEqual(lines[2].split()[-2:], ["30", "1"], "the second row's")
        tail = lines[lines.index("camp_maxed 38.50") + 1 :]
        self.assertEqual(
            tail,
            [
                "kiln_level 1 8.00",
                "kiln_level 2 30.00",
                "kiln_level 3 never",
                "kiln_level 4 never",
                "beacon_stage 1 16.00",
                "beacon_stage 2 never",
                "beacon_stage 3 never",
                "beacon_stage 4 never",
                "trips 42 (hauled clay 300, embers 0, glowcaps 12, old_bones 0)",
                "batches 5, firebrick held 30",
            ],
            "the works' lines after the milestones",
        )

    def test_r2_no_works_no_columns(self) -> None:
        plain = {"series": [row(10.0, None, None)], "milestones": {"camp_maxed": None}}
        lines = dev.sim_table(plain).splitlines()
        self.assertNotIn("firebrick", lines[0], "no works' columns without --works")
        self.assertEqual(lines[-1], "camp_maxed never", "and no works' lines")


if __name__ == "__main__":
    unittest.main()
