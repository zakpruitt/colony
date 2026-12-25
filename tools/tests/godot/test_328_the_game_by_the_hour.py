"""Acceptance tests for spec 328, R1 to R4: one player's runs, each played once, and all that is
asked of them; each test's name or first line says which spec asked it.

The player buys, spends and follows the areas on winding stages. On seeds 1 to 3 it plays fifteen
real hours (the Deep Maw falls near thirteen), a row every 5 game minutes and every fight watched;
on seeds 4 to 12 it plays the first four.

A test of this player reads these runs: one asked at some hour reads the row of that hour
(`at`), and a milestone is held to the one table of hours here (EARLY and LATER). A spec that moves
the hours on purpose records the table again: `python tools/dev.py sim` with PLAYER's options on
seeds 1 to 12, the mean of each milestone.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import json
import re
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from test_sim_command import ROOT, run_sim

sys.path.insert(0, str(ROOT / "tools"))
import dev  # noqa: E402

AREAS = ["mossy_hollow", "claypits", "old_crypt", "ember_deep"]
RESOURCES = {"clay", "embers", "glowcaps", "old_bones"}
SPAN = 5  # game minutes in a row of --series
PLAYER = ("--winding", "--travel", "--buy-upgrades", "--spend-talents", f"--series={SPAN}")
# The seeds played past the Deep Maw's fall, and for how many game minutes.
LONG_SEEDS = (1, 2, 3)
LONG_MINUTES = 1350
# The seeds played for the first hours alone: an hour past the 300 minutes of an early milestone, so
# a seed slower than any of these still reaches it and is counted in its mean.
SHORT_SEEDS = tuple(range(4, 13))
SHORT_MINUTES = 360

# The mean real hour of each milestone every seed reaches within 300 game minutes, over seeds 1 to
# 12, and how far that mean may move. An area opens as the guardian before it falls, so it has no
# row. Seeds 13 to 24 have means up to 5% away.
EARLY_BAND = 0.08
EARLY = {
    "guardian_beaten.mossy_hollow": 0.348,
    "level.10": 0.369,
    "upgrade_maxed.field_medicine": 1.065,
    "upgrade_maxed.quick_march": 1.182,
    "guardian_beaten.claypits": 2.149,
    "level.24": 2.733,
    "tree_full": 2.733,
}
# The same of every later milestone, over LONG_SEEDS. Seeds 4 to 6 have means up to 13% away.
LATER_BAND = 0.15
LATER = {
    "guardian_beaten.old_crypt": 5.803,
    "guardian_beaten.ember_deep": 12.720,
}

OPENS = {"mossy_hollow": "claypits", "claypits": "old_crypt", "old_crypt": "ember_deep"}
GUARDIANS = ("slime_king", "clay_colossus", "bone_lord", "deep_maw")
# The least share of the damage taken in the guardian fights won that is the signature's.
SIGNATURE_SHARE = 0.2

# The wipes in each area of the long runs and the real hours spent in it, all seeds together, and
# how far the wipes an hour may move: over every area, and in one with WIPES_ENOUGH to judge. Nearly
# every wipe is a guardian's, so this holds how soon a beaten party tries again (wary for half as
# long, it wipes 54% oftener) and says little of an ordinary fight's danger: with every ordinary
# monster striking six times as hard it moves by 6%, and the early hours above fail long before.
WIPES = {
    "mossy_hollow": (9, 1.00),
    "claypits": (48, 5.22),
    "old_crypt": (94, 11.11),
    "ember_deep": (220, 27.67),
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
# paying as a plain one these are 0.21 and 0.13, and with skill ranks paying nothing more 0.20 and
# 0.12, so either alone is outside the band; seeds 4 to 6 give 0.30 and 0.19.
QUEST_WORTH = {"gold": 0.296, "xp": 0.176}
QUEST_BAND = 0.15

# The skills of the starting four; nobody of theirs has Trapspotter.
HELD = ("lockpicker", "mender", "runereader", "strongarm")
RANK_2_BY = 40 / 60
RANK_5_BETWEEN = (8.0, 14.0)

UPGRADES = ROOT / "data" / "upgrades"
LOWEST_RANK = 10
GOLD_HELD_BELOW = 200_000
BANNER_ABOVE = 5
LORE_BELOW = 15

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
	var _credit := AbilityCredit.new()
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
			_credit.observe(event)
			if event.kind != SimEvent.Kind.HIT or event.target_id >= Expedition.FIRST_MONSTER_ID:
				continue
			for id: StringName in _here:
				rows[id]["taken"] += event.amount
				var from: Combatant = _fight.combatant(event.source_id)
				if _credit.key() != "" and from != null and from.def_id == id:
					rows[id]["by_trick"] += event.amount
		return events

	func _marked(trick: StringName) -> bool:
		for hero: Combatant in _fight.heroes:
			for status: CombatStatus in hero.statuses.values():
				if status.ability_id == trick:
					return true
		return false
"""


def play_watched(script: Path, seed: int) -> dict:
    """The summary of PLAYER's long run on [seed], played by WATCH, its rows under "watch"."""
    options = [f"--seed={seed}", f"--minutes={LONG_MINUTES}", *PLAYER]
    options = [option if "=" in option else f"{option}=true" for option in options]
    code, output = dev.godot(["-s", script.as_posix(), "--", *options], timeout=900)
    dev.require_clean(code, output, "the watched run")
    told = dict(re.findall(r"^\[(sim|watch)\] (.*)$", output, re.MULTILINE))
    if len(told) != 2:
        raise AssertionError(f"the watched run told only {sorted(told)}\n{output}")
    return {**json.loads(told["sim"]), "watch": json.loads(told["watch"])}


def play_short(seed: int) -> dict:
    return run_sim(f"--seed={seed}", f"--minutes={SHORT_MINUTES}", *PLAYER)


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


def mean(values: list[float]) -> float:
    return sum(values) / len(values)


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
        "xp": sum(row["xp_an_hour"] for run in runs for row in run["series"])
        * runs[0]["series"][0]["real_hours"],
    }
    worth = {}
    for what, all_of_it in gained.items():
        paid = sum(run["quests"][what] for run in runs)
        worth[what] = (paid / done) / ((all_of_it - paid) / won)
    return worth


def camp_ranks() -> dict[str, int]:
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


class TheGameByTheHourTest(unittest.TestCase):
    long: list[dict]
    short: list[dict]

    @classmethod
    def setUpClass(cls) -> None:
        dev.ensure_imported()
        with tempfile.TemporaryDirectory() as folder, ThreadPoolExecutor(4) as pool:
            script = Path(folder) / "watch.gd"
            script.write_text(WATCH, encoding="utf-8")
            long = pool.map(lambda seed: play_watched(script, seed), LONG_SEEDS)
            short = pool.map(play_short, SHORT_SEEDS)
            cls.long, cls.short = list(long), list(short)

    # --- The hours ---------------------------------------------------------------------------

    def held(self, table: dict[str, float], band: float, runs: list[dict]) -> None:
        for name, then in table.items():
            now = [flat(run).get(name) for run in runs]
            with self.subTest(milestone=name):
                self.assertNotIn(None, now, f"{name} is reached on every seed: {now}")
                moved = mean(now) / then - 1
                self.assertLessEqual(
                    abs(moved), band, f"{name}: {then} to {mean(now):.3f} ({moved:+.1%}): {now}"
                )

    def test_328_r3_early_milestones_come_when_they_did(self) -> None:
        self.held(EARLY, EARLY_BAND, self.long + self.short)

    def test_328_r3_later_milestones_come_when_they_did(self) -> None:
        self.held(LATER, LATER_BAND, self.long)

    def test_328_r2_the_table_holds_every_milestone(self) -> None:
        reached = set.intersection(*(set(flat(run)) for run in self.long))
        self.assertEqual(reached, {*EARLY, *LATER}, "the milestones reached on every long seed")

    def test_298_r5_an_area_opens_as_its_guardian_falls(self) -> None:
        for run in self.long:
            milestones = run["milestones"]
            for area, opened in OPENS.items():
                fell = milestones["guardian_beaten"][area]
                self.assertEqual(milestones["area_opened"][opened], fell, f"{opened} opens")

    # --- Fights ------------------------------------------------------------------------------

    def test_298_r5_a_signature_is_worth_feeling(self) -> None:
        # Over the seeds together: each has one won fight with a guardian, and a short one can be
        # over before its signature lands.
        for guardian in GUARDIANS:
            fights = [run["guardians"][guardian] for run in self.long]
            taken = sum(fight["taken"] for fight in fights)
            share = sum(fight["by_signature"] for fight in fights) / taken
            self.assertGreaterEqual(share, SIGNATURE_SHARE, f"{guardian}, seeds 1 to 3: {fights}")

    def test_308_r3_the_party_wipes_as_often(self) -> None:
        now = wipes_by_area(self.long)
        self.assertEqual(set(now), set(WIPES), f"{now}")
        judged = {area: [area] for area, (wipes, _) in WIPES.items() if wipes >= WIPES_ENOUGH}
        for name, areas in {"every area": AREAS, **judged}.items():
            then, rate = (
                sum(table[area][0] for area in areas) / sum(table[area][1] for area in areas)
                for table in (WIPES, now)
            )
            with self.subTest(where=name):
                moved = rate / then - 1
                self.assertLessEqual(abs(moved), WIPES_BAND, f"{then} to {rate} an hour: {now}")

    def test_308_r3_a_trick_is_worth_feeling(self) -> None:
        watched = [run["watch"] for run in self.long]
        self.assertEqual(set(watched[0]), {*OF_THE_DAMAGE, *OF_THE_TIME})
        for part, whole, monsters in (
            ("by_trick", "taken", OF_THE_DAMAGE),
            ("marked", "ticks", OF_THE_TIME),
        ):
            for monster in monsters:
                shares = [rows[monster][part] / rows[monster][whole] for rows in watched]
                self.assertGreaterEqual(mean(shares), TRICK_SHARE, f"{monster}: {shares}")

    # --- Quests and skills -------------------------------------------------------------------

    def test_311_r5_quests_pay_more_by_size_and_by_rank(self) -> None:
        for what, now in quest_worth(self.long).items():
            then = QUEST_WORTH[what]
            with self.subTest(what=what):
                moved = now / then - 1
                self.assertLessEqual(abs(moved), QUEST_BAND, f"{what}: {then} to {now:.3f} fights")

    def ranked(self, skill: str, rank: int) -> list[float]:
        """The hour [skill] reached [rank] on each long seed, past every hour for never."""
        hours = [run["skill_ranks"][skill][str(rank)] for run in self.long]
        return [float("inf") if hour is None else hour for hour in hours]

    def test_312_r6_the_summary_tells_the_ranks(self) -> None:
        for run in self.long:
            self.assertEqual(set(run["skill_ranks"]), {*HELD, "trapspotter"}, "every skill")
            for skill, ranks in run["skill_ranks"].items():
                self.assertEqual(list(ranks), ["2", "3", "4", "5"], skill)
                reached = [hour for hour in ranks.values() if hour is not None]
                self.assertEqual(reached, sorted(reached), f"{skill}'s, in order")
                self.assertEqual(bool(reached), skill in HELD, f"{skill} is used if it is held")

    def test_312_r6_the_skill_used_most_ranks_in_good_time(self) -> None:
        # Used most: the first to its last rank on the mean of the seeds.
        most = min(HELD, key=lambda skill: mean(self.ranked(skill, 5)))
        second = self.ranked(most, 2)
        self.assertLessEqual(mean(second), RANK_2_BY, f"{most}'s rank 2: {second}")
        last = self.ranked(most, 5)
        self.assertGreaterEqual(mean(last), RANK_5_BETWEEN[0], f"{most}'s rank 5: {last}")
        self.assertLessEqual(mean(last), RANK_5_BETWEEN[1], f"{most}'s rank 5: {last}")

    # --- One seed's player, hour by hour -----------------------------------------------------

    def test_221_r2_travel_follows_the_areas(self) -> None:
        # That without --travel it never leaves is held where that player plays (spec 110's runs).
        run = self.long[0]
        self.assertEqual(run["area"], "ember_deep", "it followed the areas down")
        self.assertEqual(run["open_areas"], AREAS, "every area open")

    def test_221_r4_milestones_in_real_hours(self) -> None:
        run = self.long[0]
        milestones = run["milestones"]
        opened = milestones["area_opened"]
        self.assertEqual(set(opened), set(AREAS), "every area listed")
        hours = [opened[area] for area in AREAS]
        self.assertTrue(all(hour is not None for hour in hours), f"every area opened: {hours}")
        self.assertEqual(hours, sorted(hours), "in rising order")
        self.assertEqual(hours[0], 0.0, "the first area is open from the start")
        self.assertEqual(round(hours[1], 2), hours[1], "to two decimals")
        self.assertEqual(set(milestones["guardian_beaten"]), set(AREAS))
        self.assertEqual(set(milestones["level"]), {"10", "24", "50", "100"})
        self.assertIsNone(milestones["level"]["100"], "level 100 is far off")
        self.assertIsNone(milestones["camp_maxed"])
        self.assertEqual(set(milestones["upgrade_maxed"]), set(run["upgrades"]))

    def test_222_r7_the_four_stay_together(self) -> None:
        row = at(self.long[0], 90)
        levels = (row["level_lowest"], row["level_highest"])
        self.assertEqual(len(self.long[0]["heroes"]), 4, "four heroes going down")
        self.assertLessEqual(levels[1] - levels[0], 1, f"within a level after an hour: {levels}")

    def test_223_r6_the_camp_keeps_buying(self) -> None:
        # With a swap for a short resource, a party that left an area's behind still buys its
        # upgrade: after 600 game minutes none is below rank 10, but one whose highest it is.
        row = at(self.long[0], 600)
        ranks: dict[str, int] = row["upgrades"]
        tops = camp_ranks()
        self.assertLessEqual(set(tops), set(ranks), "every Camp upgrade is in the row")
        for upgrade_id, top in tops.items():
            if top == LOWEST_RANK:
                continue
            self.assertGreaterEqual(ranks[upgrade_id], LOWEST_RANK, f"{upgrade_id}: {ranks}")
        self.assertLess(row["gold"], GOLD_HELD_BELOW, "gold held is spent")

    def test_225_r7_the_colony_is_bought_and_runs_long(self) -> None:
        ranks: dict[str, int] = at(self.long[0], 600)["upgrades"]
        self.assertGreater(ranks["colony_banner"], BANNER_ABOVE, f"War Banner is bought: {ranks}")
        self.assertLess(ranks["deep_lore"], LORE_BELOW, f"Deep Lore runs long: {ranks}")
        self.assertIsNone(self.long[0]["milestones"]["colony_maxed"], "the Colony is far from done")

    def test_244_r3_rows_count_the_resources_gathered(self) -> None:
        # Three real hours: the Colony's first ranks, which ask of every resource, are bought.
        rows = [row for row in self.long[0]["series"] if row["game_minutes"] <= 270]
        self.assertEqual(len(rows), 270 // SPAN)
        before = {name: 0 for name in RESOURCES}
        for i, row in enumerate(rows):
            gathered = row["resources_gathered"]
            self.assertEqual(set(gathered), RESOURCES, f"row {i}'s resources")
            for name in RESOURCES:
                self.assertGreaterEqual(gathered[name], before[name], f"{name} never falls")
                self.assertGreaterEqual(
                    gathered[name], row["resources"][name], f"row {i}: {name} held"
                )
            before = gathered
        last = rows[-1]
        self.assertGreater(sum(before.values()), 0, "something gathered")
        spent = [name for name in RESOURCES if before[name] > last["resources"][name]]
        self.assertTrue(spent, "a rank paid in resources shows as gathered and not held")


if __name__ == "__main__":
    unittest.main()
