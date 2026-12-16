"""Acceptance test for spec 237, R2: `python tools/dev.py sim --buy-looks` buys the cheapest look
not owned with gold no upgrade rank is saved for, each row of --series counts the looks owned
("looks") and the summary says when the wardrobe was full ("wardrobe_full"). The long runs' tables
are the pull request's and docs/balance.md's.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

from test_sim_command import ROOT, run_sim

# Every cosmetic, one .tres file each.
LOOKS = len(list((ROOT / "data" / "cosmetics").glob("*.tres")))
# Gold enough for every rank the start can pay and the whole wardrobe after.
RICH = 100_000_000


class BuyingLooksTest(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)

    def start(self, gold: int) -> str:
        """The save of a minute of a new game on seed 1 holding `gold`, as a --save option."""
        path = Path(self.folder.name) / f"start_{gold}.save"
        run_sim("--seed=1", "--minutes=1", f"--write-save={path}")
        save = json.loads(path.read_text(encoding="utf-8"))
        save["gold"] = gold
        path.write_text(json.dumps(save), encoding="utf-8")
        return f"--save={path}"

    def test_r2_buying_looks(self) -> None:
        rich = self.start(RICH)
        plain = run_sim(rich, "--minutes=3", "--buy-upgrades", "--series=1")
        self.assertNotIn("wardrobe_full", plain, "no wardrobe without --buy-looks")
        self.assertNotIn("looks", plain["series"][0], "nor a column of looks")
        bought = run_sim(rich, "--minutes=3", "--buy-upgrades", "--buy-looks", "--series=1")
        rows = bought["series"]
        self.assertEqual(len(rows), 3, "a row a game minute")
        self.assertEqual([row["looks"] for row in rows], [LOOKS] * 3, "every look owned")
        self.assertIsNotNone(bought["wardrobe_full"], "the wardrobe filled")
        self.assertLessEqual(bought["wardrobe_full"], rows[0]["real_hours"], "in the first minute")
        self.assertGreater(sum(bought["upgrades"].values()), 0, "the ranks it could pay bought too")
        self.assertEqual(
            bought["upgrades"], plain["upgrades"], "a look takes no gold a rank could have had"
        )
        self.assertEqual(
            plain["gold"] - bought["gold"],
            sum(
                int(line.split("=")[1])
                for path in (ROOT / "data" / "cosmetics").glob("*.tres")
                for line in path.read_text(encoding="utf-8").splitlines()
                if line.startswith("price = ")
            ),
            "the wardrobe's whole price paid",
        )

    def test_r2_no_look_while_a_rank_waits_on_gold(self) -> None:
        poor = run_sim(self.start(26), "--minutes=10", "--buy-upgrades", "--buy-looks", "--series=5")
        self.assertEqual([row["looks"] for row in poor["series"]], [0, 0], "nothing bought")
        self.assertIsNone(poor["wardrobe_full"], "the wardrobe empty")


if __name__ == "__main__":
    unittest.main()
