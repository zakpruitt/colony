"""`dev.py parties` on the game as it is. Each run is played once; what they say is held to what stays
true when the numbers of a hero or a guardian change, and to what any numbers must keep: no party is a
trap and every role counts. How a level is found and a fight watched is held fight by fight in
tests/acceptance/test_391_every_party_measured.gd."""

from __future__ import annotations

import itertools
import json
import re
import unittest

from devkit import parties as command
from devkit import shell
from tests.runs.playing import AREAS, dev, side_by_side

AREA = "mossy_hollow"
# Where the Clay Colossus stands, the first guardian that asks for all four roles.
COLOSSUS = "claypits"
# How many levels more than the easiest party the hardest may need at a guardian, and how many
# leaving any one of its four out must cost a party against the Clay Colossus.
MOST_LEVELS_BETWEEN = 7
LEAST_A_ROLE_IS_WORTH = 2
# The places of three of the roles, front first.
TANK, DAMAGE, HEALER = 0, 1, 3
# One seed's fights with no Camp, and two levels' of what each hero does in the second area. The
# higher one names no area: it lies between what the second and the third guardian are meant for. At
# the lower one a party with no tank does not last a third of the minute.
NO_CAMP = (f"--guardian={AREA}", "--seeds=1", "--camp=0")
HEROES = ("--heroes", "--level=25", "--seeds=1")
RUNS: dict[str, tuple[str, ...]] = {
    "every guardian": ("--jobs=4",),
    "one left out": (f"--guardian={COLOSSUS}", "--without", "--jobs=4"),
    "one seed": (f"--guardian={AREA}", "--seeds=1", "--jobs=1"),
    "no camp": (*NO_CAMP, "--jobs=1"),
    "no camp, shared": (*NO_CAMP, "--jobs=3"),
    "heroes": (*HEROES, "--jobs=1"),
    "heroes, shared": (*HEROES, "--jobs=3"),
    "younger heroes": ("--heroes", "--level=5", "--guardian=claypits", "--seeds=2", "--jobs=2"),
}


def parties(*options: str) -> str:
    """The object `parties` prints with [options]: all that it prints, on one line."""
    done = dev("parties", "--json", *options)
    lines = done.stdout.strip().splitlines()
    if done.returncode != 0 or len(lines) != 1:
        raise AssertionError(f"parties {' '.join(options)}: exit {done.returncode}\n{done.stdout}")
    return lines[0]


def classes_by_role() -> list[list[str]]:
    """The classes of each role, front first, as the files in data/heroes/ have them."""
    roles: dict[int, list[str]] = {}
    for path in sorted((shell.ROOT / "data" / "heroes").glob("*.tres")):
        role = re.search(r"^role = (\d+)$", path.read_text(encoding="utf-8"), re.MULTILINE)
        roles.setdefault(int(role[1]) if role else 0, []).append(path.stem)
    return [roles[role] for role in sorted(roles)]


class Runs(unittest.TestCase):
    said: dict[str, str]
    told: dict[str, dict]

    @classmethod
    def setUpClass(cls) -> None:
        cls.said = dict(zip(RUNS, side_by_side(lambda options: parties(*options), RUNS.values())))
        cls.told = {name: json.loads(text) for name, text in cls.said.items()}

    def guardian(self, name: str) -> dict:
        """What run [name] tells of the first guardian it was asked for."""
        return self.told[name]["guardians"][0]

    def levels(self, name: str) -> dict[tuple[str, ...], int]:
        """The level each party of run [name] wins at."""
        return {tuple(party["classes"]): party["level"] for party in self.guardian(name)["parties"]}

    def test_r1_it_holds_every_party_of_one_of_each(self) -> None:
        every = sorted(itertools.product(*classes_by_role()))
        for name, areas in (
            ("every guardian", AREAS),
            ("one left out", [COLOSSUS]),
            ("one seed", [AREA]),
        ):
            guardians = self.told[name]["guardians"]
            self.assertEqual([held["area"] for held in guardians], areas, f"{name}: the asked for")
            for guardian in guardians:
                fought = [tuple(party["classes"]) for party in guardian["parties"]]
                self.assertEqual(sorted(fought), every, f"{name}: {guardian['guardian']}")

    def test_r1_a_level_lower_loses(self) -> None:
        # Two of three win a level; of a single seed's, its one fight.
        for name, fights, needed in (("every guardian", 3, 2), ("no camp", 1, 1)):
            for party in self.guardian(name)["parties"]:
                with self.subTest(run=name, party=party["classes"]):
                    self.assertGreater(party["level"], 1, "there is a level under it")
                    self.assertIn(party["wins"], range(needed, fights + 1))
                    self.assertLess(party["wins_a_level_lower"], needed)
                    self.assertGreater(party["seconds"], 0)
                    self.assertTrue(0 < party["health_left"] <= 1)
                    self.assertLessEqual(set(party["fallen"]), set(party["classes"]))

    def test_r1_the_easiest_and_the_hardest(self) -> None:
        guardian = self.guardian("every guardian")
        levels = self.levels("every guardian")
        for name, level in (("easiest", min(levels.values())), ("hardest", max(levels.values()))):
            with self.subTest(which=name):
                self.assertEqual(guardian[name]["level"], level)
                self.assertEqual(levels[tuple(guardian[name]["classes"])], level)
        between = guardian["hardest"]["level"] - guardian["easiest"]["level"]
        self.assertEqual(guardian["levels_between"], between)

    def test_r2_each_of_the_four_left_out_once(self) -> None:
        for party in self.guardian("one left out")["parties"]:
            with self.subTest(party=party["classes"]):
                without = party["without"]
                stayed_out = [row["class"] for row in without]
                self.assertEqual(stayed_out, party["classes"], "who did not fight, by row")
                self.assertEqual([row["role"] for row in without], self.told["one left out"]["roles"])
                for row in without:
                    more = None if row["level"] is None else row["level"] - party["level"]
                    self.assertEqual(row["more"], more)
                damage = without[DAMAGE]["more"]
                self.assertTrue(damage is None or damage > 0, "three need more with no damage hero")

    def test_397_no_party_is_a_trap(self) -> None:
        told = self.told["every guardian"]
        for guardian in told["guardians"]:
            with self.subTest(guardian=guardian["guardian"]):
                table = "\n".join(["", *command.party_table(told, guardian)])
                self.assertIsNotNone(guardian["levels_between"], f"a party never wins:{table}")
                self.assertLessEqual(guardian["levels_between"], MOST_LEVELS_BETWEEN, table)

    def test_397_every_role_counts(self) -> None:
        guardian = self.guardian("one left out")
        for party in guardian["parties"]:
            whole = f"{guardian['guardian']}: {' '.join(party['classes'])} at {party['level']}"
            self.assertIsNotNone(party["level"], whole)
            for left_out in party["without"]:
                with self.subTest(party=party["classes"], without=left_out["class"]):
                    says = f"{whole}, without the {left_out['class']} at {left_out['level']}"
                    worth = left_out["more"]
                    # None: the other three never win, at any level.
                    self.assertTrue(worth is None or worth >= LEAST_A_ROLE_IS_WORTH, says)

    def test_r3_every_class_among_the_first_of_the_other_roles(self) -> None:
        by_role = classes_by_role()
        heroes = self.told["heroes"]["heroes"]
        self.assertEqual([hero["class"] for hero in heroes], list(itertools.chain(*by_role)))
        first: list[set[str]] = [set() for _ in by_role]
        for hero in heroes:
            others = [name for name in hero["classes"] if name != hero["class"]]
            self.assertEqual(hero["others"], others, "the three who fought without it")
            self.assertEqual(len(others), len(by_role) - 1, "and it fought with them")
            for place, (mate, classes) in enumerate(zip(hero["classes"], by_role, strict=True)):
                self.assertIn(mate, classes, "one of each role, front first")
                if mate != hero["class"]:
                    first[place].add(mate)
        self.assertTrue(all(len(mates) == 1 for mates in first), "the same three stand beside each")

    def test_r3_a_row_adds_up(self) -> None:
        for name in ("heroes", "younger heroes"):
            for hero in self.told[name]["heroes"]:
                self.assertEqual(set(hero["against"]), {"guardian", "monsters"})
                for foes, does in hero["against"].items():
                    with self.subTest(run=name, hero=hero["class"], against=foes):
                        parts = does["deals"] + does["others_without"] + does["adds"]
                        self.assertGreater(does["deals"], 0)
                        self.assertAlmostEqual(does["party_deals"], parts, delta=0.2)

    def test_r3_a_role_is_left_out_of_one_fight(self) -> None:
        # The three who fight without a hero are the same for each class of its role, on the same dice.
        for name in ("heroes", "younger heroes"):
            told: dict[tuple[str, str], set[float]] = {}
            for hero in self.told[name]["heroes"]:
                for foes, does in hero["against"].items():
                    told.setdefault((hero["role"], foes), set()).add(does["others_without"])
            for fight, dealt in told.items():
                self.assertEqual(len(dealt), 1, f"{name}, {fight}: what the three deal alone")

    def test_r3_who_they_are_watched_against(self) -> None:
        for name, why in (
            ("heroes", "the last guardian meant for level 25 or lower"),
            ("younger heroes", "the one asked for, though it is meant for a higher level"),
        ):
            told = self.told[name]
            self.assertEqual(told["area"], "claypits", why)
            self.assertEqual(told["seconds"], 60, "of play, in each fight")
            self.assertIn(told["guardian"], told["foes"]["guardian"])
            self.assertEqual(len(told["foes"]["monsters"]), 3)
            self.assertNotIn(told["guardian"], told["foes"]["monsters"], "ordinary monsters")

    def test_r3_what_each_role_is_seen_to_do(self) -> None:
        heroes = self.told["heroes"]["heroes"]
        tanks, healers = classes_by_role()[TANK], classes_by_role()[HEALER]
        takes = {hero["class"]: hero["against"]["guardian"]["takes"] for hero in heroes}
        least = min(takes[name] for name in tanks)
        for hero in heroes:
            if hero["class"] not in tanks:
                self.assertLess(takes[hero["class"]], least, f"{hero['class']} takes less than a tank")
            if hero["class"] in healers:
                self.assertGreater(hero["against"]["guardian"]["heals"], 0, hero["class"])

    def test_r3_a_higher_level_does_more(self) -> None:
        # Against foes who could fall both would deal the same: all the health there is.
        younger = {hero["class"]: hero["against"] for hero in self.told["younger heroes"]["heroes"]}
        for hero in self.told["heroes"]["heroes"]:
            for foes, does in hero["against"].items():
                with self.subTest(hero=hero["class"], against=foes):
                    before = younger[hero["class"]][foes]
                    self.assertGreater(does["deals"], before["deals"])
                    self.assertGreater(does["party_deals"], before["party_deals"])

    def test_r3_who_falls_without_a_hero(self) -> None:
        for hero in self.told["younger heroes"]["heroes"]:
            for foes, does in hero["against"].items():
                with self.subTest(hero=hero["class"], against=foes):
                    self.assertLessEqual(set(does["fallen"]), set(hero["classes"]))
                    self.assertLessEqual(set(does["fallen_without"]), set(hero["others"]))
            if hero["class"] in classes_by_role()[TANK]:
                self.assertTrue(hero["against"]["guardian"]["fallen_without"], "with no tank")

    def test_r4_the_camp_is_worth_levels(self) -> None:
        with_it = self.levels("one seed")
        for classes, level in self.levels("no camp").items():
            self.assertGreater(level, with_it[classes], f"{classes} with no Camp, on the same dice")

    def test_r5_the_same_with_one_process_and_with_three(self) -> None:
        for name in ("no camp", "heroes"):
            self.assertEqual(self.said[name], self.said[f"{name}, shared"], name)

    def test_r6_a_guardian_there_is_none_of(self) -> None:
        done = dev("parties", "--guardian=nowhere", "--json", "--jobs=2")
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("unknown area 'nowhere'", done.stdout + done.stderr)
        self.assertNotIn("{", done.stdout, "and no numbers")
