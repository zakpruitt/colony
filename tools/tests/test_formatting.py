"""devkit/formatting.py: every script goes to gdformat and gdlint once, in commands short enough."""

from __future__ import annotations

import subprocess
import threading
from pathlib import Path
from unittest import mock

from devkit import formatting, shell
from tests.support import TempFolder, command

WINDOWS_LIMIT = 32_767


class Format(TempFolder):
    """The tools stood in for, on a made-up tree whose paths together pass Windows' limit."""

    def setUp(self) -> None:
        super().setUp()
        self.scripts = [
            f"{folder}/a_script{'_with_quite_a_long_name' * 5}_{number:03}.gd"
            for folder in formatting.SOURCE_FOLDERS
            for number in range(50)
        ]
        for script in self.scripts:
            self.write(script, "extends Node\n")
        self.write("addons/gut/not_ours.gd")
        self.assertGreater(len(" ".join(self.scripts)), WINDOWS_LIMIT)
        # The commands that were given the project's scripts, and before each tool's the one that
        # was given a script of its own: with how many ran beside it, how many before it.
        self.commands: list[list[str]] = []
        self.lone_runs: list[tuple[list[str], int, int]] = []
        self.under_way = 0
        self.lock = threading.Lock()
        # Each tool's problem scripts, and what it says of each.
        self.minds: dict[str, list[str]] = {"gdformat": [], "gdlint": []}
        for patch in (
            mock.patch.object(shell, "ROOT", self.root),
            mock.patch.object(shell, "run", self.run_tool),
        ):
            patch.start()
            self.addCleanup(patch.stop)

    def run_tool(self, command: list[str], timeout: float) -> tuple[int, str]:
        with self.lock:
            if any(script in command for script in self.scripts):
                self.commands.append(command)
            else:
                self.lone_runs.append((command, self.under_way, len(self.commands)))
            self.under_way += 1
        tool = self.tool_of(command)
        found = [script for script in self.minds[tool] if script in command]
        with self.lock:
            self.under_way -= 1
        said = "".join(f"{tool} minds {script}\n" for script in found)
        return (1, said) if found else (0, f"{tool} minds nothing\n")

    def tool_of(self, command: list[str]) -> str:
        return next(name for name in self.minds if name in {Path(part).stem for part in command})

    def assert_all_handed_over(self, tool: str) -> None:
        commands = [command for command in self.commands if self.tool_of(command) == tool]
        handed = [part for command in commands for part in command if part.endswith(".gd")]
        self.assertEqual(sorted(handed), sorted(self.scripts), f"{tool}: each script, once")
        self.assertLessEqual(formatting.COMMAND_CHARS, WINDOWS_LIMIT // 2, "well under the limit")
        for command in commands:
            self.assertLessEqual(len(subprocess.list2cmdline(command)), formatting.COMMAND_CHARS)

    def test_the_step_hands_over_every_script(self) -> None:
        self.assertEqual(formatting.step(), f"{len(self.scripts)} scripts")
        for tool in self.minds:
            self.assert_all_handed_over(tool)
        for command in self.commands:
            self.assertEqual("--check" in command, self.tool_of(command) == "gdformat")

    def test_a_problem_in_any_batch_fails_it(self) -> None:
        for tool in self.minds:
            for bad in ([self.scripts[-1]], [self.scripts[0], self.scripts[-1]]):
                with self.subTest(tool=tool, bad=bad):
                    self.minds[tool] = bad
                    with self.assertRaises(shell.StepFailed) as failed:
                        formatting.step()
                    for script in bad:
                        self.assertIn(f"{tool} minds {script}", str(failed.exception))
                    self.assertNotIn("nothing", str(failed.exception), "only what is wrong")
            self.minds[tool] = []

    def test_the_command_formats_them_in_place(self) -> None:
        self.assertEqual(command("format")[0], 0)
        self.assert_all_handed_over("gdformat")
        self.assertFalse(any("--check" in command for command in self.commands))
        self.minds["gdformat"] = [self.scripts[0]]
        code, text = command("format")
        self.assertEqual(code, 1)
        self.assertIn(f"gdformat minds {self.scripts[0]}", text)

    def test_one_goes_first_by_itself(self) -> None:
        formatting.step()
        self.assertEqual([self.tool_of(run[0]) for run in self.lone_runs], list(self.minds))
        for tool, (_command, beside, before) in zip(self.minds, self.lone_runs):
            self.assertEqual(beside, 0, f"{tool}: nothing runs beside it")
            started = [self.tool_of(each) for each in self.commands[:before]]
            self.assertNotIn(tool, started, f"{tool}: no batch is started before it")

    def test_it_leaves_no_windows_line_ends(self) -> None:
        crlf = self.root / self.scripts[3]
        crlf.write_bytes(b"extends Node\r\n\r\nvar a := 1\r\n")
        self.assertEqual(command("format")[0], 0)
        self.assertEqual(crlf.read_bytes(), b"extends Node\n\nvar a := 1\n")

    def test_few_scripts_make_few_batches(self) -> None:
        self.assertEqual(formatting.batches(["gdlint"], self.scripts[:2], 8), [[s] for s in self.scripts[:2]])
        self.assertEqual(formatting.batches(["gdlint"], [], 8), [])
