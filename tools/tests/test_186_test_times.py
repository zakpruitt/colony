"""Acceptance tests for spec 186 (the tests run in half the time).

R1: `test --times` reads the times GUT wrote into the two tables, and `--jobs` splits the
scripts over several Godot processes and fails if one of them fails. R3: no test function
has gone. R2, R4 and R5 are the wall times, the repeated runs and the CI run in the pull
request; R6 is read.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import contextlib
import io
import json
import os
import re
import sys
import threading
import time
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402

ROOT = TOOLS.parent

# The test functions under tests/ when this spec began, on dev at 2a13125.
TESTS_BEFORE = 1345

JUNIT = """<?xml version="1.0" encoding="UTF-8"?>
<testsuites name="GutTests" failures="1" tests="3" >
  <testsuite name="tests/unit/test_a.gd" tests="2" failures="1" skipped="0" time="3.5" >
      <testcase name="test_slow" assertions="2" status="pass" classname="tests/unit/test_a.gd" time="3.25" >
      </testcase>
      <testcase name="test_broken" assertions="1" status="fail" classname="tests/unit/test_a.gd" time="0.25" >
      <failure message="failed"><![CDATA[[2] is not > [3] <testcase name="no" time="9" >]]></failure></testcase>
  </testsuite>
  <testsuite name="tests/acceptance/test_b.gd" tests="1" failures="0" skipped="0" time="0.5" >
      <testcase name="test_quick" assertions="1" status="pass" classname="tests/acceptance/test_b.gd" time="0.5" >
      </testcase>
  </testsuite>
</testsuites>"""


def junit(script: str, seconds: float) -> str:
    """What GUT writes for one script with one passing test that took [seconds]."""
    return (
        f'<testsuites name="GutTests" failures="0" tests="1" >\n'
        f'<testsuite name="{script}" tests="1" failures="0" skipped="0" time="{seconds}" >\n'
        f'<testcase name="test_it" assertions="1" status="pass" classname="{script}"'
        f' time="{seconds}" >\n</testcase>\n</testsuite>\n</testsuites>'
    )


class FakeGodot:
    """Stands in for Godot: records each run, writes the times GUT would, and fails a run that
    is given a script named in [failing]."""

    def __init__(self, failing: str = "") -> None:
        self.calls: list[list[str]] = []
        self.failing = failing
        self._lock = threading.Lock()

    def __call__(self, args: list[str], timeout: int) -> tuple[int, str]:
        with self._lock:
            self.calls.append(list(args))
        scripts = self.scripts(args)
        for arg in args:
            if arg.startswith("-gjunit_xml_file="):
                first = scripts[0] if scripts else "tests/unit/test_whole.gd"
                Path(arg.split("=", 1)[1]).write_text(junit(first, 2.0), encoding="utf-8")
        if self.failing and self.failing in scripts:
            return 1, f"res://{self.failing}\n* test_it\n[Failed]: it broke\nFailing Tests 1\n"
        return 0, f"Passing Tests {max(1, len(scripts))}\n"

    @staticmethod
    def scripts(args: list[str]) -> list[str]:
        listed = [arg.split("=", 1)[1] for arg in args if arg.startswith("-gtest=")]
        return [s.removeprefix("res://") for s in listed[0].split(",")] if listed else []


def run_tests(fake: object, **options: object) -> dev.TestRun:
    with mock.patch.dict(os.environ, {dev.IMPORTED: "1"}), mock.patch.object(dev, "godot", fake):
        return dev.run_tests(**options)


class Times(unittest.TestCase):
    def test_r1_gut_s_times_are_read(self) -> None:
        rows = dev.parse_times(JUNIT)
        self.assertEqual(
            rows,
            [
                ("tests/unit/test_a.gd", "test_slow", 3.25),
                ("tests/unit/test_a.gd", "test_broken", 0.25),
                ("tests/acceptance/test_b.gd", "test_quick", 0.5),
            ],
            "each test once, and nothing from a failure's own text",
        )

    def test_r1_the_two_tables_and_the_total(self) -> None:
        table = dev.times_table(dev.parse_times(JUNIT), wall_seconds=10.0)
        lines = table.splitlines()
        scripts = lines.index("slowest test scripts (seconds in their tests)")
        tests = lines.index("slowest tests")
        self.assertLess(scripts, tests)
        self.assertEqual(
            [line.split() for line in lines[scripts + 1 : tests]],
            [["3.5", "tests/unit/test_a.gd"], ["0.5", "tests/acceptance/test_b.gd"]],
            "scripts by the sum of their tests, slowest first",
        )
        self.assertEqual(
            [line.split() for line in lines[tests + 1 : tests + 4]],
            [
                ["3.2", "tests/unit/test_a.gd::test_slow"],
                ["0.5", "tests/acceptance/test_b.gd::test_quick"],
                ["0.2", "tests/unit/test_a.gd::test_broken"],
            ],
        )
        self.assertIn("total: 3 tests in 2 scripts, 4.0s in tests, 10.0s wall", lines[-1])

    def test_r1_each_table_stops_at_thirty(self) -> None:
        rows = [(f"tests/unit/test_{i:02}.gd", "test_it", float(i)) for i in range(40)]
        table = dev.times_table(rows, wall_seconds=1.0)
        self.assertEqual(len(re.findall(r"^\s*[\d.]+\s+tests/\S+\.gd$", table, re.M)), 30)
        self.assertEqual(len(re.findall(r"^\s*[\d.]+\s+tests/\S+::test_it$", table, re.M)), 30)
        self.assertIn("test_39.gd", table)
        self.assertNotIn("test_09.gd", table, "the slowest thirty, not the first")

    def test_r1_the_command_prints_them(self) -> None:
        fake = FakeGodot()
        out = io.StringIO()
        args = dev.build_parser().parse_args(["test", "--times", "--jobs=3"])
        with (
            mock.patch.dict(os.environ, {dev.IMPORTED: "1"}),
            mock.patch.object(dev, "godot", fake),
            contextlib.redirect_stdout(out),
        ):
            code = args.handler(args)
        self.assertEqual(code, 0, out.getvalue())
        text = out.getvalue()
        self.assertIn("slowest test scripts", text)
        self.assertIn("slowest tests", text)
        self.assertIn("total: 3 tests in 3 scripts, 6.0s in tests", text)
        self.assertLess(text.index("total:"), text.index("[tests] ok"), "after the run, then ok")

    def test_r1_no_times_are_asked_for_without_the_flag(self) -> None:
        fake = FakeGodot()
        run = run_tests(fake, jobs=2)
        self.assertEqual(run.times, [])
        self.assertFalse(any("junit" in arg for call in fake.calls for arg in call))


class Jobs(unittest.TestCase):
    def test_r1_jobs_split_every_script_once(self) -> None:
        every = dev.test_scripts()
        fake = FakeGodot()
        run = run_tests(fake, jobs=4)
        self.assertEqual(len(fake.calls), 4, "one Godot for each job")
        seen = [script for call in fake.calls for script in FakeGodot.scripts(call)]
        self.assertEqual(sorted(seen), every, "every script, once")
        for call in fake.calls:
            self.assertIn("-gconfig=", call, "without the config, whose folder adds every script")
            self.assertIn("-gexit", call)
        self.assertEqual(
            sorted(FakeGodot.scripts(call) for call in fake.calls),
            sorted(dev.shard_scripts(every, index, 4) for index in (1, 2, 3, 4)),
            "the parts are the shards CI runs",
        )
        self.assertIn(f"{len(every)} passing", run.summary)
        self.assertIn("4 processes", run.summary)

    def test_r1_a_failure_in_one_fails_the_run(self) -> None:
        every = dev.test_scripts()
        broken = dev.shard_scripts(every, 3, 4)[0]
        fake = FakeGodot(failing=broken)
        with self.assertRaises(dev.StepFailed) as failed:
            run_tests(fake, jobs=4)
        self.assertEqual(len(fake.calls), 4, "the others still ran to their end")
        text = str(failed.exception)
        self.assertIn("process 3/4", text, "the failing one is named")
        self.assertIn("it broke", text, "with its own output")
        self.assertNotIn("Passing Tests", text, "and not the output of those that passed")

    def test_r1_only_narrows_what_the_jobs_share(self) -> None:
        fake = FakeGodot()
        run_tests(fake, only="test_06", jobs=3)
        seen = [script for call in fake.calls for script in FakeGodot.scripts(call)]
        wanted = [s for s in dev.test_scripts() if "test_06" in Path(s).name]
        self.assertGreater(len(wanted), 3)
        self.assertEqual(sorted(seen), wanted)
        self.assertEqual(len(fake.calls), 3)

        fake = FakeGodot()
        one = Path(wanted[0]).name
        run_tests(fake, only=one, jobs=8)
        self.assertEqual(len(fake.calls), 1, "no more processes than scripts")

        with self.assertRaises(dev.StepFailed) as failed:
            run_tests(FakeGodot(), only="tset_186", jobs=3)
        self.assertIn("matches no test script", str(failed.exception))

    def test_r1_one_job_is_one_godot_on_the_whole_suite(self) -> None:
        fake = FakeGodot()
        run_tests(fake, jobs=1)
        self.assertEqual(len(fake.calls), 1)
        self.assertFalse(any(arg.startswith("-gtest=") for arg in fake.calls[0]))

    def test_r1_a_shard_is_one_godot_unless_jobs_are_asked_for(self) -> None:
        shard = dev.shard_scripts(dev.test_scripts(), 2, 4)
        fake = FakeGodot()
        with mock.patch.object(dev, "default_jobs", lambda: 5):
            run_tests(fake, shard=(2, 4))
        self.assertEqual(len(fake.calls), 1, "the machine's default is not a shard's")
        self.assertEqual(FakeGodot.scripts(fake.calls[0]), shard)

        fake = FakeGodot()
        run = run_tests(fake, shard=(2, 4), jobs=2)
        self.assertEqual(len(fake.calls), 2)
        seen = [script for call in fake.calls for script in FakeGodot.scripts(call)]
        self.assertEqual(sorted(seen), shard, "the shard's scripts, each once")
        self.assertIn("shard 2/4", run.summary)
        self.assertIn("2 processes", run.summary)

        with self.assertRaises(dev.StepFailed) as failed:
            run_tests(FakeGodot(failing=shard[0]), shard=(2, 4), jobs=2)
        self.assertIn("shard 2/4, process", str(failed.exception))

    def test_r1_the_default_comes_from_cores_and_free_memory(self) -> None:
        gb = 1024**3
        self.assertEqual(dev.default_jobs(cores=1, free_bytes=64 * gb), 1)
        self.assertEqual(dev.default_jobs(cores=4, free_bytes=64 * gb), 2, "half the cores")
        self.assertEqual(dev.default_jobs(cores=8, free_bytes=64 * gb), 4)
        self.assertEqual(dev.default_jobs(cores=64, free_bytes=64 * gb), dev.MAX_JOBS)
        self.assertEqual(
            dev.default_jobs(cores=16, free_bytes=3 * dev.JOB_MEMORY_BYTES),
            3,
            "no more than the free memory holds",
        )
        self.assertEqual(dev.default_jobs(cores=16, free_bytes=6 * gb), 4, "1.5 GB a process")
        self.assertEqual(dev.default_jobs(cores=16, free_bytes=0), 1, "never none")
        self.assertEqual(dev.default_jobs(cores=16, free_bytes=None), 8, "memory unknown")
        self.assertGreaterEqual(dev.default_jobs(), 1, "this machine's own")

    def test_r1_the_step_uses_the_default(self) -> None:
        fake = FakeGodot()
        with (
            mock.patch.dict(os.environ, {dev.IMPORTED: "1"}),
            mock.patch.object(dev, "godot", fake),
            mock.patch.object(dev, "default_jobs", lambda: 5),
        ):
            summary = dev.step_tests()
        self.assertEqual(len(fake.calls), 5)
        self.assertIn("5 processes", summary)

    def test_r1_bad_jobs_are_refused(self) -> None:
        for jobs in ("0", "-2", "x"):
            with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                dev.build_parser().parse_args(["test", f"--jobs={jobs}"])


class Stopping(unittest.TestCase):
    """A run that ends early leaves no process of its own running."""

    SLEEPER = [sys.executable, "-c", "import time; time.sleep(120)"]

    def sleepers(self, breaks: bool) -> tuple[list[float], object]:
        """A stand-in for Godot whose every run sleeps two minutes, noting when each ended; with
        [breaks], the one given the first part raises instead."""
        ended: list[float] = []
        first = dev.split_scripts(dev.test_scripts(), 3)[0]

        def godot(args: list[str], timeout: int) -> tuple[int, str]:
            if breaks and FakeGodot.scripts(args) == first:
                raise dev.StepFailed("timed out after 1s")
            try:
                return dev.run_capped(self.SLEEPER, 300, 1024)
            finally:
                ended.append(time.monotonic())

        return ended, godot

    def test_r1_a_part_that_raises_stops_the_others(self) -> None:
        ended, godot = self.sleepers(breaks=True)
        started = time.monotonic()
        with self.assertRaises(dev.StepFailed) as failed:
            run_tests(godot, jobs=3)
        self.assertLess(time.monotonic() - started, 60, "nobody waited for the sleepers")
        self.assertEqual(len(ended), 2, "both other processes were stopped")
        text = str(failed.exception)
        self.assertIn("process 1/3", text)
        self.assertIn("timed out after 1s", text)
        self.assertIn("2 other processes were stopped", text)
        self.assertFalse(dev.STOP_RUNS.is_set(), "and the next run is not stopped by this one")

    def test_r1_an_interrupt_stops_every_process(self) -> None:
        ended, godot = self.sleepers(breaks=False)
        real_wait = dev.concurrent.futures.wait
        calls: list[int] = []

        def wait(futures: object, **options: object) -> object:
            calls.append(1)
            if len(calls) == 1:
                time.sleep(1.0)  # the processes are running
                raise KeyboardInterrupt
            return real_wait(futures, **options)

        started = time.monotonic()
        with mock.patch.object(dev.concurrent.futures, "wait", wait):
            with self.assertRaises(KeyboardInterrupt):
                run_tests(godot, jobs=3)
        self.assertLess(time.monotonic() - started, 60)
        self.assertEqual(len(ended), 3, "all three were stopped before the run let go")
        self.assertFalse(dev.STOP_RUNS.is_set())

    def test_r1_a_command_is_stopped_when_its_runner_fails(self) -> None:
        started: list[object] = []
        real_popen = dev.subprocess.Popen

        def popen(*args: object, **options: object) -> object:
            started.append(real_popen(*args, **options))
            return started[-1]

        with (
            mock.patch.object(dev.subprocess, "Popen", popen),
            mock.patch.object(dev.time, "sleep", side_effect=KeyboardInterrupt),
            self.assertRaises(KeyboardInterrupt),
        ):
            dev.run_capped(self.SLEEPER, 300, 1024)
        # A killed process is gone only once it is reaped: poll() at once can still say None.
        try:
            started[0].wait(timeout=10)
        except dev.subprocess.TimeoutExpired:
            pass
        self.assertIsNotNone(started[0].poll(), "the command is not left running")


class TimesFile(unittest.TestCase):
    def test_r4_the_times_name_every_script_outside_tools(self) -> None:
        self.assertEqual(dev.TEST_TIMES, ROOT / "tests" / "test_times.json")
        times = json.loads(dev.TEST_TIMES.read_text(encoding="utf-8"))
        # A new script counts as USUAL_TEST_SECONDS until a `--times` run gives it its own.
        self.assertGreaterEqual(len(times), 195, "the scripts measured, quick ones too")
        self.assertEqual(sorted(set(times) - set(dev.test_scripts())), [], "no script that is gone")
        self.assertTrue(all(seconds > 0 for seconds in times.values()))
        self.assertFalse((TOOLS / "test_times.json").exists(), "tools/ is read for banned words")


class NoTestLost(unittest.TestCase):
    def test_r3_no_test_function_is_lost(self) -> None:
        count = dev.test_function_count()
        self.assertGreaterEqual(count, TESTS_BEFORE, "a test function under tests/ has gone")

    def test_r3_the_count_is_of_test_functions(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "tests" / "unit").mkdir(parents=True)
            (root / "tests" / "unit" / "test_a.gd").write_text(
                "extends ColonyTest\n\n\nfunc test_one() -> void:\n\tpass\n\n\n"
                "func _helper() -> void:\n\tpass\n\n\n#func test_gone() -> void:\n"
                "func test_two() -> void:\n\tpass\n",
                encoding="utf-8",
            )
            (root / "tests" / "a_test_base.gd").write_text(
                "extends ColonyTest\n\n\nfunc test_shared() -> void:\n\tpass\n", encoding="utf-8"
            )
            self.assertEqual(dev.test_function_count(root), 3)

    def test_r3_no_test_is_pending_or_skipped(self) -> None:
        found = []
        for path in sorted((ROOT / "tests").rglob("*.gd")):
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if re.search(r"\bpending\s*\(|\bpass_test\s*\(|\bskip_script\b", line):
                    found.append(f"{path.relative_to(ROOT).as_posix()}:{number}: {line.strip()}")
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
