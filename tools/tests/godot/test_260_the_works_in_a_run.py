"""Acceptance test for spec 260, R1 and R2: `dev.py sim --works` plays the camp works at a look
every two real hours and its summary tells what they did; without `--works` a run prints the
summary it printed before the works were played.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from test_274_the_round_in_a_run import PLAYER_SHA, digest  # its PLAYER is this one
from test_sim_command import ROOT, run_sim

sys.path.insert(0, str(ROOT / "tools"))
import dev  # noqa: E402

# Twenty-seven real hours of seed 2: Ember Deep opens at five, the kiln is built at fourteen, and
# two batches raise the Beacon's footing at twenty-six.
PLAYER = (
    "--seed=2",
    "--minutes=2430",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--travel",
    "--recruit",
    "--rotate",
    "--gather",
    "--series=90",
)
HOURS = 27
WORKS_KEYS = {"trips", "hauled", "salvaged", "batches", "firebrick", "kiln_levels", "beacon_stages"}
# A batch's firebrick and the Beacon's prices, as data/ holds them.
BATCH = 10
PRICES = (20, 120, 300, 720)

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


def refused(*options: str) -> str:
    done = subprocess.run(
        [sys.executable, str(ROOT / "tools" / "dev.py"), "sim", "--minutes=1", *options],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf-8",
        errors="replace",
        timeout=600,
    )
    if done.returncode == 0:
        raise AssertionError(f"dev.py sim {' '.join(options)} was not refused")
    return done.stdout


def feed() -> list[dict]:
    """The rows FEED prints, one a look."""
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "feed.gd"
        script.write_text(FEED, encoding="utf-8")
        code, output = dev.godot(["-s", script.as_posix()], timeout=600)
    told = [line for line in output.splitlines() if line.startswith("[feed] ")]
    if code != 0 or not told or "SCRIPT ERROR" in output:
        raise AssertionError(f"the fed kiln's run failed (exit {code})\n{output}")
    return json.loads(told[-1][len("[feed] ") :])


class WorksInARunTest(unittest.TestCase):
    def test_r1_the_kiln_is_fed_at_every_look(self) -> None:
        looks = feed()
        for turn, look in enumerate(looks):
            due = min(look["room"], look["payable"])
            self.assertEqual(look["queued"], due, f"look {turn}, all it has room and clay for")
        self.assertTrue(any(look["queued"] > 1 for look in looks), "setup: room for several")
        self.assertTrue(any(look["room"] > look["payable"] for look in looks), "setup: short")
        full = [look for look in looks if look["payable"] > look["room"]]
        self.assertTrue(full, "setup: and clay to spare")

    def test_r1_r2_the_run_plays_the_works(self) -> None:
        # The works alone: the camp's second round (spec 274) takes gold and bench time of its own.
        summary = run_sim(*PLAYER, "--works", "--no-round")
        self.assertTrue(WORKS_KEYS <= set(summary), f"the works' keys: {sorted(summary)}")
        self.assertGreater(summary["trips"], 0, "the bench went on trips")
        self.assertGreater(sum(summary["hauled"].values()), 0, "and brought hauls home")
        levels = summary["kiln_levels"]
        stages = summary["beacon_stages"]
        self.assertEqual(len(levels), 4, "a time or null for each level")
        self.assertEqual(len(stages), 4, "a time or null for each stage")
        self.assertIsNotNone(levels[0], "the kiln was built")
        self.assertIsNotNone(stages[0], "the footing was raised")
        self.assertGreater(stages[0], levels[0], "after the kiln")
        built = [hours for hours in levels if hours is not None]
        self.assertEqual(built, sorted(built), "levels are built in order")
        paid = sum(price for price, hours in zip(PRICES, stages) if hours is not None)
        salvaged = summary["salvaged"]["firebrick"]
        given = summary["request_materials"]["firebrick"]
        self.assertEqual(
            summary["firebrick"] + paid,
            summary["batches"] * BATCH + salvaged + given,
            "every brick, fired, salvaged or given for a request, held or paid",
        )
        rows = summary["series"]
        self.assertEqual(len(rows), HOURS, "a row every hour")
        for row in rows:
            self.assertIn("firebrick", row)
            self.assertIn("beacon", row)
        self.assertEqual(rows[-1]["beacon"], sum(1 for h in stages if h is not None), "stage")
        self.assertEqual(rows[-1]["firebrick"], summary["firebrick"], "the store at the end")
        # The same hours looked at every eight: long trips, so far fewer of them.
        eight = run_sim(*PLAYER, "--works", "--no-round", "--works-look=8")
        self.assertLess(eight["trips"] * 2, summary["trips"], "a look every 8 hours sends fewer")
        # And without --works the summary is the one dev printed before.
        plain = run_sim(*PLAYER)
        self.assertFalse(WORKS_KEYS & set(plain), "no works keys without --works")
        self.assertEqual(digest(plain), PLAYER_SHA, "the same summary as before spec 260")

    def test_r1_a_look_of_no_time_is_refused(self) -> None:
        self.assertIn("--works-look must be above 0", refused("--works", "--works-look=0"))
        self.assertIn("give --works too", refused("--works-look=2"))


if __name__ == "__main__":
    unittest.main()
