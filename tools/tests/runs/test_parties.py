"""`dev.py parties` on the game as it is: what it says of Mossy Hollow's guardian, whose fights are the
shortest, and that it says the same however many processes share the work."""

from __future__ import annotations

import itertools
import json
import re
import unittest

from devkit import shell
from tests.runs.playing import dev, side_by_side

AREA = "mossy_hollow"
# The fights at a level, how many of them win it, and a level its guardian is met at.
FIGHTS = 3
NEEDED = 2
LEVEL = 9
# The place of the damage hero's role among the roles, front first.
DAMAGE = 1
HEALER = 3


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


class EveryParty(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        told = json.loads(parties(f"--guardian={AREA}", "--without", "--jobs=3"))
        cls.guardians = told["guardians"]
        cls.parties = cls.guardians[0]["parties"]

    def test_r1_it_holds_every_party_of_one_of_each(self) -> None:
        self.assertEqual([row["area"] for row in self.guardians], [AREA], "the one asked for")
        said = sorted(tuple(party["classes"]) for party in self.parties)
        self.assertEqual(said, sorted(itertools.product(*classes_by_role())))

    def test_r1_a_level_lower_loses(self) -> None:
        for party in self.parties:
            with self.subTest(party=party["classes"]):
                self.assertGreater(party["level"], 1, "there is a level under it")
                self.assertIn(party["wins"], range(NEEDED, FIGHTS + 1))
                self.assertIn(party["wins_a_level_lower"], range(NEEDED), "it loses two of three")
                self.assertTrue(0 < party["seconds"] <= 90, "a fight has a limit")
                self.assertTrue(0 < party["health_left"] <= 1)
                self.assertLessEqual(set(party["fallen"]), set(party["classes"]))

    def test_r1_the_easiest_and_the_hardest(self) -> None:
        guardian = self.guardians[0]
        levels = {tuple(party["classes"]): party["level"] for party in self.parties}
        for name, level in (("easiest", min(levels.values())), ("hardest", max(levels.values()))):
            with self.subTest(which=name):
                self.assertEqual(guardian[name]["level"], level)
                self.assertEqual(levels[tuple(guardian[name]["classes"])], level)
        between = guardian["hardest"]["level"] - guardian["easiest"]["level"]
        self.assertEqual(guardian["levels_between"], between)

    def test_r2_each_role_left_out_once(self) -> None:
        for party in self.parties:
            with self.subTest(party=party["classes"]):
                without = party["without"]
                self.assertEqual([row["class"] for row in without], party["classes"])
                self.assertEqual(len({row["role"] for row in without}), len(party["classes"]))
                for row in without:
                    more = None if row["level"] is None else row["level"] - party["level"]
                    self.assertEqual(row["more"], more)
                damage = without[DAMAGE]["more"]
                self.assertTrue(damage is None or damage > 0, "three need more with no damage hero")


class WhatAHeroDoes(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        options = ("--heroes", f"--level={LEVEL}", f"--guardian={AREA}")
        cls.told = json.loads(parties(*options, "--jobs=2"))
        cls.heroes = cls.told["heroes"]

    def test_r3_every_class_among_the_first_of_the_other_roles(self) -> None:
        by_role = classes_by_role()
        self.assertEqual(
            sorted(row["class"] for row in self.heroes), sorted(itertools.chain(*by_role))
        )
        first: list[set[str]] = [set() for _ in by_role]
        for row in self.heroes:
            for place, (mate, classes) in enumerate(zip(row["classes"], by_role, strict=True)):
                self.assertIn(mate, classes, "one of each role, front first")
                if mate != row["class"]:
                    first[place].add(mate)
            self.assertIn(row["class"], row["classes"])
        self.assertTrue(all(len(mates) == 1 for mates in first), "the same three stand beside each")

    def test_r3_a_row_adds_up(self) -> None:
        for row in self.heroes:
            self.assertEqual(set(row["against"]), {"guardian", "monsters"})
            for foes, does in row["against"].items():
                with self.subTest(hero=row["class"], against=foes):
                    parts = does["deals"] + does["others_without"] + does["adds"]
                    self.assertGreater(does["party_deals"], 0)
                    self.assertAlmostEqual(does["party_deals"], parts, delta=0.2)
                    self.assertGreater(does["deals"], 0)
                    self.assertGreaterEqual(min(does["takes"], does["heals"], does["shields"]), 0)
                    if row["classes"].index(row["class"]) == HEALER:
                        self.assertGreater(does["heals"] + does["shields"], 0, "what a healer is for")
        self.assertTrue(
            any(does["takes"] > 0 for row in self.heroes for does in row["against"].values())
        )


class HoweverManyProcesses(unittest.TestCase):
    def test_r5_the_same_with_one_process_and_with_three(self) -> None:
        for options in ((), ("--heroes", f"--level={LEVEL}")):
            with self.subTest(options=options):
                played = (f"--guardian={AREA}", "--seeds=1", *options)
                one, three = side_by_side(
                    lambda jobs, played=played: parties(*played, f"--jobs={jobs}"), (1, 3)
                )
                self.assertEqual(one, three)


class Refused(unittest.TestCase):
    def test_r6_a_guardian_there_is_none_of(self) -> None:
        done = dev("parties", "--guardian=nowhere", "--json", "--jobs=2")
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("unknown area 'nowhere'", done.stdout + done.stderr)
        self.assertNotIn("{", done.stdout, "and no numbers")
