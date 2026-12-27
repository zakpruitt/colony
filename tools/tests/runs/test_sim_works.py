"""The player of the camp's works and of their second round (`sim --works`): colonies whose fights
decide when each of them begins, and one that wants for nothing. Each run is played once."""

from __future__ import annotations

import functools
import json
import re
import tempfile
import unittest
from pathlib import Path

from devkit import godot, shell
from tests.runs.playing import AREAS, HOUR, PLAYER, mean, side_by_side, sim

DATA = shell.ROOT / "data"
WORKER = (*PLAYER, "--travel", "--recruit", "--rotate", "--gather", "--works", f"--series={HOUR}")
# The colonies that live by their fights, asked for what they have with hours to spare: on twelve
# seeds the kiln and the apothecary stand by hour 12. The first tonics can take until hour 18, so
# those are looked for over the three. Bricks are asked of the rich colony: by the time the kiln
# stands here the upgrades have had the clay, a haul brings 36 of the 40 a batch takes, and ten
# of the twelve seeds fire none in these hours.
SEEDS = (1, 2, 3)
HOURS = 20
KILN_BETWEEN = (7.0, 12.0)
# When such a colony has made enough for the rest turns on what its fights leave it at each look:
# the first draught is poured at hour 14 on one seed and not yet at 36 on another. One that wants
# for nothing has every price at hand at every look, so its hours are the works' own: on any seed
# the kiln has fired and the Beacon's footing stands at hour 6, and by hour 10 the tree is watered
# and a draught poured.
RICH_HOURS = 12
# The kinds of thing a request asks for.
ASKED = {"kills", "champions", "caches", "quests", "guardian"}

# Plays the run's own player of the works over a game that has what each look is given: at each
# look the clay it holds is set, the room and the batches it could pay are noted, and after the step
# that carries the look out, the batches queued. The gold builds the kiln at the first look and its
# other levels, which hold more, from the seventh.
FEED = """extends SceneTree

const KILN: StringName = &"kiln"
const CLAY: Array[int] = [0, 40, 40, 39, 80, 0, 400, 400, 60, 400, 400, 120]


func _init() -> void:
	var sim := Simulation.new(2, Labyrinth.Shape.WINDING)
	sim.set_auto_push(false)
	for id: StringName in Content.area_ids():
		sim.expedition.travel.open[id] = true
	var player := WorksPlayer.new(2.0, false, false, false, false)
	var shop: WorkshopDef = Content.workshop(KILN)
	var rows: Array[Dictionary] = []
	for turn: int in CLAY.size():
		sim.party.set_resource(&"clay", CLAY[turn])
		sim.party.set_resource(&"embers", 10_000)
		sim.party.gold = 10_000_000 if turn >= 6 else shop.level_gold[0]
		var level: int = sim.works.level(KILN)
		var room: int = shop.level_holds[level - 1] - sim.works.held(KILN) if level > 0 else 0
		var payable: int = CLAY[turn] / shop.inputs[&"clay"]
		player.look(sim)
		var queued: int = 0
		for i: int in player.look_ticks:
			sim.step()
			for event: SimEvent in sim.drain_events():
				if i > 0 or event.kind != SimEvent.Kind.BATCH_QUEUED:
					continue
				queued += 1 if Content.workshop_ids()[event.source_id] == KILN else 0
		rows.append({"room": room, "payable": payable, "queued": queued})
	print("[feed] " + JSON.stringify(rows))
	quit(0)
"""


def numbers(path: str, field: str) -> list[int]:
    """The numbers of a field, one or a list, of a resource under data/."""
    text = (DATA / path).read_text(encoding="utf-8")
    told = re.search(rf"^{field} = (.+)$", text, re.MULTILINE)[1]
    return [int(number) for number in re.findall(r"\d+", told)]


def fed_kiln() -> list[dict]:
    """What FEED tells of each look."""
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "feed.gd"
        script.write_text(FEED, encoding="utf-8")
        code, output = godot.headless(["-s", script.as_posix()], timeout=900)
    godot.require_clean(code, output, "the fed kiln")
    return json.loads(godot.said(output, "[feed] ")[-1])


def rich_colony() -> dict:
    """The run of a colony that wants for nothing: a new game with every area open, and more gold
    and more of each resource than its player gets through."""
    held = sorted(path.stem for path in (DATA / "resources").glob("*.tres"))
    with tempfile.TemporaryDirectory() as folder:
        start = Path(folder) / "rich.save"
        sim("--minutes=0.1", f"--write-save={start}")
        save = json.loads(start.read_text(encoding="utf-8"))
        save.update(open_areas=AREAS, gold=10**12)
        save.update(resources=dict.fromkeys(held, 10**6), gathered=held)
        start.write_text(json.dumps(save), encoding="utf-8")
        return sim(f"--save={start}", f"--minutes={RICH_HOURS * HOUR}", *WORKER)


class TheWorks(unittest.TestCase):
    looks: list[dict]
    runs: dict[int, dict]
    rich: dict

    @classmethod
    def setUpClass(cls) -> None:
        def live(seed: int) -> dict:
            return sim(f"--seed={seed}", f"--minutes={HOURS * HOUR}", *WORKER)

        plays = [*(functools.partial(live, seed) for seed in SEEDS), rich_colony, fed_kiln]
        *runs, cls.rich, cls.looks = side_by_side(lambda play: play(), plays)
        cls.runs = dict(zip(SEEDS, runs))

    def every_run(self) -> dict[str, dict]:
        """The seeds' runs and the rich colony's, by what a failure calls them."""
        return {**{f"seed {seed}": run for seed, run in self.runs.items()}, "rich": self.rich}

    def test_the_kiln_is_fed_at_every_look_what_it_has_room_and_clay_for(self) -> None:
        for turn, look in enumerate(self.looks):
            self.assertEqual(look["queued"], min(look["room"], look["payable"]), f"look {turn}")
        self.assertTrue(any(look["queued"] > 1 for look in self.looks), "setup: room for several")
        self.assertTrue(any(look["room"] > look["payable"] for look in self.looks), "setup: short")
        self.assertTrue(
            any(look["payable"] > look["room"] for look in self.looks), "setup: to spare"
        )

    def test_the_bench_goes_on_trips(self) -> None:
        for name, run in self.every_run().items():
            self.assertGreater(run["trips"], 0, name)
            self.assertGreater(sum(run["hauled"].values()), 0, name)

    def test_the_kiln_is_built_in_its_hours(self) -> None:
        built = [run["kiln_levels"][0] for run in self.runs.values()]
        self.assertNotIn(None, built, "on every seed")
        self.assertGreaterEqual(mean(built), KILN_BETWEEN[0], built)
        self.assertLessEqual(mean(built), KILN_BETWEEN[1], built)

    def test_a_colony_that_lives_by_its_fights_sets_to_work(self) -> None:
        brewed = 0
        for seed, run in self.runs.items():
            self.assertIsNotNone(run["apothecary_levels"][0], f"seed {seed}: the apothecary stands")
            brewed += run["tonics"] - self.found(run, "tonic")
        self.assertGreater(brewed, 0, "between them they have brewed tonics")

    def test_a_kiln_with_clay_to_spare_fires_bricks(self) -> None:
        self.assertGreater(self.rich["batches"], 0)

    def test_what_is_built_is_built_in_order(self) -> None:
        for name, run in self.every_run().items():
            for works in ("kiln_levels", "beacon_stages", "apothecary_levels"):
                where = f"{works}, {name}"
                self.assertEqual(len(run[works]), 4, f"{where}: an hour or null for each")
                built = [hour for hour in run[works] if hour is not None]
                self.assertEqual(run[works][: len(built)], sorted(built), where)
            footing = run["beacon_stages"][0]
            if footing is not None:
                self.assertGreater(footing, run["kiln_levels"][0], f"{name}: kiln's brick")
        for works in ("kiln_levels", "beacon_stages", "apothecary_levels"):
            self.assertIsNotNone(self.rich[works][0], f"{works}: the first was")

    def test_every_brick_is_accounted_for(self) -> None:
        batch = numbers("workshops/kiln.tres", "amount")[0]
        prices = numbers("great_works/beacon.tres", "stage_prices")
        for name, run in self.every_run().items():
            raised = sum(hour is not None for hour in run["beacon_stages"])
            made = run["batches"] * batch + self.found(run, "firebrick")
            spent = sum(prices[:raised]) + run["trade_paid"]["firebrick"]
            self.assertEqual(run["firebrick"] + spent, made, name)
            last = run["series"][-1]
            self.assertEqual((last["firebrick"], last["beacon"]), (run["firebrick"], raised))

    def found(self, run: dict, material: str) -> int:
        """What [run] took in of a material and did not make: from hauls, requests and trades."""
        return sum(run[by][material] for by in ("salvaged", "request_materials", "trade_materials"))

    def test_every_tonic_is_accounted_for(self) -> None:
        for name, run in self.every_run().items():
            poured = run["draughts"]
            self.assertEqual(set(poured), {path.stem for path in (DATA / "draughts").glob("*.tres")})
            spent = sum(
                numbers(f"draughts/{draught}.tres", "price")[0] * count
                for draught, count in poured.items()
            )
            held = run["tonics"] - spent - run["trade_paid"]["tonic"] - run["tree_tonics"]
            self.assertEqual(run["series"][-1]["tonics"], held, name)

    def test_the_second_round_is_played(self) -> None:
        self.assertGreater(sum(self.rich["draughts"].values()), 0, "one is poured")
        self.assertGreater(self.rich["tree_tonics"], 0, "the tree is watered")
        dismissed = sum(run["requests_dismissed"] for run in self.runs.values())
        self.assertGreater(dismissed, 0, "requests elsewhere are taken down")
        for name, run in self.every_run().items():
            with self.subTest(run=name):
                self.look_at_the_second_round(run)

    def look_at_the_second_round(self, run: dict) -> None:
        """What [run] tells of its draughts, requests and finds agrees with itself."""
        poured = sum(run["draughts"].values())
        self.assertEqual(run["draught_hours"] > 0, poured > 0, "one poured runs")
        if poured > 0:
            brewed_for = run["minutes"] / HOUR - run["apothecary_levels"][0]
            self.assertLessEqual(run["draught_hours"], brewed_for)
        self.assertEqual(set(run["requests"]), ASKED)
        self.assertGreater(sum(run["requests"].values()), 0)
        self.assertGreater(run["request_gold"], 0)
        self.assertEqual(set(run["finds"]), {"purse", "windfall", "salvage"})
        self.assertGreaterEqual(run["find_gold"], run["finds"]["purse"], "a purse is gold")
        self.assertEqual(run["find_gold"] > 0, run["finds"]["purse"] > 0, "and nothing else is")
        for row in run["series"]:
            self.assertIn(row["draught"], {"", *run["draughts"]}, "the one running, or none")
