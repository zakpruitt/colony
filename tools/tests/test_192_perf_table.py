"""Acceptance test for spec 192, R5: `perf --top=N` prints the N largest parts as a table.

The table is made from a made-up summary, so no Godot runs here.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import argparse
import contextlib
import io
import json
import sys
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402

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


def rows(table: str) -> list[list[str]]:
    """The table's rows under its two heading lines, each split into its cells."""
    return [line.split() for line in table.splitlines()[2:]]


class PerfTableTest(unittest.TestCase):
    def test_r5_top_prints_the_largest_parts_as_a_sorted_table(self) -> None:
        table = dev.perf_table(SUMMARY, 4)
        listed = rows(table)
        self.assertEqual(len(listed), 4, table)
        names = [row[0] for row in listed]
        self.assertEqual(
            names,
            ["World.sync", "draw:hero_cloth.gd", "process:hud.gd", "process:ambience.gd"],
            table,
        )
        averages = [float(row[1]) for row in listed]
        self.assertEqual(averages, sorted(averages, reverse=True))
        self.assertIn("4.00", listed[1], "a draw gives its calls a frame")

    def test_an_exit_leak_is_set_aside_and_every_other_error_kept(self) -> None:
        said = (
            "[perf] {}\nERROR: 1 resources still in use at exit (run with --verbose)."
            "\nERROR: bad"
        )
        output, leaks = dev.without_exit_leak(said)
        self.assertEqual(len(leaks), 1)
        self.assertEqual(dev.error_lines(output), ["ERROR: bad"])
        self.assertIn("[perf] {}", output)

    def test_r5_top_larger_than_the_parts_lists_them_all(self) -> None:
        self.assertEqual(len(rows(dev.perf_table(SUMMARY, 50))), len(SUMMARY["parts"]))

    def test_r5_the_command_prints_the_table_instead_of_json(self) -> None:
        args = dev.build_parser().parse_args(["perf", "--seconds=1", "--top=2"])
        printed = self._run(args)
        self.assertEqual(len(rows(printed)), 2, printed)
        args = dev.build_parser().parse_args(["perf", "--seconds=1"])
        self.assertEqual(json.loads(self._run(args)), SUMMARY)

    def _run(self, args: argparse.Namespace) -> str:
        """What the perf command prints, Godot replaced by a run that printed SUMMARY."""
        output = "Godot Engine\n[perf] " + json.dumps(SUMMARY) + "\n"
        out = io.StringIO()
        with (
            mock.patch.object(dev, "ensure_imported"),
            mock.patch.object(dev, "godot_binary", return_value="godot"),
            mock.patch.object(dev, "run", return_value=(0, output)),
            contextlib.redirect_stdout(out),
        ):
            self.assertEqual(args.handler(args), 0)
        return out.getvalue()


if __name__ == "__main__":
    unittest.main()
