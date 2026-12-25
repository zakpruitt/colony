"""Acceptance test for spec 237, R2: `python tools/dev.py sim --buy-looks` buys the cheapest look
not owned with gold no upgrade rank is saved for, each row of --series counts the looks owned
("looks") and the summary says when the wardrobe was full ("wardrobe_full"). The long runs' tables
are the pull request's and docs/balance.md's.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import copy
import json
import tempfile
import unittest
from pathlib import Path

from test_sim_command import ROOT, run_sim

# Every cosmetic, one .tres file each.
LOOKS = len(list((ROOT / "data" / "cosmetics").glob("*.tres")))
# Gold enough for every rank the start can pay and the whole wardrobe after.
RICH = 100_000_000
# The cheapest look, a first colourway (R1's table); the next cheapest is dearer.
FIRST_COLOURWAY = 230_000
# The game minutes the saving cases play: one look at the gold, at the first tick, before any is
# earned.
GLANCE = "--minutes=0.5"


def number(upgrade: str, field: str) -> float:
    """A number of upgrade `upgrade`'s definition in data/upgrades/."""
    text = (ROOT / "data" / "upgrades" / f"{upgrade}.tres").read_text(encoding="utf-8")
    line = next(row for row in text.splitlines() if row.startswith(f"{field} = "))
    return float(line.split(" = ")[1])


def price(upgrade: str, rank: int) -> int:
    """The gold the rank after `rank` of `upgrade` costs (UpgradeDef.cost_at)."""
    return round(number(upgrade, "base_cost") * number(upgrade, "cost_growth") ** rank)


def resource_price(upgrade: str, rank: int) -> int:
    """The resource the rank after `rank` of `upgrade` costs (UpgradeDef.resource_cost_at)."""
    steps = rank - number(upgrade, "resource_from_rank")
    return round(number(upgrade, "resource_base") * number(upgrade, "resource_growth") ** steps)


class BuyingLooksTest(unittest.TestCase):
    _fresh: dict = {}

    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)

    @property
    def fresh(self) -> dict:
        """The save of a minute of a new game, made once, a copy for each start to change."""
        if not BuyingLooksTest._fresh:
            path = Path(self.folder.name) / "fresh.save"
            run_sim("--seed=10", "--minutes=1", f"--write-save={path}")
            BuyingLooksTest._fresh = json.loads(path.read_text(encoding="utf-8"))
        return copy.deepcopy(BuyingLooksTest._fresh)

    def start(self, gold: int) -> str:
        """The save of a minute of a new game holding `gold`, as a --save option."""
        path = Path(self.folder.name) / f"start_{gold}.save"
        save = self.fresh
        save["gold"] = gold
        path.write_text(json.dumps(save), encoding="utf-8")
        return f"--save={path}"

    def camp(self, gold: int, blades: int, armour: int, clay: int) -> str:
        """A start at Mossy Hollow, no guardian beaten (the Colony's shelf shut), its Camp at the
        ranks given, Quick March, Field Medicine and Fat Purse at their tops, holding `gold` and
        `clay` alone, as a --save option."""
        path = Path(self.folder.name) / f"camp_{gold}_{blades}_{armour}_{clay}.save"
        save = self.fresh
        save["gold"] = gold
        save["resources"] = {"clay": clay} if clay else {}
        save["gathered"] = ["clay"] if clay else []
        ranks = save["upgrades"]
        for upgrade in ("quick_march", "field_medicine", "fat_purse"):
            ranks[upgrade] = int(number(upgrade, "max_rank"))
        ranks["sharp_blades"] = blades
        ranks["stout_armor"] = armour
        path.write_text(json.dumps(save), encoding="utf-8")
        return f"--save={path}"

    def looks_bought(self, save: str) -> int:
        """How many looks a glance at `save` with --buy-upgrades --buy-looks bought."""
        summary = run_sim(save, GLANCE, "--buy-upgrades", "--buy-looks", "--series=0.5")
        self.assertEqual(sum(summary["upgrades"].values()), sum(json.loads(
            Path(save.split("=", 1)[1]).read_text(encoding="utf-8"))["upgrades"].values()),
            "setup: no rank could be bought")
        return summary["series"][-1]["looks"]

    def test_r2_gold_beyond_a_rank_that_waits_on_a_resource(self) -> None:
        # Sharp Blades and Stout Armor wait on old bones and clay, none held: the gold beyond the
        # cheaper's price is the looks'.
        cheapest = min(price("sharp_blades", 3), price("stout_armor", 3))
        one = self.camp(cheapest + FIRST_COLOURWAY, 3, 3, 0)
        self.assertEqual(self.looks_bought(one), 1, "the gold beyond the rank buys one look")
        short = self.camp(cheapest + FIRST_COLOURWAY - 1, 3, 3, 0)
        self.assertEqual(self.looks_bought(short), 0, "a gold short of that buys none")

    def test_r2_no_look_before_a_rank_that_waits_on_gold(self) -> None:
        # Stout Armor's clay is held, but not its gold; Sharp Blades, cheaper, waits on more old
        # bones than the clay can pay through a swap.
        armour, blades = 29, 22
        clay = resource_price("stout_armor", armour)
        self.assertGreater(resource_price("sharp_blades", blades) * 4, clay - 1, "setup: no swap")
        gold = price("sharp_blades", blades) + FIRST_COLOURWAY + 1_000
        self.assertLess(gold, price("stout_armor", armour), "setup: Stout Armor waits on gold")
        self.assertEqual(self.looks_bought(self.camp(gold, blades, armour, clay)), 0, "none")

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
