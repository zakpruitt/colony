"""devkit/game_steps.py and godot.py: what the steps that look at the game say of a run."""

from __future__ import annotations

import unittest
from unittest import mock

from devkit import game_steps, godot, shell
from tests.support import fake_godot


class Art(unittest.TestCase):
    def test_both_lints_are_run(self) -> None:
        def run(command: list[str], timeout: float) -> tuple[int, str]:
            return 0, f"looking\n{command[1]} {command[2]} is happy\n"

        with mock.patch.object(shell, "run", run):
            self.assertEqual(
                game_steps.step_art(), "tools/art.py lint is happy, tools/sfx.py lint is happy"
            )

    def test_one_that_finds_something_fails_it_and_says_what_to_do(self) -> None:
        for tool in ("art", "sfx"):

            def run(command: list[str], timeout: float, tool: str = tool) -> tuple[int, str]:
                return (1, "a.px is stale\n") if f"tools/{tool}.py" in command else (0, "fine\n")

            with mock.patch.object(shell, "run", run), self.assertRaises(shell.StepFailed) as failed:
                game_steps.step_art()
            self.assertIn(f"python tools/{tool}.py bake", str(failed.exception))
            self.assertIn("a.px is stale", str(failed.exception))


class TheGame(unittest.TestCase):
    STEPS = (game_steps.step_compile, game_steps.step_data, game_steps.step_boot)

    def test_a_clean_run_says_what_it_found(self) -> None:
        with fake_godot():
            said = [step() for step in self.STEPS]
        self.assertEqual(said, ["3 scripts", "3 resources", "120 frames, no errors"])

    def test_an_error_or_a_bad_end_fails_it(self) -> None:
        clean = "[compile] 3 scripts\n[data] 3 resources\n"
        for code, output, word in (
            (0, clean + "ERROR: a leak\n", "ERROR: a leak"),
            (1, clean + "[data] FAIL game/a.gd\n", "FAIL game/a.gd"),
        ):
            for step in self.STEPS:
                with (
                    fake_godot(),
                    mock.patch.object(godot, "headless", lambda *_args: (code, output)),
                    self.assertRaises(shell.StepFailed) as failed,
                ):
                    step()
                self.assertIn(word, str(failed.exception))

    def test_a_run_that_says_nothing_fails(self) -> None:
        with self.assertRaises(shell.StepFailed) as failed:
            godot.said("Godot Engine\n", "[sim] ")
        self.assertIn("no [sim] line", str(failed.exception))


class Import(unittest.TestCase):
    """A fresh checkout's first pass reports errors that a second does not have."""

    def imports(self, *passes: tuple[int, str]) -> int:
        """Import with Godot's passes ending so; how many it took."""
        left = list(passes)
        with mock.patch.object(godot, "headless", lambda *_args, **_options: left.pop(0)):
            godot.import_project()
        return len(passes) - len(left)

    def test_the_second_pass_is_the_one_judged(self) -> None:
        clean, noisy, broken = (0, ""), (0, "ERROR: no theme yet\n"), (0, "SCRIPT ERROR: x\n")
        self.assertEqual(self.imports(clean, broken), 1)
        self.assertEqual(self.imports(noisy, clean), 2)
        self.assertEqual(self.imports(noisy, noisy), 2, "an asset's error is not a script's")
        for passes in ((noisy, broken), ((1, ""),)):
            with self.assertRaises(shell.StepFailed):
                self.imports(*passes)
