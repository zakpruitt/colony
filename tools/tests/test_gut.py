"""devkit/gut.py: which test scripts each Godot is given, and how long each took."""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path
from unittest import mock

from devkit import gut, shares, shell
from tests.support import TempFolder, command, fake_godot

EVERY = gut.scripts_under()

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


class TheScripts(unittest.TestCase):
    def test_they_are_what_gut_finds(self) -> None:
        config = json.loads((shell.ROOT / ".gutconfig.json").read_text(encoding="utf-8"))
        self.assertEqual(config["dirs"], [f"res://{gut.FOLDER}"])
        self.assertTrue(config["include_subdirs"])
        self.assertEqual((config["prefix"], config["suffix"]), (gut.PREFIX, gut.SUFFIX))
        found = (shell.ROOT / "tests").rglob("test_*.gd")
        self.assertEqual(EVERY, sorted(p.relative_to(shell.ROOT).as_posix() for p in found))
        self.assertGreater(len(EVERY), 50)

    def test_the_times_name_no_script_that_is_gone(self) -> None:
        times = gut.TIMES.read()
        self.assertEqual(sorted(set(times) - set(EVERY)), [])
        self.assertTrue(all(seconds > 0 for seconds in times.values()))


class Parts(unittest.TestCase):
    """What each Godot is handed, for the ways the command is asked."""

    def test_the_whole_suite_in_one_is_found_by_gut_itself(self) -> None:
        with fake_godot() as fake:
            gut.run(jobs=1)
        self.assertEqual(len(fake.calls), 1)
        self.assertEqual(fake.every_script(), [])
        self.assertNotIn("-gconfig=", fake.calls[0])
        self.assertEqual(fake.calls[0][:2], ["--fixed-fps", "60"], "a frame as long on any machine")

    def test_jobs_share_every_script_as_ci_s_shards_do(self) -> None:
        with fake_godot() as fake:
            done = gut.run(jobs=4)
        self.assertEqual(fake.every_script(), EVERY, "every script, once")
        shards = gut.TIMES.split(EVERY, 4)
        self.assertEqual(sorted(map(fake.scripts, fake.calls)), sorted(shards))
        for call in fake.calls:
            self.assertIn("-gconfig=", call, "without the config, whose folder adds every script")
            self.assertIn("-gexit", call)
        self.assertEqual(done.summary, f"{len(EVERY)} passing, in 4 processes")

    def test_with_no_jobs_named_the_machine_says(self) -> None:
        with fake_godot() as fake, mock.patch.object(shares, "machine_jobs", lambda: 5):
            self.assertIn("5 processes", gut.step())
        self.assertEqual(len(fake.calls), 5)

    def test_a_name_narrows_them(self) -> None:
        wanted = [script for script in EVERY if "test_06" in Path(script).name]
        self.assertGreater(len(wanted), 3)
        with fake_godot() as fake:
            gut.run(only="test_06", jobs=3)
        self.assertEqual((fake.every_script(), len(fake.calls)), (wanted, 3))
        with fake_godot() as fake:
            gut.run(only=Path(wanted[0]).name, jobs=8)
        self.assertEqual((fake.every_script(), len(fake.calls)), (wanted[:1], 1), "no idle Godot")
        with fake_godot() as fake, self.assertRaises(shell.StepFailed) as failed:
            gut.run(only="tset_06")
        self.assertIn("matches no test script", str(failed.exception))

    def test_a_shard_is_one_godot_unless_jobs_are_named(self) -> None:
        shard = gut.TIMES.split(EVERY, 4)[1]
        with fake_godot() as fake, mock.patch.object(shares, "machine_jobs", lambda: 5):
            gut.run(shard=(2, 4))
        self.assertEqual((fake.every_script(), len(fake.calls)), (shard, 1))
        with fake_godot() as fake:
            done = gut.run(shard=(2, 4), jobs=2)
        self.assertEqual((fake.every_script(), len(fake.calls)), (shard, 2))
        self.assertIn(f"shard 2/4: {len(shard)} scripts, in 2 processes", done.summary)

    def test_a_shard_and_a_name_run_what_both_hold(self) -> None:
        first = gut.TIMES.split(EVERY, 4)[0][0]
        name = Path(first).name
        with fake_godot() as fake:
            gut.run(only=name, shard=(1, 4))
            held_elsewhere = gut.run(only=name, shard=(2, 4))
        self.assertEqual(fake.every_script(), [first], "no Godot for a shard with none of them")
        self.assertIn("other shards hold them", held_elsewhere.summary)

    def test_a_shard_with_nothing_in_it_fails(self) -> None:
        count = len(EVERY) + 4
        with fake_godot(), self.assertRaises(shell.StepFailed) as failed:
            gut.run(shard=(count, count))
        self.assertIn("holds no script", str(failed.exception))


class Failures(unittest.TestCase):
    def test_one_that_fails_is_named_and_the_others_end(self) -> None:
        broken = gut.TIMES.split(EVERY, 4)[2][0]
        with fake_godot(failing=broken) as fake, self.assertRaises(shell.StepFailed) as failed:
            gut.run(jobs=4)
        self.assertEqual(len(fake.calls), 4)
        text = str(failed.exception)
        self.assertIn("process 3/4 (alone: `test --shard=3/4`)", text)
        self.assertIn("it broke", text, "with its own output")
        self.assertNotIn("Passing Tests", text, "and not that of those that passed")
        broken = gut.TIMES.split(EVERY, 4)[1][0]
        with fake_godot(failing=broken), self.assertRaises(shell.StepFailed) as failed:
            gut.run(shard=(2, 4), jobs=2)
        self.assertIn("shard 2/4, process", str(failed.exception))

    def test_one_that_cannot_end_stops_the_others(self) -> None:
        parts = [gut.Part([f"tests/{name}.gd"], f"[{name}] ") for name in "abc"]

        def headless(args: list[str], _timeout: float) -> tuple[int, str]:
            if "b.gd" in args[-1]:
                raise shell.StepFailed("timed out after 1s")
            shell.STOP_RUNS.wait(30)
            raise shell.StepFailed(shell.STOPPED)

        with (
            fake_godot(),
            mock.patch.object(gut.godot, "headless", headless),
            mock.patch.object(gut, "parts_of", lambda *_args: parts),
            self.assertRaises(shell.StepFailed) as failed,
        ):
            gut.run()
        self.assertEqual(
            str(failed.exception), "[b] timed out after 1s\n\n2 other processes were stopped"
        )


class TheTimes(TempFolder):
    ROWS = [
        ("tests/unit/test_a.gd", "test_slow", 3.25),
        ("tests/unit/test_a.gd", "test_broken", 0.25),
        ("tests/acceptance/test_b.gd", "test_quick", 0.5),
    ]

    def test_gut_s_are_read(self) -> None:
        path = self.write("times.xml", JUNIT)
        self.assertEqual(gut.read_times(path), self.ROWS, "and nothing from a failure's own text")

    def test_the_two_tables_and_the_total(self) -> None:
        self.assertEqual(
            [line.split() for line in gut.times_table(self.ROWS, wall_seconds=10.0).splitlines()],
            [
                "slowest test scripts (seconds in their tests)".split(),
                ["3.5", "tests/unit/test_a.gd"],
                ["0.5", "tests/acceptance/test_b.gd"],
                ["slowest", "tests"],
                ["3.2", "tests/unit/test_a.gd::test_slow"],
                ["0.5", "tests/acceptance/test_b.gd::test_quick"],
                ["0.2", "tests/unit/test_a.gd::test_broken"],
                "total: 3 tests in 2 scripts, 4.0s in tests, 10.0s wall".split(),
            ],
        )

    def test_each_table_stops_at_the_slowest_thirty(self) -> None:
        rows = [(f"tests/unit/test_{i:02}.gd", "test_it", float(i)) for i in range(40)]
        table = gut.times_table(rows, wall_seconds=1.0)
        self.assertEqual(len(re.findall(r"^\s*[\d.]+\s+tests/\S+\.gd$", table, re.M)), 30)
        self.assertEqual(len(re.findall(r"^\s*[\d.]+\s+tests/\S+::test_it$", table, re.M)), 30)
        self.assertIn("test_39.gd", table)
        self.assertNotIn("test_09.gd", table)


class TheCommand(TempFolder):
    def test_it_prints_the_times_when_asked(self) -> None:
        with fake_godot() as fake:
            code, text = command("test", "--jobs=2")
        self.assertEqual(code, 0, text)
        self.assertNotIn("slowest", text)
        self.assertFalse(any("junit" in arg for call in fake.calls for arg in call))
        with fake_godot():
            code, text = command("test", "--times", "--jobs=3")
        self.assertEqual(code, 0, text)
        self.assertIn("total: 3 tests in 3 scripts, 6.0s in tests", text)
        self.assertLess(text.index("total:"), text.index("[tests] ok"), "after the run, then ok")

    def test_a_whole_run_records_them(self) -> None:
        path = self.write("times.json", '{"tests/unit/test_gone.gd": 5.0}')
        with mock.patch.object(gut, "TIMES", shares.Times(path)), fake_godot() as fake:
            for part in ("--only=test_06", "--shard=1/4"):
                code, text = command("test", "--record-times", part)
                self.assertEqual(code, 1, "a part of the suite would lose the rest")
                self.assertIn("whole suite", text)
            self.assertEqual(fake.calls, [])
            code, text = command("test", "--record-times", "--jobs=2")
        self.assertEqual(code, 0, text)
        self.assertEqual(sorted(json.loads(path.read_text(encoding="utf-8")).values()), [2.0, 2.0])

    def test_a_failed_run_fails_it_and_keeps_all_that_was_printed(self) -> None:
        with fake_godot(failing=EVERY[0]):
            code, text = command("test", "--jobs=2")
            logs = list(gut.LOGS.glob("*.log"))
            self.assertEqual([log.read_text(encoding="utf-8")[:6] for log in logs], ["res://"])
        self.assertEqual(code, 1)
        self.assertIn("[tests] FAIL", text)
        self.assertIn(f"all it printed: {logs[0]}", text)
