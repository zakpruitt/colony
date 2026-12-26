"""devkit/tool_tests.py: the tools' own tests, on made-up modules of them."""

from __future__ import annotations

import json
import os
import re
import unittest
from unittest import mock

from devkit import godot, shares, shell, tool_tests
from tests.support import TempFolder, command

QUICK = """import unittest


class Quick(unittest.TestCase):
    def test_one(self) -> None:
        self.assertTrue(True)

    def test_two(self) -> None:
        self.assertTrue(True)
"""
# Its test takes no time: its seconds are its class's set-up.
SLOW_AND_BROKEN = """import time
import unittest


class Broken(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        time.sleep(1.5)

    def test_it(self) -> None:
        self.fail("it broke on purpose")
"""
STARTS_GODOT = """import os
import subprocess
import unittest


class StartsGodot(unittest.TestCase):
    def test_the_version_prints(self) -> None:
        done = subprocess.run([os.environ["GODOT"], "--headless", "--version"], check=False)
        self.assertEqual(done.returncode, 0)
"""


class MadeUpModules(TempFolder):
    """Packages of tests of its own in the place of tools/tests and tools/tests/runs."""

    def setUp(self) -> None:
        super().setUp()
        self.write("tests/__init__.py")
        self.write("tests/support.py", "raise AssertionError('no module of tests')\n")
        self.write("tests/runs/__init__.py")
        self.times = shares.Times(self.write("times.json", "{}"))
        for patch in (
            mock.patch.dict(os.environ, {godot.IMPORTED: "1"}),
            mock.patch.object(tool_tests, "TOOLS", str(self.root)),
            mock.patch.object(tool_tests, "RUN_TIMES", self.times),
        ):
            patch.start()
            self.addCleanup(patch.stop)

    def rows(self, text: str) -> dict[str, float]:
        """The modules' seconds in the table of [text], in its order."""
        found = re.findall(r"^ *(\d+\.\d)  (tests\.runs\.\w+)$", text, re.MULTILINE)
        return {module: float(seconds) for seconds, module in found}


class TheOnesWithNoGodot(MadeUpModules):
    def test_every_module_is_run(self) -> None:
        self.write("tests/test_a.py", QUICK)
        self.write("tests/test_b.py", QUICK)
        self.write("tests/runs/test_c.py", SLOW_AND_BROKEN)
        self.assertEqual(tool_tests.step(), "4 tests in 2 modules", "and none of runs/")

    def test_each_that_fails_is_named(self) -> None:
        self.write("tests/test_a.py", QUICK)
        self.write("tests/test_b.py", SLOW_AND_BROKEN)
        self.write("tests/test_c.py", "import no_such_module\n")
        with self.assertRaises(shell.StepFailed) as failed:
            tool_tests.step()
        text = str(failed.exception)
        for word in ("tests.test_b: exit 1", "it broke on purpose", "tests.test_c", "no_such_module"):
            self.assertIn(word, text)
        self.assertNotIn("tests.test_a", text)

    def test_one_that_starts_godot_fails(self) -> None:
        self.write("tests/test_a.py", STARTS_GODOT)
        with self.assertRaises(shell.StepFailed) as failed:
            tool_tests.step()
        self.assertIn("test_the_version_prints", str(failed.exception))


class TheOnesThatRunIt(MadeUpModules):
    def test_each_module_s_seconds_are_printed_when_one_fails(self) -> None:
        self.write("tests/runs/test_a_quick.py", QUICK)
        self.write("tests/runs/test_b_slow.py", SLOW_AND_BROKEN)
        code, text = command("runs")
        self.assertEqual(code, 1, text)
        rows = self.rows(text)
        self.assertEqual(list(rows), ["tests.runs.test_b_slow", "tests.runs.test_a_quick"], text)
        self.assertGreaterEqual(rows["tests.runs.test_b_slow"], 1.5, "a class's set-up counts")
        total = re.search(r"^ *(\d+\.\d)  in all, 2 modules$", text, re.MULTILINE)
        self.assertIsNotNone(total, text)
        self.assertAlmostEqual(float(total[1]), sum(rows.values()), delta=0.11)
        self.assertIn("[runs] FAIL", text)
        self.assertIn("it broke on purpose", text)

    def test_one_out_of_time_is_named_and_the_rest_still_run(self) -> None:
        self.write("tests/runs/test_a.py", QUICK)
        self.write("tests/runs/test_b.py", QUICK)

        def run(command: list[str], timeout: float, env: object = None) -> tuple[int, str]:
            if "tests.runs.test_a" in command:
                raise shell.StepFailed(f"timed out after {timeout:.0f}s")
            return 0, "Ran 2 tests\n\nOK\n"

        with mock.patch.object(shell, "run", run):
            code, text = command("runs")
        self.assertEqual(code, 1)
        self.assertIn("tests.runs.test_a: timed out", text)
        self.assertEqual(len(self.rows(text)), 2, text)

    def test_a_shard_runs_its_own_and_no_other(self) -> None:
        names = [f"tests.runs.test_{letter}" for letter in "abcde"]
        for letter in "abcde":
            self.write(f"tests/runs/test_{letter}.py", QUICK)
        ran: list[str] = []
        for index in (1, 2):
            code, text = command("runs", f"--shard={index}/2")
            self.assertEqual(code, 0, text)
            self.assertEqual(sorted(self.rows(text)), self.times.split(names, 2)[index - 1])
            self.assertIn(f"shard {index}/2", text)
            ran += self.rows(text)
        self.assertEqual(sorted(ran), names)
        code, text = command("runs", "--shard=6/6")
        self.assertEqual(code, 1, "a part that holds nothing proves nothing")
        self.assertIn("no module to run", text)

    def test_a_name_narrows_them(self) -> None:
        self.write("tests/runs/test_a.py", QUICK)
        self.write("tests/runs/test_b.py", QUICK)
        code, text = command("runs", "--only=test_b")
        self.assertEqual((code, list(self.rows(text))), (0, ["tests.runs.test_b"]), text)
        self.assertIn("2 tests in 1 of 2 modules", text)
        self.assertEqual(command("runs", "--only=tset_b")[0], 1)

    def test_a_whole_run_records_their_seconds(self) -> None:
        self.write("tests/runs/test_a.py", QUICK)
        for part in ("--only=test_a", "--shard=1/4"):
            self.assertEqual(command("runs", "--record-times", part)[0], 1)
        self.assertEqual(self.times.read(), {})
        code, text = command("runs", "--record-times")
        self.assertEqual(code, 0, text)
        self.assertEqual(list(self.times.read()), ["tests.runs.test_a"])


class TheRealOnes(unittest.TestCase):
    def test_the_times_name_no_module_that_is_gone(self) -> None:
        times = json.loads(tool_tests.RUN_TIMES.path.read_text(encoding="utf-8"))
        self.assertTrue(times)
        self.assertEqual(sorted(set(times) - set(tool_tests.modules(tool_tests.RUNS))), [])
        self.assertTrue(all(seconds > 0 for seconds in times.values()))

    def test_every_file_with_a_test_in_it_is_run(self) -> None:
        files = (shell.ROOT / "tools" / "tests").rglob("*.py")
        found = {path.stem for path in files if "    def test_" in path.read_text(encoding="utf-8")}
        run = {*tool_tests.modules(tool_tests.TESTS), *tool_tests.modules(tool_tests.RUNS)}
        self.assertEqual(found, {module.rpartition(".")[2] for module in run})
