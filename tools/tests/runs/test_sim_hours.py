"""The game by the hour: one player's runs (`dev.py sim`), each played once, and all that is asked of
them.

The player buys, spends, recruits and follows the areas on winding stages. On seeds 1 to 3 it plays
nineteen real hours (the Deep Maw falls past fourteen), a row every 5 game minutes and every fight
watched; on seeds 4 to 12 it plays the first three and a half.

A test of this player reads these runs: one asked at some hour reads the row of that hour (`at`),
and a milestone is held to the one table of hours here (EARLY and LATER). A spec that moves the hours
on purpose records the tables again: `python -m tests.runs.test_sim_hours`, from tools/, prints them.
"""

from __future__ import annotations

import json
import re
import tempfile
import unittest
from pathlib import Path

import dev
from devkit import godot, shell
from devkit import sim as sim_command
from tests.runs.playing import AREAS, HOUR, PLAYER, mean, side_by_side

SPAN = 5  # game minutes in a row of --series
OPTIONS = (*PLAYER, "--travel", "--recruit", f"--series={SPAN}")
# The seeds played past the Deep Maw's fall.
LONG_SEEDS = (1, 2, 3)
LONG_MINUTES = 19 * HOUR
# The seeds played for the first hours alone: past the 300 minutes of an early milestone (the last
# comes at 200 to 289 on seeds 1 to 24), so a seed slower than any of these still reaches it and is
# counted in its mean.
SHORT_SEEDS = tuple(range(4, 13))
SHORT_MINUTES = 315

# The mean real hour of each milestone every seed reaches within 300 game minutes, over seeds 1 to
# 12, and how far that mean may move: seeds 13 to 24 have means up to 7% away. An area opens as the
# guardian before it falls, so it has no row.
EARLY_BAND = 0.08
EARLY = {
    "guardian_beaten.mossy_hollow": 0.350,
    "level.10": 0.368,
    "upgrade_maxed.field_medicine": 0.953,
    "upgrade_maxed.quick_march": 1.092,
    "guardian_beaten.claypits": 2.087,
    "level.24": 2.614,
    "tree_full": 2.614,
}
# The same of every later milestone, over LONG_SEEDS.
LATER_BAND = 0.15
LATER = {
    "guardian_beaten.old_crypt": 5.367,
    "guardian_beaten.ember_deep": 14.300,
    "level.50": 16.430,
}

# The hours those come between whatever the tables say (the mean of LONG_SEEDS): the shape the game
# is fitted to (the targets in docs/balance.md: the Deep Maw is meant for hour 15).
WINDOWS = {
    "guardian_beaten.mossy_hollow": (0.25, 0.45),
    "guardian_beaten.claypits": (1.6, 2.6),
    "tree_full": (2.2, 3.8),
    "guardian_beaten.old_crypt": (5.0, 7.5),
    "guardian_beaten.ember_deep": (13.5, 16.5),
}

OPENS = {"mossy_hollow": "claypits", "claypits": "old_crypt", "old_crypt": "ember_deep"}
GUARDIANS = ("slime_king", "clay_colossus", "bone_lord", "deep_maw")
# The least share of the damage taken in the guardian fights won that is the signature's.
SIGNATURE_SHARE = 0.2

# The wipes in each area of the long runs and the real hours spent in it, all seeds together, and
# how far the wipes an hour may move: over every area, and in one with WIPES_ENOUGH to judge. Nearly
# every wipe is a guardian's, so this holds how soon a beaten party tries again (wary for half as
# long, it wipes half as often again) and says little of an ordinary fight's danger, which the early
# hours above feel first.
WIPES = {
    "mossy_hollow": (10, 1.06),
    "claypits": (50, 4.94),
    "old_crypt": (84, 10.00),
    "ember_deep": (335, 41.00),
}
WIPES_ENOUGH = 40
WIPES_BAND = 0.2
# The least part of the fights with a monster that its trick is: of the damage the heroes take in
# them, or of the time, one of them bearing it.
TRICK_SHARE = 0.1
OF_THE_DAMAGE = ("ogre", "fire_imp")
OF_THE_TIME = ("spider", "wraith")

# What the mean quest of the long runs pays, in fights won: its gold and its XP over what a fight
# won gives beside the quests', which grows with the stage as a quest's pay does. With every quest
# paying as a plain one these are near 0.21 and 0.13, and with skill ranks paying nothing more 0.20
# and 0.12, so either alone is outside the band.
QUEST_WORTH = {"gold": 0.301, "xp": 0.173}
QUEST_BAND = 0.15

# The skills of the starting four; nobody of theirs has Trapspotter.
HELD = ("lockpicker", "mender", "runereader", "strongarm")
RANK_2_BY = 40 / 60
RANK_5_BETWEEN = (8.0, 14.0)

LOWEST_RANK = 10
GOLD_HELD_BELOW = 200_000
BANNER_ABOVE = 5
LORE_BELOW = 15
BENCH_ABOVE = 10

# run_sim.gd, its simulation watched: beside the summary it prints a row for each of the four
# monsters with a trick, of the first MINUTES: the ticks of the fights it was in, those with a hero
# bearing its trick, what the heroes took in them, and what of it the trick and what it left dealt.
WATCH = """extends "res://tools/godot/run_sim.gd"

var _watched: Watched


func _start(
	_given: Dictionary[String, String], seed_value: int, shape: Labyrinth.Shape
) -> Simulation:
	_watched = Watched.new(seed_value, shape)
	return _watched


func _finalize() -> void:
	print("[watch] " + JSON.stringify(_watched.rows))


class Watched:
	extends Simulation

	const MINUTES: int = 900

	var rows: Dictionary[StringName, Dictionary] = {}
	var _fight: Battle
	var _here: Array[StringName] = []

	func _init(seed_value: int, shape: Labyrinth.Shape) -> void:
		super(seed_value, shape)
		for id: StringName in Content.monster_ids():
			var def: MonsterDef = Content.monster(id)
			if not def.guardian and not def.abilities.is_empty():
				rows[id] = {"ticks": 0, "marked": 0, "taken": 0, "by_trick": 0}

	func step() -> void:
		_fight = expedition.battle
		super()
		_here.clear()
		if tick > MINUTES * 60 * TICKS_PER_SECOND:
			return
		if expedition.battle != null:
			_fight = expedition.battle
		if _fight == null:
			return
		for monster: Combatant in _fight.monsters:
			if rows.has(monster.def_id) and not _here.has(monster.def_id):
				_here.append(monster.def_id)
		for id: StringName in _here:
			rows[id]["ticks"] += 1
			if _marked(Content.monster(id).abilities[0]):
				rows[id]["marked"] += 1

	func drain_events() -> Array[SimEvent]:
		var events: Array[SimEvent] = super()
		for event: SimEvent in events:
			if event.kind != SimEvent.Kind.HIT or event.target_id >= Expedition.FIRST_MONSTER_ID:
				continue
			for id: StringName in _here:
				rows[id]["taken"] += event.amount
				var from: Combatant = _fight.combatant(event.source_id)
				if event.ability_id != &"" and from != null and from.def_id == id:
					rows[id]["by_trick"] += event.amount
		return events

	func _marked(trick: StringName) -> bool:
		for hero: Combatant in _fight.heroes:
			for status: CombatStatus in hero.statuses.values():
				if status.ability_id == trick:
					return true
		return false
"""


def play(job: tuple[int, int]) -> dict:
    """The summary of the player's run on a seed for some game minutes, with what WATCH saw."""
    seed, minutes = job
    words = ["sim", f"--seed={seed}", f"--minutes={minutes}", *OPTIONS]
    options = sim_command.options_of(dev.build_parser().parse_args(words))
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "watch.gd"
        script.write_text(WATCH, encoding="utf-8")
        code, output = godot.headless(["-s", script.as_posix(), "--", *options], timeout=900)
    godot.require_clean(code, output, f"seed {seed}")
    summary = json.loads(godot.said(output, "[sim] ")[-1])
    return {**summary, "watch": json.loads(godot.said(output, "[watch] ")[-1])}


def play_all() -> tuple[list[dict], list[dict]]:
    """The long runs, and the short ones."""
    jobs = [(seed, LONG_MINUTES) for seed in LONG_SEEDS]
    runs = side_by_side(play, [*jobs, *((seed, SHORT_MINUTES) for seed in SHORT_SEEDS)])
    return runs[: len(jobs)], runs[len(jobs) :]


def flat(run: dict) -> dict[str, float]:
    """The hour of each milestone [run] reached after its start, a part's name after its own; the
    areas opened left out."""
    found = {}
    for name, hours in run["milestones"].items():
        parts = hours if isinstance(hours, dict) else {"": hours}
        for part, hour in parts.items():
            if hour and name != "area_opened":
                found[f"{name}.{part}" if part else name] = hour
    return found


def at(run: dict, minutes: int) -> dict:
    """[run]'s row at the end of game minute [minutes]."""
    row = run["series"][minutes // SPAN - 1]
    if row["game_minutes"] != minutes:
        raise AssertionError(f"row {minutes // SPAN - 1} is of minute {row['game_minutes']}")
    return row


def wipes_by_area(runs: list[dict]) -> dict[str, tuple[int, float]]:
    """The wipes in each area and the real hours spent there, by the area each row ends in."""
    found: dict[str, tuple[int, float]] = {}
    for run in runs:
        start = 0.0
        for row in run["series"]:
            wipes, hours = found.get(row["area"], (0, 0.0))
            found[row["area"]] = (wipes + row["wipes"], hours + row["real_hours"] - start)
            start = row["real_hours"]
    return found


def quest_worth(runs: list[dict]) -> dict[str, float]:
    """The gold and the XP of the mean quest of [runs], each over what a fight won gives of it
    beside what the quests pay."""
    done = sum(run["quests"]["done"] for run in runs)
    won = sum(row["fights_won"] for run in runs for row in run["series"])
    gained = {
        "gold": sum(run["series"][-1]["gold_gained"] for run in runs),
        "xp": sum(row["xp_an_hour"] for run in runs for row in run["series"]) * SPAN / HOUR,
    }
    worth = {}
    for what, all_of_it in gained.items():
        paid = sum(run["quests"][what] for run in runs)
        worth[what] = (paid / done) / ((all_of_it - paid) / won)
    return worth


def camp_tops() -> dict[str, int]:
    """Each Camp upgrade's highest rank, by its id."""
    tops: dict[str, int] = {}
    for path in (shell.ROOT / "data" / "upgrades").glob("*.tres"):
        text = path.read_text(encoding="utf-8")
        # The Colony's shelf (UpgradeDef.Shelf).
        if not re.search(r"^shelf = 1$", text, re.MULTILINE):
            tops[path.stem] = int(re.search(r"^max_rank = (\d+)", text, re.MULTILINE)[1])
    return tops


class TheGameByTheHour(unittest.TestCase):
    long: list[dict]
    short: list[dict]

    @classmethod
    def setUpClass(cls) -> None:
        cls.long, cls.short = play_all()
        cls.first = cls.long[0]

    # --- The hours ----------------------------------------------------------------------------

    def held(self, table: dict[str, float], band: float, runs: list[dict]) -> None:
        for name, then in table.items():
            now = [flat(run).get(name) for run in runs]
            with self.subTest(milestone=name):
                self.assertNotIn(None, now, "it is reached on every seed")
                moved = mean(now) / then - 1
                self.assertLessEqual(abs(moved), band, f"{then} to {mean(now):.3f}: {now}")

    def test_the_milestones_come_when_they_did(self) -> None:
        self.held(EARLY, EARLY_BAND, self.long + self.short)
        self.held(LATER, LATER_BAND, self.long)
        reached = set.intersection(*(set(flat(run)) for run in self.long))
        self.assertEqual(reached, {*EARLY, *LATER}, "a row for each reached on every long seed")

    def test_the_game_keeps_the_shape_it_is_fitted_to(self) -> None:
        for name, (soonest, latest) in WINDOWS.items():
            hours = [flat(run)[name] for run in self.long]
            with self.subTest(milestone=name):
                self.assertGreaterEqual(mean(hours), soonest, hours)
                self.assertLessEqual(mean(hours), latest, hours)

    def test_an_area_opens_as_the_guardian_before_it_falls(self) -> None:
        for run in self.long:
            told = run["milestones"]
            self.assertEqual(told["area_opened"][AREAS[0]], 0.0, "open from the start")
            for area, opened in OPENS.items():
                self.assertEqual(told["area_opened"][opened], told["guardian_beaten"][area], opened)

    def test_it_follows_the_areas_down_and_the_last_things_are_far_off(self) -> None:
        run, told = self.first, self.first["milestones"]
        self.assertEqual((run["area"], run["open_areas"]), (AREAS[-1], AREAS))
        hours = [told["area_opened"][area] for area in AREAS]
        self.assertEqual(hours, sorted(hours))
        self.assertEqual(hours, [round(hour, 2) for hour in hours], "to two decimals")
        self.assertEqual(set(told["guardian_beaten"]), set(AREAS))
        self.assertEqual(set(told["level"]), {"10", "24", "50", "100"})
        self.assertEqual(set(told["upgrade_maxed"]), set(run["upgrades"]))
        self.assertIsNone(told["level"]["100"])
        for far in ("camp_maxed", "colony_maxed", "four_capped", "all_capped"):
            self.assertIsNone(told[far], far)

    # --- Fights -------------------------------------------------------------------------------

    def test_a_guardian_s_signature_is_worth_feeling(self) -> None:
        # Over the seeds together: each has one won fight with a guardian, and a short one can be
        # over before its signature lands.
        for guardian in GUARDIANS:
            fights = [run["guardians"][guardian] for run in self.long]
            taken = sum(fight["taken"] for fight in fights)
            share = sum(fight["by_signature"] for fight in fights) / taken
            self.assertGreaterEqual(share, SIGNATURE_SHARE, f"{guardian}: {fights}")

    def test_the_party_wipes_as_often(self) -> None:
        now = wipes_by_area(self.long)
        self.assertEqual(set(now), set(WIPES))
        judged = {area: [area] for area, (wipes, _) in WIPES.items() if wipes >= WIPES_ENOUGH}
        for name, areas in {"every area": AREAS, **judged}.items():
            then, rate = (
                sum(table[area][0] for area in areas) / sum(table[area][1] for area in areas)
                for table in (WIPES, now)
            )
            with self.subTest(where=name):
                self.assertLessEqual(abs(rate / then - 1), WIPES_BAND, f"{then} to {rate}: {now}")

    def test_a_monster_s_trick_is_worth_feeling(self) -> None:
        # Over every seed that met the monster: a seed's share strays from the mean of many by a
        # third of it, so three alone can be a fifth off.
        watched = [run["watch"] for run in self.long + self.short]
        self.assertEqual(set(watched[0]), {*OF_THE_DAMAGE, *OF_THE_TIME})
        for part, whole, monsters in (
            ("by_trick", "taken", OF_THE_DAMAGE),
            ("marked", "ticks", OF_THE_TIME),
        ):
            for monster in monsters:
                met = [rows[monster] for rows in watched if rows[monster][whole]]
                self.assertGreaterEqual(len(met), len(self.long), f"{monster} is met")
                shares = [row[part] / row[whole] for row in met]
                self.assertGreaterEqual(mean(shares), TRICK_SHARE, f"{monster}: {shares}")

    # --- Quests and skills --------------------------------------------------------------------

    def test_a_quest_pays_what_it_did(self) -> None:
        for what, now in quest_worth(self.long).items():
            then = QUEST_WORTH[what]
            self.assertLessEqual(abs(now / then - 1), QUEST_BAND, f"{what}: {then} to {now:.3f}")

    def ranked(self, skill: str, rank: int) -> list[float]:
        """The hour [skill] reached [rank] on each long seed, past every hour for never."""
        hours = [run["skill_ranks"][skill][str(rank)] for run in self.long]
        return [float("inf") if hour is None else hour for hour in hours]

    def test_a_skill_ranks_with_use_in_good_time(self) -> None:
        for run in self.long:
            self.assertEqual(set(run["skill_ranks"]), {*HELD, "trapspotter"}, "every skill")
            for skill, ranks in run["skill_ranks"].items():
                self.assertEqual(list(ranks), ["2", "3", "4", "5"], skill)
                reached = [hour for hour in ranks.values() if hour is not None]
                self.assertEqual(reached, sorted(reached), f"{skill}'s, in order")
                self.assertEqual(bool(reached), skill in HELD, f"{skill} is used if it is held")
        # Used most: the first to its last rank on the mean of the seeds.
        most = min(HELD, key=lambda skill: mean(self.ranked(skill, 5)))
        self.assertLessEqual(mean(self.ranked(most, 2)), RANK_2_BY, most)
        self.assertGreaterEqual(mean(self.ranked(most, 5)), RANK_5_BETWEEN[0], most)
        self.assertLessEqual(mean(self.ranked(most, 5)), RANK_5_BETWEEN[1], most)

    # --- One seed's player, hour by hour ------------------------------------------------------

    def test_the_four_stay_together_and_the_bench_grows_behind_them(self) -> None:
        row = at(self.first, HOUR)
        self.assertEqual(len(self.first["heroes"]), 4)
        self.assertLessEqual(row["level_highest"] - row["level_lowest"], 1, "after an hour")
        row = at(self.first, 10 * HOUR)
        bench = row["bench_levels"]
        self.assertTrue(bench, "someone is benched")
        self.assertGreater(row["upgrades"]["drill_yard"], 0, "and the Drill Yard teaches them")
        self.assertGreater(max(bench), BENCH_ABOVE)
        self.assertLess(max(bench), row["level_lowest"], "never past the four")

    def test_the_camp_keeps_buying_and_the_colony_runs_long(self) -> None:
        # With a swap for a short resource, a party that left an area's behind still buys its
        # upgrade: none is below rank 10, but one whose highest it is.
        row = at(self.first, 600)
        ranks, tops = row["upgrades"], camp_tops()
        self.assertLessEqual(set(tops), set(ranks), "every Camp upgrade is in the row")
        for name, top in tops.items():
            if top != LOWEST_RANK:
                self.assertGreaterEqual(ranks[name], LOWEST_RANK, f"{name}: {ranks}")
        self.assertLess(row["gold"], GOLD_HELD_BELOW, "gold held is spent")
        self.assertGreater(ranks["colony_banner"], BANNER_ABOVE)
        self.assertLess(ranks["deep_lore"], LORE_BELOW)

    def test_the_rows_count_the_resources_gathered(self) -> None:
        # Three real hours: the Colony's first ranks, which ask of every resource, are bought.
        rows = [row for row in self.first["series"] if row["game_minutes"] <= 3 * HOUR]
        resources = {path.stem for path in (shell.ROOT / "data" / "resources").glob("*.tres")}
        before = dict.fromkeys(resources, 0)
        for row in rows:
            gathered = row["resources_gathered"]
            self.assertEqual(set(gathered), resources)
            for name in resources:
                self.assertGreaterEqual(gathered[name], before[name], f"{name} never falls")
                self.assertGreaterEqual(gathered[name], row["resources"][name], f"{name} held")
            before = gathered
        spent = [name for name in resources if before[name] > rows[-1]["resources"][name]]
        self.assertTrue(spent, "a rank paid in resources shows as gathered and not held")


def print_tables() -> None:
    """Play the runs and print the tables they would be held to."""
    long, short = play_all()
    for title, names, runs in (("EARLY", EARLY, long + short), ("LATER", LATER, long)):
        print(title, {name: round(mean(flat(run)[name] for run in runs), 3) for name in names})
    print("WIPES", {area: (n, round(hours, 2)) for area, (n, hours) in wipes_by_area(long).items()})
    print("QUEST_WORTH", {what: round(worth, 3) for what, worth in quest_worth(long).items()})


if __name__ == "__main__":
    print_tables()
