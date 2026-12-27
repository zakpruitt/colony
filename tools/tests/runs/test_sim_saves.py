"""`dev.py sim --save`: the players who need a game some way in. Each start is a new game's save
with what it needs changed, and every run is played once."""

from __future__ import annotations

import copy
import json
import re
import tempfile
import unittest
from pathlib import Path
from typing import Callable

from devkit import shell
from tests.runs.playing import AREAS, side_by_side, sim

DATA = shell.ROOT / "data"
CAP = 100
BENCH = ["mage", "tinker", "witch_doctor"]
# The Ember Deep stage where a capped party of the four starting classes, with no upgrade or
# talent, wins its fights hurt and so rests at camp, where a swap is made.
ROTATE_STAGE = 8
LOOKS = [path.read_text(encoding="utf-8") for path in (DATA / "cosmetics").glob("*.tres")]
PRICES = sorted(int(price) for look in LOOKS for price in re.findall(r"^price = (\d+)$", look, re.M))


# ------------------------------------------------------------------ what data/ and the sim say


def upgrade(name: str, field: str) -> float:
    """A number of an upgrade's definition."""
    text = (DATA / "upgrades" / f"{name}.tres").read_text(encoding="utf-8")
    return float(re.search(rf"^{field} = (.+)$", text, re.MULTILINE)[1])


def price(name: str, rank: int) -> int:
    """The gold the rank after [rank] of an upgrade costs (UpgradeDef.cost_at)."""
    return round(upgrade(name, "base_cost") * upgrade(name, "cost_growth") ** rank)


def resource_price(name: str, rank: int) -> int:
    """The resource the rank after [rank] of an upgrade costs (UpgradeDef.resource_cost_at)."""
    steps = rank - upgrade(name, "resource_from_rank")
    return round(upgrade(name, "resource_base") * upgrade(name, "resource_growth") ** steps)


def cap_xp() -> int:
    """The XP of the level cap, by the curve in sim/party/hero.gd."""
    text = (shell.ROOT / "sim" / "party" / "hero.gd").read_text(encoding="utf-8")
    linear, squared = (
        int(re.search(rf"^const _XP_{name}: int = (\d+)$", text, re.MULTILINE)[1])
        for name in ("LINEAR", "SQUARED")
    )
    steep = (CAP - 1) * CAP
    return linear * (CAP - 1) + squared * steep * steep // 10


# ------------------------------------------------------------------ the starts


def raise_four(save: dict, level: int, xp: int = 0) -> None:
    for hero in save["heroes"]:
        hero.update(level=level, xp=xp)


def bench(save: dict, classes: list[str], level: int) -> None:
    """[classes] recruited and benched at [level], nothing spent."""
    save["artifacts"] = sorted(classes)
    save["bench"] = [
        {"class": name, "level": level, "paragon": {}, "talents": [], "used": [], "xp": 0}
        for name in classes
    ]


def open_all(save: dict, area: str, stage: int) -> None:
    """Every area open and every guardian beaten, the party in [area] at [stage]."""
    save.update(open_areas=AREAS, guardians_beaten=AREAS, area=area)
    save["areas"] = {other: {"safe": 1, "furthest": 1} for other in AREAS if other != area}
    save.update(dict.fromkeys(("last_stable_depth", "deepest_depth", "target_depth"), stage))


def capped(save: dict) -> None:
    raise_four(save, CAP)
    bench(save, BENCH, 50)
    open_all(save, "ember_deep", ROTATE_STAGE)


def two_at_the_cap(save: dict) -> None:
    """The damage hero and the healer at the cap, the tank and the support not, all of the bench below it."""
    raise_four(save, 50)
    for place in (1, 3):
        save["heroes"][place]["level"] = CAP
    bench(save, BENCH, 50)


def one_kill_short_of_the_cap(save: dict) -> None:
    raise_four(save, CAP - 1, cap_xp() - 1)
    bench(save, BENCH, CAP)


def a_level_short_of_the_cap(save: dict) -> None:
    one_kill_short_of_the_cap(save)
    raise_four(save, CAP - 1)


def six_at_the_cap(save: dict) -> None:
    raise_four(save, CAP)
    bench(save, BENCH[:-1], CAP)


def gold_and_no_resource(save: dict) -> None:
    raise_four(save, 60)
    open_all(save, "ember_deep", 1)
    save.update(gold=10_000_000, resources={}, gathered=[])


def a_camp_to_work(save: dict) -> None:
    gold_and_no_resource(save)
    bench(save, BENCH, 50)
    held = [path.stem for path in (DATA / "resources").glob("*.tres")]
    save.update(resources=dict.fromkeys(held, 100_000), gathered=held)


def holding(gold: int) -> Callable[[dict], None]:
    return lambda save: save.update(gold=gold)


def at_camp(gold: int, blades: int, armour: int, clay: int) -> Callable[[dict], None]:
    """Mossy Hollow with no guardian beaten (the Colony's shelf shut), its other Camp upgrades at
    their tops, holding [gold] and [clay] alone."""

    def change(save: dict) -> None:
        for name in ("quick_march", "field_medicine", "fat_purse"):
            save["upgrades"][name] = int(upgrade(name, "max_rank"))
        save["upgrades"].update(sharp_blades=blades, stout_armor=armour)
        save.update(gold=gold, resources={"clay": clay} if clay else {})
        save["gathered"] = ["clay"] if clay else []

    return change


# Sharp Blades and Stout Armor at rank 3 wait on old bones and clay, with none held: the gold
# beyond the cheaper's price is the looks'. At 22 and 29 Stout Armor has its clay and waits on
# gold alone, and Sharp Blades waits on more old bones than that clay can be swapped for.
BEYOND = min(price("sharp_blades", 3), price("stout_armor", 3)) + PRICES[0]
CLAY = resource_price("stout_armor", 29)
SAVING = price("sharp_blades", 22) + PRICES[0] + 1_000

ROTATING = ("--minutes=10", "--winding")
GATHERING = ("--minutes=60", "--winding", "--buy-upgrades", "--series=2")
RICH = ("--minutes=3", "--buy-upgrades", "--series=1")
# One look at the gold, at the first tick, before any is earned.
GLANCE = ("--minutes=0.5", "--buy-upgrades", "--buy-looks", "--series=0.5")
WORKING = ("--minutes=360", "--winding", "--works")
RUNS: dict[str, tuple[Callable[[dict], None], tuple[str, ...]]] = {
    "stayed": (capped, ROTATING),
    "rotated": (capped, (*ROTATING, "--rotate")),
    "two capped": (two_at_the_cap, (*ROTATING, "--rotate")),
    "two capped, at work": (two_at_the_cap, (*ROTATING, "--rotate", "--works")),
    "capped by a kill": (one_kill_short_of_the_cap, ("--minutes=60", "--winding")),
    "not yet capped": (a_level_short_of_the_cap, ("--minutes=2", "--winding")),
    "six capped": (six_at_the_cap, ("--minutes=2", "--winding")),
    "never gathers": (gold_and_no_resource, GATHERING),
    "gathers": (gold_and_no_resource, (*GATHERING, "--gather")),
    "rich": (holding(100_000_000), RICH),
    "rich and vain": (holding(100_000_000), (*RICH, "--buy-looks")),
    "poor and vain": (holding(26), ("--minutes=10", "--buy-upgrades", "--buy-looks", "--series=5")),
    "gold beyond a rank": (at_camp(BEYOND, 3, 3, 0), GLANCE),
    "a gold short of it": (at_camp(BEYOND - 1, 3, 3, 0), GLANCE),
    "saving for a rank": (at_camp(SAVING, 22, 29, CLAY), GLANCE),
    "works": (a_camp_to_work, WORKING),
    "works, looking less": (a_camp_to_work, (*WORKING, "--works-look=4")),
    "works alone": (a_camp_to_work, (*WORKING, "--no-round")),
}


class FromASave(unittest.TestCase):
    starts: dict[str, dict]
    runs: dict[str, dict]

    @classmethod
    def setUpClass(cls) -> None:
        with tempfile.TemporaryDirectory() as folder:
            fresh = Path(folder) / "fresh.save"
            sim("--seed=9", "--minutes=1", f"--write-save={fresh}")
            new_game = json.loads(fresh.read_text(encoding="utf-8"))
            cls.starts = {}
            for name, (change, _) in RUNS.items():
                cls.starts[name] = copy.deepcopy(new_game)
                change(cls.starts[name])
                (Path(folder) / f"{name}.save").write_text(json.dumps(cls.starts[name]), encoding="utf-8")

            def play(name: str) -> dict:
                return sim(f"--save={Path(folder) / name}.save", *RUNS[name][1])

            cls.runs = dict(zip(RUNS, side_by_side(play, RUNS)))

    # --- The level cap ------------------------------------------------------------------------

    def test_the_capped_go_up_role_by_role(self) -> None:
        """Spec 390, R8: a hero at the cap goes up for the one of its role at camp, the others stay."""

        def down(name: str) -> list[str]:
            return [hero["class"] for hero in self.runs[name]["heroes"]]

        self.assertEqual(down("stayed"), ["knight", "rogue", "bard", "cleric"], "without --rotate")
        self.assertEqual(down("rotated"), ["knight", *BENCH], "all capped: each with one at camp")
        levels = [hero["level"] for hero in self.runs["rotated"]["bench"]]
        self.assertEqual(levels, [CAP] * 3, "three went up")
        for name in ("two capped", "two capped, at work"):
            self.assertEqual(down(name), ["knight", "mage", "bard", "witch_doctor"], name)
        # The works send whom the rotation leaves at camp, and keep home whom it sends down.
        self.assertEqual(self.runs["two capped, at work"]["trips"], 1, "the Tinker's")

    def test_when_the_four_and_then_all_seven_are_capped(self) -> None:
        told = {name: self.runs[name]["milestones"] for name in RUNS if "capped" in name}
        by_a_kill = told["capped by a kill"]
        self.assertIsNotNone(by_a_kill["four_capped"])
        self.assertEqual(by_a_kill["all_capped"], by_a_kill["four_capped"], "all seven with them")
        self.assertEqual(by_a_kill["level"]["100"], by_a_kill["four_capped"])
        self.assertIsNone(told["not yet capped"]["four_capped"])
        self.assertIsNone(told["not yet capped"]["all_capped"])
        self.assertIsNotNone(told["six capped"]["four_capped"])
        self.assertIsNone(told["six capped"]["all_capped"], "six are not all seven")

    # --- Gathering ----------------------------------------------------------------------------

    def test_gathering_goes_back_for_a_resource_and_returns(self) -> None:
        stayed = {row["area"] for row in self.runs["never gathers"]["series"]}
        self.assertEqual(stayed, {"ember_deep"})
        gathered = self.runs["gathers"]
        self.assertGreaterEqual(gathered["gathers"], 1)
        areas = [row["area"] for row in gathered["series"]]
        away = [i for i, area in enumerate(areas) if area != "ember_deep"]
        self.assertTrue(away, areas)
        self.assertIn("ember_deep", areas[away[0] :], "then back")
        self.assertGreater(gathered["upgrades"]["colony_banner"], 0, "and bought what it went for")

    # --- Looks --------------------------------------------------------------------------------

    def test_the_whole_wardrobe_is_bought_with_gold_to_spare(self) -> None:
        plain, vain = self.runs["rich"], self.runs["rich and vain"]
        self.assertEqual([row["looks"] for row in vain["series"]], [len(LOOKS)] * 3)
        self.assertLessEqual(vain["wardrobe_full"], vain["series"][0]["real_hours"])
        self.assertGreater(sum(vain["upgrades"].values()), 0)
        self.assertEqual(vain["upgrades"], plain["upgrades"], "no gold a rank could have had")
        self.assertEqual(plain["gold"] - vain["gold"], sum(PRICES))

    def test_no_look_puts_off_a_rank(self) -> None:
        for name, looks in (
            ("gold beyond a rank", 1),
            ("a gold short of it", 0),
            ("saving for a rank", 0),
        ):
            run = self.runs[name]
            self.assertEqual(run["upgrades"], self.starts[name]["upgrades"], "setup: no rank bought")
            self.assertEqual(run["series"][-1]["looks"], looks, name)
        self.assertGreater(resource_price("sharp_blades", 22) * 4, CLAY - 1, "setup: no swap")
        self.assertLess(SAVING, price("stout_armor", 29), "setup: Stout Armor waits on gold")
        poor = self.runs["poor and vain"]
        self.assertEqual([row["looks"] for row in poor["series"]], [0, 0], "nor from no gold")
        self.assertIsNone(poor["wardrobe_full"])

    # --- The works ----------------------------------------------------------------------------

    def test_a_look_every_so_many_hours(self) -> None:
        # Four real hours: a look at the start and at two hours, or at the start alone.
        self.assertEqual(self.runs["works"]["trips"], 2 * len(BENCH))
        self.assertEqual(self.runs["works, looking less"]["trips"], len(BENCH))

    def test_the_second_round_can_be_left_out(self) -> None:
        self.assertIsNotNone(self.runs["works"]["apothecary_levels"][0])
        self.assertGreater(sum(self.runs["works"]["requests"].values()), 0)
        alone = self.runs["works alone"]
        self.assertIsNotNone(alone["kiln_levels"][0], "it still plays the works")
        self.assertEqual(alone["apothecary_levels"], [None] * 4)
        for counts in ("finds", "draughts", "requests"):
            self.assertEqual(sum(alone[counts].values()), 0, counts)
