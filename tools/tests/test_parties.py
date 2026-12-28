"""devkit/parties.py: what Godot's processes are told, and their rows as one object and as tables, from
made-up rows. The real fights are in runs/."""

from __future__ import annotations

import json
import random
import re
import unittest
from unittest import mock

from devkit import godot, parties, shell
from tests.support import command

ROLES = ["FRONT", "BLADE", "SONG", "MENDER"]
FOUR = ["knight", "rogue", "bard", "cleric"]
OTHER = ["knight", "mage", "bard", "cleric"]


def row(at: int, classes: list[str], level: int, without: int | None = None, **more: object) -> dict:
    """The row of a party, one of the eight there are, as parties.gd prints it, the hero at place
    [without] left out: it wins at [level], or at none when that is 0."""
    won = 3 if level else 0
    return {
        "at": at, "area": "mossy_hollow", "guardian": "slime_king", "stage": 5,
        "guardian_level": 9, "roles": ROLES, "ticks_per_second": 10, "classes": classes, "of": 8,
        "fought": [name for place, name in enumerate(classes) if place != without],
        "level": level, "wins": won, "wins_a_level_lower": 1, "ticks": 400 * won,
        "health": 250 * won, "max_health": 1000 * won, "fallen": {}, **more,
    }


# Two parties, the harder one first: it wins two of three, and a hero falls in one of those.
HARDER = row(0, OTHER, 13, wins=2, ticks=1501, health=333, max_health=1000, fallen={"mage": 1})
EASIER = row(5, FOUR, 9)
WITHOUT = [
    HARDER,
    *(row(1 + i, OTHER, level, i) for i, level in enumerate((20, 0, 14, 12))),
    EASIER,
    *(row(6 + i, FOUR, level, i) for i, level in enumerate((15, 24, 11, 10))),
]


def hero_row(at: int, hero: str, against: str, **more: object) -> dict:
    """A class's row as parties.gd prints it: three fights of a minute."""
    return {
        "at": at, "area": "claypits", "guardian": "clay_colossus", "stage": 5,
        "guardian_level": 22, "roles": ROLES, "ticks_per_second": 10, "class": hero,
        "against": against,
        "foes": ["clay_colossus"] if against == "guardian" else ["mud_golem", "clay_hound", "ogre"],
        "classes": [*FOUR[:2], hero, FOUR[3]], "others": [*FOUR[:2], FOUR[3]],
        "fights": 3, "ticks": 1800, "deals": 1800, "heals": 90, "shields": 45, "takes": 9,
        "others_beside": 9000, "others_without": 7200, "party_deals": 10800,
        "fallen": {}, "fallen_without": {"rogue": 3}, **more,
    }


HEROES = [
    hero_row(0, "bard", "guardian"),
    hero_row(1, "bard", "monsters", deals=3600, party_deals=12600),
    hero_row(2, "tinker", "guardian", others_beside=5400, party_deals=7200, fallen={"rogue": 1}),
    hero_row(3, "tinker", "monsters"),
]


class Played:
    """Stands in for godot.headless: gives each process the rows of its share of [rows], or fails
    the process whose share is [failing]."""

    def __init__(self, rows: list[dict], failing: str = "") -> None:
        self.rows = rows
        self.failing = failing
        self.told: list[list[str]] = []

    def __call__(self, args: list[str], timeout: float) -> tuple[int, str]:
        options = args[args.index("--") + 1 :]
        self.told.append(options)
        share = next(option for option in options if option.startswith("--shard="))
        if share == f"--shard={self.failing}":
            return 1, "ERROR: parties: unknown area 'nowhere' (--guardian)\n"
        mine, shares = (int(number) for number in share.partition("=")[2].split("/"))
        rows = [row for row in self.rows if row["at"] % shares == mine - 1]
        return 0, f"Godot Engine\n[parties] {json.dumps(rows)}\n"


def ran(rows: list[dict], *options: str, failing: str = "") -> tuple[int, str, Played]:
    """The exit code and the text of `parties` with [options] on made-up [rows], and what each
    process was told."""
    played = Played(rows, failing)
    with (
        mock.patch.dict("os.environ", {godot.IMPORTED: "1"}),
        mock.patch.object(godot, "headless", played),
    ):
        code, text = command("parties", *options)
    return code, text, played


class TheObject(unittest.TestCase):
    def told(self, rows: list[dict]) -> dict:
        return parties.parties_told(rows)["guardians"][0]

    def test_a_party_is_told_by_its_fights(self) -> None:
        harder, easier = self.told([HARDER, EASIER])["parties"]
        self.assertEqual(harder["classes"], OTHER)
        self.assertEqual((harder["level"], harder["wins"], harder["wins_a_level_lower"]), (13, 2, 1))
        self.assertEqual(harder["seconds"], 75.0, "the mean of the two it won")
        self.assertEqual(harder["health_left"], 0.333)
        self.assertEqual(harder["fallen"], {"mage": 1})
        self.assertEqual((easier["seconds"], easier["health_left"]), (40.0, 0.25))
        self.assertNotIn("without", easier, "nobody was left out")

    def test_the_easiest_the_hardest_and_the_levels_between(self) -> None:
        guardian = self.told([HARDER, EASIER])
        self.assertEqual(guardian["easiest"], {"classes": FOUR, "level": 9})
        self.assertEqual(guardian["hardest"], {"classes": OTHER, "level": 13})
        self.assertEqual(guardian["levels_between"], 4)

    def test_a_party_that_never_wins_is_the_hardest(self) -> None:
        guardian = self.told([row(0, OTHER, 0), EASIER])
        self.assertEqual(guardian["hardest"], {"classes": OTHER, "level": None})
        self.assertIsNone(guardian["levels_between"])
        never = guardian["parties"][0]
        self.assertEqual((never["seconds"], never["health_left"]), (None, None))

    def test_422_how_many_were_played_and_of_how_many(self) -> None:
        elsewhere = [{**each, "at": each["at"] + len(WITHOUT), "area": "claypits"} for each in WITHOUT]
        for rows in ([HARDER, EASIER], WITHOUT, WITHOUT + elsewhere):
            told = parties.parties_told(rows)
            self.assertEqual((told["played"], told["of"]), (2, 8), "a party once, whoever is left out")

    def test_what_leaving_each_one_out_costs(self) -> None:
        harder, easier = self.told(WITHOUT)["parties"]
        self.assertEqual([each["role"] for each in easier["without"]], ROLES)
        self.assertEqual([each["class"] for each in easier["without"]], FOUR)
        self.assertEqual([each["level"] for each in easier["without"]], [15, 24, 11, 10])
        self.assertEqual([each["more"] for each in easier["without"]], [6, 15, 2, 1])
        self.assertEqual([each["more"] for each in harder["without"]], [7, None, 1, -1])

    def test_what_a_hero_does_in_a_second(self) -> None:
        told = parties.heroes_told(HEROES)
        self.assertEqual((told["area"], told["guardian"]), ("claypits", "clay_colossus"))
        self.assertEqual(told["seconds"], 60, "how long each of the three fights was watched")
        self.assertEqual([hero["class"] for hero in told["heroes"]], ["bard", "tinker"])
        bard = told["heroes"][0]
        self.assertEqual((bard["role"], bard["classes"]), ("SONG", FOUR))
        self.assertEqual(bard["others"], ["knight", "rogue", "cleric"])
        does = bard["against"]["guardian"]
        self.assertEqual(
            {name: does[name] for name in ("deals", "heals", "shields", "takes", "adds")},
            {"deals": 10.0, "heals": 0.5, "shields": 0.25, "takes": 0.05, "adds": 10.0},
        )
        self.assertEqual((does["party_deals"], does["others_without"]), (60.0, 40.0))
        self.assertEqual((does["fallen"], does["fallen_without"]), ({}, {"rogue": 3}))
        self.assertEqual(bard["against"]["monsters"]["deals"], 20.0)
        worse = told["heroes"][1]["against"]["guardian"]
        self.assertEqual(worse["adds"], -10.0, "the others deal less beside it")


class TheTables(unittest.TestCase):
    def test_every_party_the_easiest_first(self) -> None:
        text = ran([HARDER, EASIER])[1]
        self.assertIn("mossy_hollow: slime_king at stage 5", text)
        header, first, second = (line.split() for line in text.splitlines()[1:4])
        self.assertEqual(header[:4], ROLES)
        self.assertEqual(first, [*FOUR, "9", "3/3", "40", "s", "25%", "-"])
        self.assertEqual(second, [*OTHER, "13", "2/3", "75", "s", "33%", "mage", "1"])
        self.assertIn("4 levels between them", text)

    def test_what_leaving_one_out_costs(self) -> None:
        lines = ran(WITHOUT, "--without")[1].splitlines()
        self.assertEqual(re.findall(r"no (\w+)", lines[1]), ROLES)
        self.assertEqual(lines[2].split()[-4:], ["+6", "+15", "+2", "+1"])
        self.assertEqual(lines[3].split()[-4:], ["+7", "never", "+1", "-1"])

    def test_422_the_few_say_of_how_many(self) -> None:
        few, all_told = (ran([HARDER, EASIER], *options)[1] for options in (("--pairs",), ()))
        said = "2 of 8 parties: every two heroes of different roles meet in one of them"
        self.assertEqual(few, f"{said}\n\n{all_told}", "over the tables, which stay as they are")

    def test_what_a_hero_does(self) -> None:
        text = ran(HEROES, "--heroes", "--level=24")[1]
        self.assertIn("at level 24", text)
        guardian, monsters = text.split("\n\n")
        self.assertIn("clay_colossus", guardian.splitlines()[0])
        self.assertIn("mud_golem, clay_hound, ogre", monsters.splitlines()[0])
        bard = guardian.splitlines()[2].split()
        self.assertEqual(bard[:7], ["bard", "SONG", "10.0", "0.5", "0.2", "0.1", "10.0"])
        self.assertEqual(bard[7:], ["-", "rogue", "3"])
        self.assertEqual(monsters.splitlines()[2].split()[2], "20.0")


class TheCommand(unittest.TestCase):
    def test_every_share_is_asked_for_and_put_together(self) -> None:
        told = {}
        for jobs in (1, 3):
            code, text, played = ran(WITHOUT, "--without", "--json", f"--jobs={jobs}")
            self.assertEqual(code, 0, text)
            shares = sorted(each for options in played.told for each in options if "shard" in each)
            self.assertEqual(shares, [f"--shard={i + 1}/{jobs}" for i in range(jobs)])
            told[jobs] = text
        self.assertEqual(told[1], told[3], "whoever fought what")
        self.assertEqual(json.loads(told[1])["guardians"][0]["easiest"]["classes"], FOUR)

    def test_the_rows_may_come_in_any_order(self) -> None:
        mixed = random.Random(1).sample(WITHOUT, len(WITHOUT))
        self.assertNotEqual(mixed, WITHOUT)
        self.assertEqual(parties.parties_told(mixed), parties.parties_told(WITHOUT))

    def test_godot_is_told_the_options(self) -> None:
        options = ran(WITHOUT, "--guardian=claypits", "--without", "--camp=0", "--seeds=5")[2].told[0]
        for option in ("--guardian=claypits", "--without=true", "--camp=0", "--seeds=5"):
            self.assertIn(option, options)
        self.assertNotIn("--hero=", " ".join(options), "none asked for")
        self.assertNotIn("--pairs", " ".join(options), "every party")
        self.assertIn("--pairs=true", ran(WITHOUT, "--without", "--pairs")[2].told[0])
        options = ran(HEROES, "--heroes", "--level=30", "--hero=tinker")[2].told[0]
        for option in ("--heroes=true", "--level=30", "--camp=1", "--seeds=3", "--hero=tinker"):
            self.assertIn(option, options)

    def test_options_that_do_not_go_together_are_refused(self) -> None:
        for options, why in (
            (("--heroes",), "--heroes needs --level=N"),
            (("--level=9",), "--level is part of --heroes"),
            (("--heroes", "--level=9", "--without"), "--without"),
            (("--pairs", "--heroes", "--level=9"), "not with --pairs"),
            (("--pairs", "--hero=mage"), "not with --pairs"),
            (("--seeds=0",), "above 0"),
            (("--camp=2",), "--camp"),
        ):
            with self.subTest(options=options):
                code, text, played = ran(WITHOUT, *options)
                self.assertNotEqual(code, 0)
                self.assertIn(why, text)
                self.assertEqual(played.told, [], "nothing was played")

    def test_a_run_that_fails_says_why(self) -> None:
        code, text, _played = ran(WITHOUT, "--guardian=nowhere", "--jobs=3", failing="2/3")
        self.assertEqual(code, 1)
        self.assertIn("unknown area 'nowhere'", text)
        self.assertNotIn(shell.STOPPED, text, "nothing of the shares stopped with it")

    def test_a_number_of_processes_from_the_machine(self) -> None:
        with mock.patch.object(parties.shares, "machine_jobs", return_value=2):
            self.assertEqual(len(ran(WITHOUT)[2].told), 2)
