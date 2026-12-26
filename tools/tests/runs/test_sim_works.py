"""The player of the camp's works and of their second round (`sim --works`), for the hours in which
each of them begins. Each run is played once."""

from __future__ import annotations

import json
import re
import tempfile
import unittest
from pathlib import Path

from devkit import godot, shell
from tests.runs.playing import HOUR, PLAYER, mean, side_by_side, sim

DATA = shell.ROOT / "data"
WORKER = (*PLAYER, "--travel", "--recruit", "--rotate", "--gather", "--works", f"--series={HOUR}")
# By the last hour the seeds have, between them, all that this player does: the kiln built near ten,
# the tree watered, a draught poured and the Beacon's footing raised. Which seed gets how far turns
# on the fights, so what must be met is looked for over the three.
SEEDS = (1, 2, 3)
HOURS = 20
KILN_BETWEEN = (7.0, 12.0)
# The kinds of thing a request asks for.
ASKED = {"kills", "champions", "caches", "quests", "guardian"}

# Plays the run's own player of the works over a game that has what each look is given: at each
# look the clay it holds is set, the room and the batches it could pay are noted, and after the step
# that carries the look out, the batches queued. The gold builds the kiln at the first look and its
# other levels, which hold more, from the seventh.
FEED = """extends SceneTree

const RunSim := preload("res://tools/godot/run_sim.gd")
const KILN: StringName = &"kiln"
const CLAY: Array[int] = [0, 40, 40, 39, 80, 0, 400, 400, 60, 400, 400, 120]


func _init() -> void:
	var sim := Simulation.new(2, Labyrinth.Shape.WINDING)
	sim.set_auto_push(false)
	for id: StringName in Content.area_ids():
		sim.expedition.travel.open[id] = true
	var player := RunSim.WorksPlayer.new(2.0, false, false, false, false)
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


class TheKiln(unittest.TestCase):
    def test_it_is_fed_at_every_look_what_it_has_room_and_clay_for(self) -> None:
        godot.ensure_imported()
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / "feed.gd"
            script.write_text(FEED, encoding="utf-8")
            code, output = godot.headless(["-s", script.as_posix()], timeout=300)
        godot.require_clean(code, output, "the fed kiln")
        looks = json.loads(godot.said(output, "[feed] ")[-1])
        for turn, look in enumerate(looks):
            self.assertEqual(look["queued"], min(look["room"], look["payable"]), f"look {turn}")
        self.assertTrue(any(look["queued"] > 1 for look in looks), "setup: room for several")
        self.assertTrue(any(look["room"] > look["payable"] for look in looks), "setup: short")
        self.assertTrue(any(look["payable"] > look["room"] for look in looks), "setup: to spare")


class TheWorks(unittest.TestCase):
    runs: dict[int, dict]

    @classmethod
    def setUpClass(cls) -> None:
        def play(seed: int) -> dict:
            return sim(f"--seed={seed}", f"--minutes={HOURS * HOUR}", *WORKER)

        cls.runs = dict(zip(SEEDS, side_by_side(play, SEEDS)))

    def test_the_bench_goes_on_trips(self) -> None:
        for seed, run in self.runs.items():
            self.assertGreater(run["trips"], 0, f"seed {seed}")
            self.assertGreater(sum(run["hauled"].values()), 0, f"seed {seed}")

    def test_the_kiln_is_built_in_its_hours(self) -> None:
        built = [run["kiln_levels"][0] for run in self.runs.values()]
        self.assertNotIn(None, built, "on every seed")
        self.assertGreaterEqual(mean(built), KILN_BETWEEN[0], built)
        self.assertLessEqual(mean(built), KILN_BETWEEN[1], built)

    def test_what_is_built_is_built_in_order(self) -> None:
        for works in ("kiln_levels", "beacon_stages", "apothecary_levels"):
            begun = 0
            for seed, run in self.runs.items():
                where = f"{works}, seed {seed}"
                self.assertEqual(len(run[works]), 4, f"{where}: an hour or null for each")
                built = [hour for hour in run[works] if hour is not None]
                self.assertEqual(run[works][: len(built)], sorted(built), where)
                begun += bool(built)
            self.assertGreater(begun, 0, f"{works}: the first was, on some seed")
        for seed, run in self.runs.items():
            footing = run["beacon_stages"][0]
            if footing is not None:
                self.assertGreater(footing, run["kiln_levels"][0], f"seed {seed}: kiln's brick")

    def test_every_brick_is_accounted_for(self) -> None:
        batch = numbers("workshops/kiln.tres", "amount")[0]
        prices = numbers("great_works/beacon.tres", "stage_prices")
        for seed, run in self.runs.items():
            raised = sum(hour is not None for hour in run["beacon_stages"])
            made = run["batches"] * batch + self.given(run, "firebrick")
            self.assertEqual(run["firebrick"] + sum(prices[:raised]), made, f"seed {seed}")
            last = run["series"][-1]
            self.assertEqual((last["firebrick"], last["beacon"]), (run["firebrick"], raised))

    def given(self, run: dict, material: str) -> int:
        """What [run] was given of a material and did not make, less what the trader took."""
        found = run["salvaged"][material] + run["request_materials"][material]
        return found + run["trade_materials"][material] - run["trade_paid"][material]

    def test_every_tonic_is_accounted_for(self) -> None:
        for seed, run in self.runs.items():
            poured = run["draughts"]
            self.assertEqual(set(poured), {path.stem for path in (DATA / "draughts").glob("*.tres")})
            spent = sum(
                numbers(f"draughts/{name}.tres", "price")[0] * count
                for name, count in poured.items()
            )
            held = run["tonics"] - spent - run["trade_paid"]["tonic"] - run["tree_tonics"]
            self.assertEqual(run["series"][-1]["tonics"], held, f"seed {seed}")

    def test_the_second_round_is_played(self) -> None:
        runs = self.runs.values()
        self.assertGreater(sum(sum(run["draughts"].values()) for run in runs), 0, "one is poured")
        self.assertGreater(sum(run["tree_tonics"] for run in runs), 0, "the tree is watered")
        dismissed = sum(run["requests_dismissed"] for run in runs)
        self.assertGreater(dismissed, 0, "requests elsewhere are taken down")
        for seed, run in self.runs.items():
            with self.subTest(seed=seed):
                self.look_at_the_second_round(run)

    def look_at_the_second_round(self, run: dict) -> None:
        """What [run] tells of its draughts, requests and finds agrees with itself."""
        poured = sum(run["draughts"].values())
        self.assertEqual(run["draught_hours"] > 0, poured > 0, "one poured runs")
        if poured > 0:
            self.assertLessEqual(run["draught_hours"], HOURS - run["apothecary_levels"][0])
        self.assertEqual(set(run["requests"]), ASKED)
        self.assertGreater(sum(run["requests"].values()), 0)
        self.assertGreater(run["request_gold"], 0)
        self.assertEqual(set(run["finds"]), {"purse", "windfall", "salvage"})
        self.assertGreaterEqual(run["find_gold"], run["finds"]["purse"], "a purse is gold")
        self.assertEqual(run["find_gold"] > 0, run["finds"]["purse"] > 0, "and nothing else is")
        for row in run["series"]:
            self.assertIn(row["draught"], {"", *run["draughts"]}, "the one running, or none")
