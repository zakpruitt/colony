"""Acceptance tests for spec 327 (a check that takes minutes).

No Godot is started: the modules are made up, or the command that would run them is replaced.
R5 is tests/acceptance/test_175_drawers_share_their_helpers.gd itself.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import argparse
import contextlib
import io
import json
import os
import re
import statistics
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402

ROOT = TOOLS.parent
WORKFLOW = ROOT / ".github" / "workflows" / "check.yml"

QUICK = """import unittest


class Quick(unittest.TestCase):
    def test_one(self) -> None:
        self.assertTrue(True)

    def test_two(self) -> None:
        self.assertTrue(True)
"""
# Its tests take no time: its seconds are its class's set-up.
SLOW_AND_BROKEN = """import time
import unittest


class Broken(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        time.sleep(1.5)

    def test_it(self) -> None:
        self.fail("it broke on purpose")
"""


def table_rows(text: str) -> list[list[str]]:
    """The rows of the table of modules in [text], each as its seconds and its module."""
    return [list(row) for row in re.findall(r"^ *(\d+\.\d)  (test\w*\.py)$", text, re.MULTILINE)]


class MadeUpModules(unittest.TestCase):
    """A folder of made-up modules in the place of tools/tests/godot, and files of seconds."""

    def setUp(self) -> None:
        self._folder = tempfile.TemporaryDirectory()
        self.addCleanup(self._folder.cleanup)
        self.folder = Path(self._folder.name)
        self.times = self.folder / "times.json"
        for patch in (
            mock.patch.dict(os.environ, {dev.IMPORTED: "1"}),
            mock.patch.object(dev, "GODOT_TOOL_TESTS", str(self.folder)),
            mock.patch.object(dev, "TOOL_TIMES", self.times),
        ):
            patch.start()
            self.addCleanup(patch.stop)
        self.write_times({})

    def write_times(self, times: dict[str, float]) -> None:
        self.times.write_text(json.dumps(times), encoding="utf-8")

    def check(self, *arguments: str) -> tuple[int, str]:
        args = dev.build_parser().parse_args(["check", *arguments])
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = args.handler(args)
        return code, out.getvalue()


class ToolsStep(MadeUpModules):
    def test_r1_each_module_s_seconds_are_printed_when_one_fails(self) -> None:
        (self.folder / "test_a_quick.py").write_text(QUICK, encoding="utf-8")
        (self.folder / "test_b_slow.py").write_text(SLOW_AND_BROKEN, encoding="utf-8")
        code, text = self.check("--only=tools")
        self.assertEqual(code, 1, text)
        rows = table_rows(text)
        self.assertEqual([row[1] for row in rows], ["test_b_slow.py", "test_a_quick.py"], text)
        self.assertGreaterEqual(float(rows[0][0]), 1.5, "what a class sets up once counts")
        self.assertLess(float(rows[1][0]), float(rows[0][0]))
        total = re.search(r"^ *(\d+\.\d)  in all, 2 modules$", text, re.MULTILINE)
        self.assertIsNotNone(total, text)
        self.assertAlmostEqual(float(total[1]), sum(float(row[0]) for row in rows), delta=0.11)
        self.assertIn("it broke on purpose", text, "and why it failed")

    def test_r1_and_when_all_pass(self) -> None:
        for name in ("test_a.py", "test_b.py"):
            (self.folder / name).write_text(QUICK, encoding="utf-8")
        code, text = self.check("--only=tools")
        self.assertEqual(code, 0, text)
        self.assertEqual(sorted(row[1] for row in table_rows(text)), ["test_a.py", "test_b.py"])
        self.assertIn("4 tool tests", text, "with no shard, every module's tests")

    def test_r1_a_module_out_of_time_is_named_and_the_table_still_printed(self) -> None:
        for name in ("test_a.py", "test_b.py"):
            (self.folder / name).write_text(QUICK, encoding="utf-8")

        def run(command: list[str], timeout: int, env: object = None) -> tuple[int, str]:
            if command[0] == "git":
                return 0, ""
            if "test_a.py" in command:
                raise dev.StepFailed(f"timed out after {timeout}s")
            return 0, "Ran 2 tests\n\nOK\n"

        with mock.patch.object(dev, "run", run):
            code, text = self.check("--only=tools")
        self.assertEqual(code, 1)
        self.assertIn("test_a.py: timed out", text)
        self.assertEqual(len(table_rows(text)), 2, text)

    def test_r2_a_shard_runs_its_own_modules_and_no_other(self) -> None:
        names = [f"test_{letter}.py" for letter in "abcde"]
        for name in names:
            (self.folder / name).write_text(QUICK, encoding="utf-8")
        ran: list[str] = []
        for index in (1, 2):
            code, text = self.check("--only=tools", f"--shard={index}/2")
            self.assertEqual(code, 0, text)
            part = sorted(row[1] for row in table_rows(text))
            self.assertEqual(part, dev.split_tool_modules(names, 2)[index - 1])
            self.assertIn(f"shard {index}/2", text)
            ran += part
        self.assertEqual(sorted(ran), names)

        code, text = self.check("--only=tools", "--shard=6/6")
        self.assertEqual(code, 1, "a part that holds nothing proves nothing")
        self.assertIn("holds no module", text)

    def test_r2_a_shard_of_any_other_step_is_refused(self) -> None:
        ran: list[str] = []
        recorders = {name: (lambda name=name: ran.append(name) or "ran") for name in dev.STEPS}
        for steps in ([], ["--only=tests"], ["--only=tools,tests"], ["--skip=tools"]):
            with mock.patch.dict(dev.STEPS, recorders):
                code, text = self.check(*steps, "--shard=1/4")
            self.assertEqual(code, 2, steps)
            self.assertIn("--shard", text)
            self.assertIn("--only=tools", text)
        self.assertEqual(ran, [], "nothing ran")


class Parts(unittest.TestCase):
    def test_r2_every_module_is_in_one_part_and_the_parts_are_even(self) -> None:
        every = sorted(path.name for path in (ROOT / "tools/tests/godot").glob("test*.py"))
        self.assertTrue(every, "the modules were found")
        self.assertEqual(dev.tool_modules(), every)
        times = json.loads(dev.TOOL_TIMES.read_text(encoding="utf-8"))
        self.assertEqual(dev.TOOL_TIMES.parent, ROOT / "tools/tests/godot", "beside the modules")
        self.assertTrue(times, "their seconds are recorded")
        middle = statistics.median_low(times.values())
        for count in range(1, 7):
            parts = dev.split_tool_modules(every, count)
            self.assertEqual(len(parts), count)
            self.assertEqual(sorted(name for part in parts for name in part), every, count)
            self.assertEqual(parts, dev.split_tool_modules(every[::-1], count), "in any order")
            loads = [sum(times.get(name, middle) for name in part) for part in parts]
            slowest = max(times.get(name, middle) for name in every)
            self.assertLessEqual(max(loads), min(loads) + slowest + 1e-6, f"N={count}: {loads}")

    def test_r2_the_rule_is_the_slowest_first_to_the_lightest(self) -> None:
        times = {"a": 9.0, "b": 5.0, "c": 4.0, "d": 3.0}
        parts = dev.split_evenly(["d", "c", "b", "a"], times, 2)
        self.assertEqual(parts, [["a", "d"], ["b", "c"]])
        with mock.patch.object(dev, "split_evenly", return_value=[["shared"]]) as rule:
            self.assertEqual(dev.split_scripts(["x"], 1), [["shared"]])
            self.assertEqual(dev.split_tool_modules(["x"], 1), [["shared"]])
        self.assertEqual(rule.call_count, 2, "the GUT shards and these use one rule")

    def test_r2_an_unlisted_module_or_script_counts_as_the_middle_one(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "times.json"
            path.write_text(json.dumps({"a": 100.0, "b": 10.0, "c": 1.0}), encoding="utf-8")
            for constant, split in (
                ("TOOL_TIMES", dev.split_tool_modules),
                ("TEST_TIMES", dev.split_scripts),
            ):
                with mock.patch.object(dev, constant, path):
                    # As 10, "new" follows b and leaves c the lighter tie; as 100 it would follow
                    # a, and as less than 1 it would come last and join b's part.
                    parts = split(["a", "b", "c", "new"], 3)
                self.assertEqual(parts, [["a"], ["b", "c"], ["new"]], constant)


class Workflow(unittest.TestCase):
    def setUp(self) -> None:
        self.text = WORKFLOW.read_text(encoding="utf-8")

    def job(self, name: str) -> str:
        """The text of the job whose key is [name]."""
        found = re.search(rf"^  {name}:\n((?:    .*\n|\n)+)", self.text + "\n", re.MULTILINE)
        self.assertIsNotNone(found, f"the workflow has a job {name}")
        return found[1]

    def test_r3_the_tool_tests_are_four_jobs(self) -> None:
        job = self.job("tools")
        self.assertIn("name: tool tests ${{ matrix.shard }}/4\n", job)
        self.assertIn("shard: [1, 2, 3, 4]\n", job)
        self.assertIn("timeout-minutes: 25\n", job)
        self.assertIn("fail-fast: false\n", job)
        self.assertNotIn("tool tests that run Godot", self.text)

    def test_r3_every_step_and_every_test_runs_once(self) -> None:
        commands = re.findall(r"^ +(python tools/dev\.py .+)$", self.text, re.MULTILINE)
        self.assertEqual(
            sorted(commands),
            [
                "python tools/dev.py check --only=tools --shard=${{ matrix.shard }}/4",
                "python tools/dev.py check --skip=tests,tools",
                "python tools/dev.py test --shard=${{ matrix.shard }}/4 --jobs=2",
            ],
        )
        self.assertIn("--only=tools", self.job("tools"))
        self.assertIn("shard: [1, 2, 3, 4]\n", self.job("tests"))
        self.assertNotIn("matrix", self.job("steps"), "the other steps run in one job, once")

        # What the shardless command leaves out is what the shards hold.
        ran: list[str] = []
        recorders = {name: (lambda name=name: ran.append(name) or "ran") for name in dev.STEPS}
        args = argparse.Namespace(only=None, skip="tests,tools")
        with mock.patch.dict(dev.STEPS, recorders), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(dev.command_check(args), 0)
        self.assertEqual(sorted([*ran, "tests", "tools"]), sorted(dev.STEPS))


class FormatStep(unittest.TestCase):
    """The format step on a made-up tree whose paths together pass Windows' limit."""

    WINDOWS_LIMIT = 32_767

    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        root = Path(folder.name)
        self.scripts = []
        for name in dev.SOURCE_DIRS:
            (root / name).mkdir()
            for number in range(200):
                path = Path(name) / f"a_script_with_quite_a_long_name_{number:03}.gd"
                (root / path).touch()
                self.scripts.append(str(path))
        self.assertGreater(len(" ".join(self.scripts)), self.WINDOWS_LIMIT)
        self.commands: list[list[str]] = []
        # Each tool's problem scripts, and what it says of each.
        self.problems: dict[str, list[str]] = {"gdformat": [], "gdlint": []}
        for patch in (
            mock.patch.object(dev, "ROOT", root),
            mock.patch.object(dev, "run", self.run_tool),
        ):
            patch.start()
            self.addCleanup(patch.stop)

    def run_tool(self, command: list[str], timeout: int, env: object = None) -> tuple[int, str]:
        self.commands.append(command)
        tool = next(name for name in self.problems if name in command)
        found = [script for script in self.problems[tool] if script in command]
        return (1 if found else 0), "".join(f"{tool} minds {script}\n" for script in found)

    def handed(self, tool: str) -> list[str]:
        """Every script handed to [tool], over all its commands."""
        return [arg for command in self.commands if tool in command for arg in command[1:]
                if arg.endswith(".gd")]

    def assert_short(self) -> None:
        self.assertLessEqual(dev.COMMAND_CHARS, self.WINDOWS_LIMIT // 2, "well under the limit")
        for command in self.commands:
            self.assertLessEqual(len(subprocess.list2cmdline(command)), dev.COMMAND_CHARS)

    def test_r6_every_script_is_handed_over_once_in_short_commands(self) -> None:
        summary = dev.step_format()
        self.assertIn(f"{len(self.scripts)} scripts", summary)
        for tool in self.problems:
            self.assertEqual(sorted(self.handed(tool)), sorted(self.scripts), tool)
        for command in self.commands:
            self.assertEqual("--check" in command, "gdformat" in command, "in every batch")
        self.assert_short()

    def test_r6_a_problem_in_any_batch_fails_the_step(self) -> None:
        for tool in self.problems:
            for bad in ([self.scripts[-1]], [self.scripts[0], self.scripts[-1]]):
                with self.subTest(tool=tool, bad=bad):
                    self.problems[tool] = bad
                    with self.assertRaises(dev.StepFailed) as failed:
                        dev.step_format()
                    for script in bad:
                        self.assertIn(f"{tool} minds {script}", str(failed.exception))
            self.problems[tool] = []

    def test_r6_the_format_command_goes_in_batches_too(self) -> None:
        self.problems["gdformat"] = [self.scripts[0]]
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(dev.command_format(argparse.Namespace()), 1, "an early batch's code")
        self.assertIn(f"gdformat minds {self.scripts[0]}", out.getvalue())
        self.assertEqual(sorted(self.handed("gdformat")), sorted(self.scripts))
        self.assertFalse(any("--check" in command for command in self.commands))
        self.assert_short()


class Records(MadeUpModules):
    def log(self, name: str, text: str) -> str:
        path = self.folder / name
        path.write_text(text, encoding="utf-8")
        return str(path)

    def run_command(self, *arguments: str) -> tuple[int, str]:
        args = dev.build_parser().parse_args(list(arguments))
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = args.handler(args)
        return code, out.getvalue()

    def test_r4_the_tool_times_are_what_ci_printed(self) -> None:
        self.write_times({"test_gone.py": 5.0})
        tables = [{"test_b.py": 200.25, "test_a.py": 0.01}, {"test_c.py": 7.0}]
        logs = []
        for number, table in enumerate(tables, 1):
            printed = f"  99.0  test_not_in_a_table.py\n{dev.tool_times_table(table)}\n[tools] ok"
            stamp = f"tool tests {number}/4\tCheck\t2026-12-25T01:02:03.4567890Z "
            lines = "\n".join(stamp + line for line in printed.splitlines())
            logs.append(self.log(f"{number}.log", lines + "\n"))
        code, text = self.run_command("tool-times", *logs)
        self.assertEqual(code, 0, text)
        written = json.loads(self.times.read_text(encoding="utf-8"))
        self.assertEqual(written, {"test_a.py": 0.1, "test_b.py": 200.2, "test_c.py": 7.0})
        self.assertEqual(list(written), sorted(written))

    def test_r4_a_log_that_says_nothing_or_twice_writes_nothing(self) -> None:
        self.write_times({"test_kept.py": 5.0})
        table = self.log("one.log", dev.tool_times_table({"test_a.py": 1.0}) + "\n")
        empty = self.log("none.log", "nothing\n")
        for logs, why in (([empty], "no table"), ([table, table], "twice")):
            code, text = self.run_command("tool-times", *logs)
            self.assertEqual(code, 1)
            self.assertIn(why, text)
        self.assertEqual(json.loads(self.times.read_text(encoding="utf-8")), {"test_kept.py": 5.0})

    def test_r4_a_failed_step_s_log_is_refused(self) -> None:
        self.write_times({"test_kept.py": 5.0})
        table = dev.tool_times_table({"test_a.py": 1200.0, "test_out_of_time.py": 1.0})
        good = self.log("good.log", dev.tool_times_table({"test_b.py": 3.0}) + "\n[tools] ok (1)\n")
        printed = f"{table}\n[tools] FAIL\ntest_out_of_time.py: timed out after 1s\n"
        stamp = "tool tests 2/4\tCheck\t2026-12-25T01:02:03.4567890Z "
        stamped = "".join(f"{stamp}{line}\n" for line in printed.splitlines())
        for number, text in enumerate((printed, stamped)):
            code, said = self.run_command("tool-times", good, self.log(f"bad{number}.log", text))
            self.assertEqual(code, 1, said)
            self.assertIn("the tools step failed in log 2", said)
        self.assertEqual(json.loads(self.times.read_text(encoding="utf-8")), {"test_kept.py": 5.0})

    def test_r4_a_whole_run_records_the_gut_scripts(self) -> None:
        path = self.folder / "test_times.json"
        path.write_text('{"tests/unit/test_gone.gd": 5.0}', encoding="utf-8")
        rows = [
            ("tests/unit/test_b.gd", "test_one", 1.25),
            ("tests/unit/test_b.gd", "test_two", 2.0),
            ("tests/unit/test_a.gd", "test_quick", 0.001),
        ]
        asked: list[tuple] = []

        def run_tests(*options: object) -> dev.TestRun:
            asked.append(options)
            return dev.TestRun("3 passing", rows, 4.0)

        with mock.patch.object(dev, "TEST_TIMES", path), mock.patch.object(
            dev, "run_tests", run_tests
        ):
            code, text = self.run_command("test", "--record-times", "--jobs=2")
            self.assertEqual(code, 0, text)
            self.assertEqual(asked, [(None, None, 2, True)], "the whole suite, timed")
            written = json.loads(path.read_text(encoding="utf-8"))
            self.assertEqual(written, {"tests/unit/test_a.gd": 0.1, "tests/unit/test_b.gd": 3.2})

            for part in ("--only=test_a", "--shard=1/4"):
                code, text = self.run_command("test", "--record-times", part)
                self.assertEqual(code, 2, "a part of the suite would lose the rest")
                self.assertIn("whole suite", text)
            self.assertEqual(len(asked), 1)

    def test_r4_the_files_name_only_what_there_is(self) -> None:
        with mock.patch.object(dev, "GODOT_TOOL_TESTS", "tools/tests/godot"):
            modules = dev.tool_modules()
        recorded = ROOT / "tools/tests/godot" / "tool_times.json"
        for path, known in (
            (recorded, modules),
            (ROOT / "tests" / "test_times.json", dev.test_scripts()),
        ):
            times = json.loads(path.read_text(encoding="utf-8"))
            self.assertEqual(sorted(set(times) - set(known)), [], path)
            self.assertTrue(times, path)
            self.assertTrue(all(seconds > 0 for seconds in times.values()))


if __name__ == "__main__":
    unittest.main()
