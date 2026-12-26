"""devkit/sim.py: what a `sim` run is told, and its summary as a table. The real runs are in runs/."""

from __future__ import annotations

import json
import re
import unittest
from unittest import mock

import dev
from devkit import godot, shell, sim
from tests.support import command


def row(hours: float, **more: object) -> dict:
    """A row of --series, with [more] of the columns only some runs show."""
    return {
        "real_hours": hours,
        "area": "ember_deep",
        "stage": 3,
        "safe": 2,
        "level_lowest": 40,
        "level_highest": 41,
        "gold": 1000,
        "gold_an_hour": 500,
        "xp_an_hour": 70,
        "wipes": 0,
        "mastery": [1, 2, 3, 4],
        **more,
    }


PLAIN = {
    "series": [row(10.0), row(100.0)],
    "milestones": {
        "level": {"100": None, "24": 2.7, "10": 0.4, "50": None},
        "camp_maxed": 38.5,
    },
}
WORKS = {
    **PLAIN,
    "series": [
        row(10.0, bench_levels=[], firebrick=0, beacon=0, tonics=0, draught=""),
        row(20.0, bench_levels=[7, 9], firebrick=30, beacon=1, tonics=4, draught="iron"),
    ],
    "skill_ranks": {"mender": {"2": 0.5, "3": None}},
    "kiln_levels": [8.0, 30.0, None, None],
    "beacon_stages": [16.0, None],
    "trips": 42,
    "hauled": {"clay": 300, "embers": 0},
    "batches": 5,
    "firebrick": 30,
    "apothecary_levels": [12.0, None],
    "tonics": 9,
    "draughts": {"iron": 2},
    "draught_hours": 1.5,
    "finds": {"purse": 3},
    "find_gold": 70,
    "requests": {"kills": 4},
    "request_gold": 90,
    "requests_dismissed": 6,
    "request_materials": {"tonic": 2},
}


class Options(unittest.TestCase):
    def told(self, *options: str) -> list[str]:
        """What run_sim.gd is told for a run of [options]."""
        return sim.options_of(dev.build_parser().parse_args(["sim", *options]))

    def test_each_that_is_given_reaches_the_run(self) -> None:
        self.assertEqual(self.told(), ["--seed=1", "--minutes=10.0"])
        self.assertEqual(
            self.told("--seed=7", "--winding", "--area=claypits", "--series=5", "--table"),
            ["--seed=7", "--minutes=10.0", "--area=claypits", "--winding=true", "--series=5.0"],
        )
        save = self.told("--save=a.save")[-1].removeprefix("--save=")
        self.assertTrue(save.endswith("a.save") and len(save) > len("a.save"), "by its whole path")

    def test_the_run_reads_every_one(self) -> None:
        script = (shell.ROOT / "tools" / "godot" / "run_sim.gd").read_text(encoding="utf-8")
        read = set(re.findall(r'(?:options\.has\(|_option\(options, )"([\w-]+)"', script))
        self.assertEqual(read, set(sim.OPTIONS))

    def test_one_that_is_part_of_another_needs_it(self) -> None:
        for name, option in sim.OPTIONS.items():
            if option.of:
                asked = f"--{name}" if option.reads is None else f"--{name}=2"
                self.assertIn(f"--{name}=", " ".join(self.told(asked, f"--{option.of}")))
                with self.assertRaises(shell.StepFailed) as failed:
                    self.told(asked)
                self.assertIn(f"give --{option.of} too", str(failed.exception))
        with self.assertRaises(shell.StepFailed):
            self.told("--table")

    def test_a_span_of_no_time_is_refused(self) -> None:
        for name in ("series", "works-look"):
            for none in ("0", "-1", "soon"):
                code, text = command("sim", f"--{name}={none}")
                self.assertEqual(code, 2)
                self.assertIn(f"--{name}", text, "by its name")


class Table(unittest.TestCase):
    def test_a_plain_run_s(self) -> None:
        lines = sim.table(PLAIN).splitlines()
        header = "real h, area, stage, levels, gold, gold/h, xp/h, wipes, mastery".split(", ")
        self.assertEqual(re.split(r"\s{2,}", lines[0].strip()), header, "none of the works'")
        self.assertEqual(
            lines[2].split(), "100.00 ember_deep 3 (safe 2) 40-41 1000 500 70 0 1/2/3/4".split()
        )
        self.assertEqual(len({len(line) for line in lines[:3]}), 1, "the columns line up")
        self.assertEqual(
            lines[3:],
            ["", "level 10 0.40", "level 24 2.70", "level 50 never", "level 100 never", "camp_maxed 38.50"],
            "the milestones as they were reached",
        )

    def test_a_run_s_that_played_the_works(self) -> None:
        lines = sim.table(WORKS).splitlines()
        self.assertEqual(lines[0].split()[5], "bench")
        self.assertEqual(lines[0].split()[-4:], ["firebrick", "beacon", "tonics", "draught"])
        self.assertEqual(lines[1].split()[-4:], ["0", "0", "0", "none"])
        self.assertEqual(lines[2].split()[-4:], ["30", "1", "4", "iron"])
        self.assertIn(" none ", lines[1], "nobody benched")
        self.assertIn(" 7/9 ", lines[2])
        self.assertEqual(
            lines[lines.index("camp_maxed 38.50") + 1 :],
            [
                "skill_rank mender 2 0.50 3 never",
                "kiln_level 1 8.00",
                "kiln_level 2 30.00",
                "kiln_level 3 never",
                "kiln_level 4 never",
                "beacon_stage 1 16.00",
                "beacon_stage 2 never",
                "trips 42 (hauled clay 300, embers 0)",
                "batches 5, firebrick held 30",
                "apothecary_level 1 12.00",
                "apothecary_level 2 never",
                "tonics 9",
                "draughts iron 2",
                "draught_hours 1.50",
                "finds purse 3, find_gold 70",
                "requests kills 4, request_gold 90",
                "requests_dismissed 6, request_materials tonic 2",
            ],
        )

    def test_the_command_prints_it_or_the_json(self) -> None:
        with mock.patch.object(godot, "script", return_value=f"Godot\n[sim] {json.dumps(PLAIN)}\n"):
            self.assertEqual(json.loads(command("sim")[1]), PLAIN)
            self.assertEqual(command("sim", "--series=5", "--table"), (0, sim.table(PLAIN) + "\n"))
