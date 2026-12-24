"""Acceptance test for spec 308, R3: with a trick in every area the game is as long as it was.

A player who buys, spends and follows the areas on winding stages, over seeds 1 to 3: the hour of
every milestone the runs reach, and the wipes an hour in each area, against the code before four
monsters had a trick; and how much of the fights with each of the four its trick is.
The runs are the 1200 game minutes the spec names, carried on until the Deep Maw falls (two seeds
beat it just after them), so every milestone inside the 1200 is held and the Deep Maw's too.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from test_sim_command import ROOT, run_sim

sys.path.insert(0, str(ROOT / "tools"))
import dev  # noqa: E402

SPAN = 5  # game minutes in a row of --series
PLAYER = (
    "--minutes=1500",
    "--winding",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--stop-beaten=ember_deep",
    f"--series={SPAN}",
)
SEEDS = (1, 2, 3)
# The real hours of each milestone these runs reach, before the tricks, on seeds 1, 2 and 3.
BEFORE = {
    "guardian_beaten.mossy_hollow": (0.37, 0.38, 0.35),
    "guardian_beaten.claypits": (2.35, 2.24, 1.92),
    "guardian_beaten.old_crypt": (7.23, 5.33, 6.00),
    "guardian_beaten.ember_deep": (14.10, 13.82, 13.01),
    "area_opened.claypits": (0.37, 0.38, 0.35),
    "area_opened.old_crypt": (2.35, 2.24, 1.92),
    "area_opened.ember_deep": (7.23, 5.33, 6.00),
    "level.10": (0.40, 0.41, 0.37),
    "level.24": (3.40, 2.76, 2.78),
    "tree_full": (3.40, 2.76, 2.78),
    "upgrade_maxed.field_medicine": (1.12, 0.98, 1.05),
    "upgrade_maxed.quick_march": (1.30, 1.18, 1.12),
}
# The wipes in each area of the same runs, and the real hours spent in it, all seeds together.
WIPES_BEFORE = {
    "mossy_hollow": (9, 1.00),
    "claypits": (48, 5.44),
    "old_crypt": (96, 12.00),
    "ember_deep": (181, 22.39),
}
# How far the mean of the seeds, any one of them, and an area's wipes an hour may move.
MEAN_BAND = 0.05
SEED_BAND = 0.12
# Spec 310 gave each hero one skill, so the starting four open fewer caches and buy the first ranks
# later: Field Medicine maxed may move further, on the mean and on a seed.
# Spec 309 has the whole party walk in to a quest and shortens the work to pay for it. The Clay
# Colossus falls 5.2% early on the mean of these three seeds, and level 24 comes 5.0% early; over
# seeds 1 to 12 the Colossus moved by 0.1% and level 24 by 0.2%, so the mean of three may move a
# little further.
# Spec 311 has quests pay by their size: seed 2 maxes Field Medicine at 1.17 hours where it was 1.15,
# which is 19.4% after BEFORE and was 17.3%, so a seed may move by 20% there. The mean of the three
# came 0.3% sooner.
# Spec 312's practised skills work quicker and pay more: the Bone Lord falls 6.2% before BEFORE on
# the mean and the Deep Maw 6.8%, of which 2.8% and 3.9% are that spec's.
LATER_BANDS = {
    "guardian_beaten.old_crypt": (0.07, SEED_BAND),
    "area_opened.ember_deep": (0.07, SEED_BAND),
    "guardian_beaten.ember_deep": (0.07, SEED_BAND),
    "upgrade_maxed.field_medicine": (0.12, 0.20),
    "guardian_beaten.claypits": (0.06, SEED_BAND),
    "area_opened.old_crypt": (0.06, SEED_BAND),
    "level.24": (0.06, SEED_BAND),
    "tree_full": (0.06, SEED_BAND),
}
WIPES_BAND = 0.2
# The least part of the fights with a monster that its trick is: of the damage the heroes take in
# them, or of the time, one of them bearing it.
SHARE = 0.1
OF_THE_DAMAGE = ("ogre", "fire_imp")
OF_THE_TIME = ("spider", "wraith")

# Plays the same player with every fight watched. A row for each of the four: the ticks of the
# fights it was in, those with a hero bearing its trick, what the heroes took in them, and what of
# it the trick and what it left dealt.
WATCH = """extends SceneTree

const MINUTES: int = 900


func _init() -> void:
	var sim := Simulation.new(OS.get_cmdline_user_args()[0].to_int(), Labyrinth.Shape.WINDING)
	var credit := AbilityCredit.new()
	var rows: Dictionary[StringName, Dictionary] = {}
	for id: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(id)
		if not def.guardian and not def.abilities.is_empty():
			rows[id] = {"ticks": 0, "marked": 0, "taken": 0, "by_trick": 0}
	for i: int in MINUTES * 60 * Simulation.TICKS_PER_SECOND:
		if i % 10 == 0:
			var cheapest: StringName = sim.upgrades.cheapest_affordable(sim.party)
			if cheapest != &"":
				sim.camp.buy_upgrade(cheapest)
			TalentSpender.spend(sim)
		var fight: Battle = sim.expedition.battle
		sim.step()
		if sim.expedition.battle != null:
			fight = sim.expedition.battle
		var here: Array[StringName] = []
		if fight != null:
			for monster: Combatant in fight.monsters:
				if rows.has(monster.def_id) and not here.has(monster.def_id):
					here.append(monster.def_id)
		for id: StringName in here:
			rows[id]["ticks"] += 1
			if _marked(fight, Content.monster(id).abilities[0]):
				rows[id]["marked"] += 1
		for event: SimEvent in sim.drain_events():
			credit.observe(event)
			if event.kind == SimEvent.Kind.AREA_OPENED:
				sim.set_destination(Content.area_ids()[event.amount], 1)
			if event.kind != SimEvent.Kind.HIT or event.target_id >= Expedition.FIRST_MONSTER_ID:
				continue
			for id: StringName in here:
				rows[id]["taken"] += event.amount
				var from: Combatant = fight.combatant(event.source_id)
				if credit.key() != "" and from != null and from.def_id == id:
					rows[id]["by_trick"] += event.amount
	print("[watch] " + JSON.stringify(rows))
	quit(0)


func _marked(fight: Battle, trick: StringName) -> bool:
	for hero: Combatant in fight.heroes:
		for status: CombatStatus in hero.statuses.values():
			if status.ability_id == trick:
				return true
	return false
"""


def watch(script: Path, seed: int) -> dict:
    code, output = dev.godot(["-s", script.as_posix(), "--", str(seed)], timeout=600)
    told = [line for line in output.splitlines() if line.startswith("[watch] ")]
    if code != 0 or not told or "SCRIPT ERROR" in output:
        raise AssertionError(f"the watched run failed (exit {code})\n{output}")
    return json.loads(told[-1][len("[watch] ") :])


def flat(milestones: dict) -> dict:
    """Each milestone the run reached after its start, a part's name after its milestone's."""
    found = {}
    for name, hours in milestones.items():
        parts = hours if isinstance(hours, dict) else {"": hours}
        for part, hour in parts.items():
            if hour:
                found[f"{name}.{part}" if part else name] = hour
    return found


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


class TheGameIsAsLongTest(unittest.TestCase):
    runs: list[dict]
    watched: list[dict]

    @classmethod
    def setUpClass(cls) -> None:
        with ThreadPoolExecutor(len(SEEDS)) as pool:
            cls.runs = list(pool.map(lambda seed: run_sim(f"--seed={seed}", *PLAYER), SEEDS))
            with tempfile.TemporaryDirectory() as folder:
                script = Path(folder) / "watch.gd"
                script.write_text(WATCH, encoding="utf-8")
                cls.watched = list(pool.map(lambda seed: watch(script, seed), SEEDS))

    def test_r3_every_milestone_comes_when_it_did(self) -> None:
        told = [flat(run["milestones"]) for run in self.runs]
        reached = set(told[0]) & set(told[1]) & set(told[2])
        self.assertEqual(reached, set(BEFORE), "the milestones reached on every seed")
        for name, before in BEFORE.items():
            now = [milestones[name] for milestones in told]
            mean_band, seed_band = LATER_BANDS.get(name, (MEAN_BAND, SEED_BAND))
            for seed, then, hour in zip(SEEDS, before, now):
                moved = abs(hour / then - 1)
                self.assertLessEqual(moved, seed_band, f"{name}, seed {seed}: {then} to {hour}")
            moved = abs(sum(now) / sum(before) - 1)
            self.assertLessEqual(moved, mean_band, f"{name} on the mean: {before} to {now}")

    def test_r3_the_party_wipes_as_often(self) -> None:
        now = wipes_by_area(self.runs)
        self.assertEqual(set(now), set(WIPES_BEFORE))
        for area, (wipes, hours) in WIPES_BEFORE.items():
            then = wipes / hours
            rate = now[area][0] / now[area][1]
            self.assertLessEqual(abs(rate / then - 1), WIPES_BAND, f"{area}: {then} to {rate}")

    def test_r3_a_trick_is_worth_feeling(self) -> None:
        self.assertEqual(set(self.watched[0]), {*OF_THE_DAMAGE, *OF_THE_TIME})
        for part, whole, monsters in (
            ("by_trick", "taken", OF_THE_DAMAGE),
            ("marked", "ticks", OF_THE_TIME),
        ):
            for monster in monsters:
                shares = [run[monster][part] / run[monster][whole] for run in self.watched]
                mean = sum(shares) / len(shares)
                self.assertGreaterEqual(mean, SHARE, f"{monster}, seeds {SEEDS}: {shares}")


if __name__ == "__main__":
    unittest.main()
