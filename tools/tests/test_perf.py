"""devkit/perf.py: a perf run's summary as a table, from a made-up one. The real runs are in runs/."""

from __future__ import annotations

import json
import unittest
from unittest import mock

from devkit import godot, perf
from tests.support import command, fake_godot

# Parts listed out of order, as a run's JSON need not sort them.
SUMMARY = {
    "frames": 3000,
    "script_ms": 2.6,
    "worst_script_ms": 25.4,
    "parts": {
        "process:ambience.gd": {"avg_ms": 0.27, "worst_ms": 1.1},
        "World.sync": {"avg_ms": 0.93, "worst_ms": 25.0},
        "draw:hero_cloth.gd": {"avg_ms": 0.69, "worst_ms": 2.0, "calls": 4.0},
        "driver": {"avg_ms": 0.05, "worst_ms": 0.7},
        "process:hud.gd": {"avg_ms": 0.63, "worst_ms": 3.2},
        "event:journal.gd._on_sim_event:DIED": {"avg_ms": 0.03, "worst_ms": 2.5},
    },
    "steps": {"World.sync": {}, "Hud.advance": {}},
    "slow": [],
}
LEAK = "ERROR: 1 resources still in use at exit (run with --verbose)."


def rows(table: str) -> list[list[str]]:
    """The table's rows under its two heading lines, each split into its cells."""
    return [line.split() for line in table.splitlines()[2:]]


class Table(unittest.TestCase):
    def test_the_largest_parts_come_first(self) -> None:
        listed = rows(perf.table(SUMMARY, 4))
        self.assertEqual(
            [row[0] for row in listed],
            ["World.sync", "draw:hero_cloth.gd", "process:hud.gd", "process:ambience.gd"],
        )
        self.assertEqual(listed[0][1:], ["0.930", "25.00"])
        self.assertEqual(listed[1][1:], ["0.690", "2.00", "4.00"], "a draw gives its calls a frame")
        self.assertEqual(len(rows(perf.table(SUMMARY, 50))), len(SUMMARY["parts"]))

    def test_its_heading_says_how_many_blows_were_shown_in_no_number(self) -> None:
        counted = {**SUMMARY, "numbers": {"asked": 4000, "lost": 52}}
        self.assertIn("numbers 4000 asked, 52 lost (1.3%)", perf.table(counted, 5).splitlines()[0])
        self.assertNotIn("numbers", perf.table(SUMMARY, 5), "a run that did not count says nothing")


class TheCommand(unittest.TestCase):
    def perf(self, *options: str, output: str = "") -> tuple[int, str]:
        said = output or f"Godot Engine\n[perf] {json.dumps(SUMMARY)}\n"
        with fake_godot(), mock.patch.object(godot, "headless", lambda *_args: (0, said)):
            return command("perf", "--seconds=1", *options)

    def test_it_prints_json_or_the_table(self) -> None:
        self.assertEqual(json.loads(self.perf()[1]), SUMMARY)
        self.assertEqual(self.perf("--top=2"), (0, perf.table(SUMMARY, 2) + "\n"))

    def test_a_leak_at_exit_is_set_aside_and_every_other_error_kept(self) -> None:
        measured = f"[perf] {json.dumps(SUMMARY)}\n{LEAK}\n"
        code, text = self.perf(output=measured)
        self.assertEqual(code, 0, text)
        self.assertIn(f"[perf] at exit: {LEAK}", text)
        code, text = self.perf(output=f"{measured}ERROR: bad\n")
        self.assertEqual(code, 1)
        self.assertIn("ERROR: bad", text)
        self.assertNotIn(LEAK, text)

    def test_a_run_that_measured_nothing_fails(self) -> None:
        self.assertEqual(self.perf(output="[perf] FAIL no frames\n")[0], 1)
