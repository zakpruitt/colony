"""`dev.py sim`: what a run tells, and what each option changes in it. Each run is played once."""

from __future__ import annotations

import unittest

import wiki_media
from devkit import shell
from devkit import sim as sim_command
from tests.runs.playing import AREAS, HOUR, PLAYER, refused, side_by_side, sim

# What every run tells.
KEYS = set(
    "seed minutes final_depth last_stable_depth target_depth deepest_depth battles_won battles_lost"
    " wipes gold heroes kills upgrades resources area stage areas open_areas slime_king_won"
    " wipes_before_slime_king mastery milestones level_hours state_hash champions quests guardians"
    " skill_ranks".split()
)
ROW_KEYS = set(
    "game_minutes real_hours area stage safe level_lowest level_highest gold gold_gained"
    " gold_an_hour xp_an_hour upgrades resources resources_gathered wipes fights_won mastery".split()
)
# What an option adds to a run's summary, and to a row of --series.
ADDS = {
    "--winding": {"caches_opened"},
    "--timeline": {"timeline"},
    "--series": {"series"},
    "--pet": {"pets"},
    "--farm": {"farm"},
    "--gather": {"gathers"},
    "--recruit": {"bench"},
    "--buy-looks": {"wardrobe_full"},
    "--works": set(
        "trips hauled salvaged batches firebrick kiln_levels beacon_stages finds find_gold tonics"
        " apothecary_levels draughts draught_hours requests requests_dismissed request_gold"
        " request_materials trades trade_materials trade_paid trade_gold tree_stages tree_tonics".split()
    ),
}
ADDS_TO_A_ROW = {
    "--recruit": {"bench_levels"},
    "--buy-looks": {"looks"},
    "--works": {"firebrick", "beacon", "tonics", "draught"},
}
SPENDER = ("--seed=2", "--minutes=20", *PLAYER, "--travel")
RUNS: dict[str, tuple[str, ...]] = {
    "plain": ("--seed=1", "--minutes=3"),
    "timed": ("--seed=1", "--minutes=3", "--timeline"),
    "winding": ("--seed=1", "--minutes=3", "--winding"),
    "deep": ("--seed=1", "--minutes=3", "--target-depth=3", "--stable-seconds=30"),
    "spender": SPENDER,
    "measured": (*SPENDER, "--series=5"),
    "sent": ("--seed=3", "--minutes=1", "--area=old_crypt"),
    "on the way": ("--seed=3", "--minutes=0.1", "--area=old_crypt"),
    "farmer": ("--seed=1", "--minutes=1", "--area=claypits", "--farm=claypits"),
    "everything": (
        "--seed=1", "--minutes=2", *PLAYER, "--travel", "--recruit", "--gather", "--buy-looks",
        "--works", "--timeline", "--series=1", "--pet=singe",
    ),
}


def names(folder: str) -> set[str]:
    """The ids of the resources under data/[folder]."""
    return {path.stem for path in (shell.ROOT / "data" / folder).glob("*.tres")}


class Runs(unittest.TestCase):
    runs: dict[str, dict]

    @classmethod
    def setUpClass(cls) -> None:
        cls.runs = dict(zip(RUNS, side_by_side(lambda options: sim(*options), RUNS.values())))

    def added(self, name: str, table: dict[str, set[str]]) -> set[str]:
        """What the options of run [name] add, by [table]."""
        given = {option.partition("=")[0] for option in RUNS[name]}
        return set().union(*(keys for option, keys in table.items() if option in given))

    def test_each_tells_what_every_run_does_and_what_its_options_add(self) -> None:
        for name, summary in self.runs.items():
            on_its_way = {"journeying_to"} if name == "on the way" else set()
            self.assertEqual(set(summary), KEYS | self.added(name, ADDS) | on_its_way, name)
            for row in summary.get("series", []):
                self.assertEqual(set(row), ROW_KEYS | self.added(name, ADDS_TO_A_ROW), name)

    def test_a_plain_run(self) -> None:
        run = self.runs["plain"]
        self.assertEqual((run["seed"], run["minutes"]), (1, 3))
        self.assertEqual([hero["class"] for hero in run["heroes"]], ["knight", "rogue", "bard", "cleric"])
        for hero in run["heroes"]:
            self.assertEqual(set(hero), {"class", "level", "xp", "talents", "full_at"})
            self.assertGreaterEqual(hero["level"], 1)
            self.assertEqual((hero["talents"], hero["full_at"]), ([], None), "nothing is spent")
        self.assertEqual(run["upgrades"], dict.fromkeys(names("upgrades"), 0), "nothing is bought")
        self.assertGreater(run["battles_won"], 0)
        self.assertGreater(sum(run["kills"].values()), 0)
        self.assertLessEqual(set(run["kills"]), names("monsters"))
        self.assertEqual(run["wipes"], 0, "Mossy Hollow's first minutes beat nobody")
        self.assertGreaterEqual(run["deepest_depth"], run["final_depth"])

    def test_it_is_in_the_first_area_and_no_other_is_open(self) -> None:
        run = self.runs["plain"]
        self.assertEqual((run["area"], run["open_areas"]), (AREAS[0], AREAS[:1]))
        self.assertEqual(run["stage"], run["final_depth"], "the stage is the depth")
        here = {"safe": run["last_stable_depth"], "furthest": run["deepest_depth"]}
        never = {"safe": 1, "furthest": 0}
        self.assertEqual(run["areas"], {AREAS[0]: here, **dict.fromkeys(AREAS[1:], never)})

    def test_the_same_seed_plays_the_same_run_however_it_is_measured(self) -> None:
        for name, measured in (("plain", "timed"), ("spender", "measured")):
            told = {key: self.runs[measured][key] for key in self.runs[name]}
            self.assertEqual(told, self.runs[name], f"{measured}: the state's hash too")

    def test_winding_stages_are_another_run(self) -> None:
        flat, winding = self.runs["plain"], self.runs["winding"]
        self.assertNotEqual(winding["state_hash"], flat["state_hash"])
        self.assertNotEqual(winding["battles_won"], flat["battles_won"])
        self.assertIsInstance(winding["caches_opened"], int)

    def test_a_target_takes_it_deeper(self) -> None:
        self.assertLess(self.runs["plain"]["deepest_depth"], 3, "setup")
        self.assertGreaterEqual(self.runs["deep"]["deepest_depth"], 3)

    def test_the_timeline(self) -> None:
        told = self.runs["timed"]["timeline"]
        reached = {first for first, seconds in told.items() if seconds is not None}
        self.assertEqual(reached, {"level_2", "depth_2", "upgrade_affordable"}, "in three minutes")
        never = {"level_5", "depth_5", "guardian_met", "guardian_beaten"}
        self.assertEqual(set(told) - reached, never)
        for first in reached:
            self.assertGreater(told[first], 0, first)
            self.assertLessEqual(told[first], 180, first)

    def test_a_spender_buys_and_takes_the_later_abilities_first(self) -> None:
        run = self.runs["spender"]
        self.assertEqual(set(run["upgrades"]), names("upgrades"))
        self.assertGreater(sum(run["upgrades"].values()), 0)
        abilities = wiki_media.hero_classes()
        for hero in run["heroes"]:
            # Points are spent before each step, so one earned on the last step is still unspent.
            earned = hero["level"] - 1
            self.assertIn(len(hero["talents"]), (earned, earned - 1), hero)
            self.assertGreaterEqual(earned, 4, "setup: past the three abilities")
            self.assertEqual(hero["talents"][:3], abilities[hero["class"]][1:], hero["class"])

    def test_a_row_each_span(self) -> None:
        run = self.runs["measured"]
        rows = run["series"]
        self.assertEqual([row["game_minutes"] for row in rows], [5, 10, 15, 20])
        gained = 0
        for row in rows:
            self.assertAlmostEqual(row["real_hours"], row["game_minutes"] / HOUR, places=6)
            self.assertGreaterEqual(row["gold_gained"], gained, "never falls")
            gained = row["gold_gained"]
            self.assertLessEqual(row["level_lowest"], row["level_highest"])
            self.assertGreater(row["xp_an_hour"], 0)
            self.assertGreater(row["fights_won"], 0)
        self.assertGreater(gained, 0)
        for held in ("gold", "upgrades", "resources"):
            self.assertEqual(rows[-1][held], run[held], "the last row is the run's end")

    def test_its_table_holds_every_row_and_milestone(self) -> None:
        for name in ("measured", "everything"):
            run = self.runs[name]
            table = sim_command.table(run).splitlines()
            self.assertEqual(len(table[: table.index("")]), 1 + len(run["series"]), name)
            for milestone in run["milestones"]:
                self.assertTrue([line for line in table if line.startswith(milestone)], milestone)
        self.assertIn("area_opened mossy_hollow 0.00", table)

    def test_an_area_is_opened_and_walked_to(self) -> None:
        there, going = self.runs["sent"], self.runs["on the way"]
        self.assertEqual((there["area"], there["stage"]), ("old_crypt", 1))
        self.assertEqual(there["open_areas"], ["mossy_hollow", "old_crypt"])
        self.assertEqual(there["areas"]["mossy_hollow"], {"safe": 1, "furthest": 1}, "it left")
        self.assertGreater(there["wipes"], 0, "level 1 heroes lose there")
        self.assertLessEqual(set(there["kills"]), {"skeleton", "ghoul", "wraith"})
        self.assertEqual(going["area"], "mossy_hollow", "six seconds in, still where it was")
        self.assertEqual(going["journeying_to"], {"area": "old_crypt", "stage": 1})

    def test_a_farmer_stays_from_the_start_with_an_area(self) -> None:
        farm = self.runs["farmer"]["farm"]
        self.assertEqual((farm["area"], farm["from_hours"]), ("claypits", 0.0))
        self.assertEqual(self.runs["farmer"]["target_depth"], 1, "at its safe stage")

    def test_a_pet_goes_down(self) -> None:
        self.assertEqual(self.runs["everything"]["pets"], {"fielded": "singe", "found": ["singe"]})

    def test_an_id_that_is_not_one_is_refused_by_name(self) -> None:
        asked = ("--pet=nope", "--area=nope", "--farm=nope")
        for option, said in zip(asked, side_by_side(refused, asked)):
            self.assertIn("'nope'", said, option)

    def test_398_the_player_rotates_nobody(self) -> None:
        self.assertIn("unrecognized arguments: --rotate", refused("--rotate"))
