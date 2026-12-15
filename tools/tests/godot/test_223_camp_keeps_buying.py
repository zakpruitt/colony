"""Acceptance test for spec 223, R6: with a swap for a short resource, the Camp keeps buying.

A player who buys, spends and follows the areas on winding stages, after 600 game minutes (six
hours and forty minutes of real time), has no upgrade below rank 10 unless its maximum is 10, and
holds under 200,000 gold: a party that left an area's resource behind still buys its upgrade.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

from test_sim_command import run_sim

PLAYER = (
    "--seed=1",
    "--minutes=600",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
)
UPGRADES = Path(__file__).resolve().parents[3] / "data" / "upgrades"
GOLD_HELD_BELOW = 200_000
LOWEST_RANK = 10


def max_ranks() -> dict[str, int]:
    """Each Camp upgrade's id and its highest rank, read from its .tres file (a Colony upgrade's
    says `shelf = 1`, the Colony's place in UpgradeDef.Shelf)."""
    ranks: dict[str, int] = {}
    for path in sorted(UPGRADES.glob("*.tres")):
        text = path.read_text(encoding="utf-8")
        if re.search(r"^shelf = 1$", text, re.MULTILINE):
            continue
        upgrade_id = re.search(r'^id = &"(\w+)"', text, re.MULTILINE)
        top = re.search(r"^max_rank = (\d+)", text, re.MULTILINE)
        assert upgrade_id and top, f"{path.name} names an id and a max_rank"
        ranks[upgrade_id.group(1)] = int(top.group(1))
    return ranks


class CampKeepsBuyingTest(unittest.TestCase):
    def test_r6_camp_keeps_buying(self) -> None:
        summary = run_sim(*PLAYER)
        ranks: dict[str, int] = summary["upgrades"]
        tops = max_ranks()
        self.assertLessEqual(set(tops), set(ranks), "every Camp upgrade is in the summary")
        for upgrade_id, top in tops.items():
            if top == LOWEST_RANK:
                continue
            self.assertGreaterEqual(
                ranks[upgrade_id], LOWEST_RANK, f"{upgrade_id} keeps buying: {ranks}"
            )
        self.assertLess(summary["gold"], GOLD_HELD_BELOW, "gold held is spent")


if __name__ == "__main__":
    unittest.main()
