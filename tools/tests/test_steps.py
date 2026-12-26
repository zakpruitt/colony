"""devkit/steps.py: `check` runs the steps in order, the ones asked for, and imports once."""

from __future__ import annotations

import unittest
from unittest import mock

from devkit import shell, steps, tool_tests
from tests.support import command, fake_godot


class Check(unittest.TestCase):
    def check(self, *arguments: str, failing: str = "") -> tuple[int, str, list[str]]:
        """Run `check` with every step made up; its code, its words and the steps it ran."""
        ran: list[str] = []

        def step(name: str) -> str:
            ran.append(name)
            if name == failing:
                raise shell.StepFailed("it is made of straw")
            return "made up"

        made_up = {name: (lambda name=name: step(name)) for name in steps.STEPS}
        with mock.patch.dict(steps.STEPS, made_up):
            code, text = command("check", *arguments)
        return code, text, ran

    def test_every_step_in_order(self) -> None:
        code, text, ran = self.check()
        self.assertEqual((code, ran), (0, list(steps.STEPS)), text)
        for name in ran:
            self.assertIn(f"[{name}] ok (made up, ", text)
        self.assertTrue(text.endswith("\ncheck: PASS\n"))

    def test_those_asked_for(self) -> None:
        self.assertEqual(self.check("--only=boot, compile")[2], ["boot", "compile"])
        self.assertEqual(self.check("--only=boot,compile", "--skip=boot")[2], ["compile"])
        rest = [name for name in steps.STEPS if name not in ("tests", "runs")]
        self.assertEqual(self.check("--skip=tests,runs")[2], rest)
        for option in ("--only", "--skip"):
            code, text, ran = self.check(f"{option}=compile,tset")
            self.assertEqual((code, ran), (2, []))
            self.assertIn("unknown step(s): tset; steps are format,", " ".join(text.split()))

    def test_it_stops_at_the_first_that_fails(self) -> None:
        code, text, ran = self.check("--only=harness,art,compile", failing="art")
        self.assertEqual((code, ran), (1, ["harness", "art"]))
        self.assertIn("[art] FAIL\nit is made of straw\n\ncheck: FAIL at `art`\n", text)


class Imports(unittest.TestCase):
    GODOT_STEPS = ("compile", "runs", "tests", "data", "boot")

    def imports(self, *names: str) -> int:
        """How often a check of the steps [names] imports the project."""
        with (
            fake_godot(imported=False) as fake,
            mock.patch.object(tool_tests, "tests_in", lambda *_args: 1),
        ):
            code, text = command("check", f"--only={','.join(names)}")
        self.assertEqual(code, 0, text)
        return fake.imports()

    def test_a_check_imports_once(self) -> None:
        self.assertEqual(self.imports(*self.GODOT_STEPS), 1)
        for name in self.GODOT_STEPS:
            self.assertEqual(self.imports(name), 1, f"{name} alone imports for itself")
        self.assertEqual(self.imports("boundary", "tools"), 0, "nothing needs Godot")
