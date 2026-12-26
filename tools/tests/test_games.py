"""devkit/games.py: what `record-games` says. The games themselves are GUT's test_380."""

from __future__ import annotations

import unittest
from unittest import mock

from devkit import godot
from tests.support import command, fake_godot

SAID = """Godot Engine v4.7.2
[games] flat 3: as recorded
[games] a busy colony: plays otherwise by tick 3000
"""


class TheCommand(unittest.TestCase):
    def run_of(self, output: str, code: int = 0) -> tuple[int, str, list[str]]:
        """What the command exits with and prints when Godot does so; and what Godot was told."""
        told: list[str] = []

        def headless(arguments: list[str], _timeout: float) -> tuple[int, str]:
            told.extend(arguments)
            return code, output

        with fake_godot(), mock.patch.object(godot, "headless", headless):
            return *command("record-games"), told

    def test_it_says_which_games_moved(self) -> None:
        code, text, told = self.run_of(SAID)
        self.assertEqual(code, 0)
        self.assertIn("res://tools/godot/record_games.gd", told)
        self.assertIn("flat 3: as recorded\na busy colony: plays otherwise by tick 3000\n", text)

    def test_a_run_that_fails_or_plays_nothing_fails(self) -> None:
        for output, exits in ((SAID, 1), (SAID + "SCRIPT ERROR: a mistake\n", 0), ("nothing\n", 0)):
            with self.subTest(output=output, exits=exits):
                self.assertEqual(self.run_of(output, exits)[0], 1)
