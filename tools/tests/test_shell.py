"""devkit/shell.py: a command is run within its limits, and never left running."""

from __future__ import annotations

import sys
import time
import unittest
from unittest import mock

from devkit import shell

SLEEPER = [sys.executable, "-c", "import time; time.sleep(120)"]


class Run(unittest.TestCase):
    def test_an_ordinary_run_returns_its_code_and_output(self) -> None:
        told = "import os; print('one'); print(os.environ['MADE_UP']); raise SystemExit(3)"
        code, output = shell.run([sys.executable, "-c", told], 30, {"MADE_UP": "two"})
        self.assertEqual(code, 3)
        self.assertEqual(output, "one\ntwo\n")

    def test_a_run_that_prints_without_end_is_stopped(self) -> None:
        started = time.monotonic()
        told = "while True: print('ERROR: again' * 50, flush=True)"
        with self.assertRaises(shell.StepFailed) as failed:
            shell.run([sys.executable, "-c", told], 60, max_bytes=1024 * 1024)
        self.assertLess(time.monotonic() - started, 30, "stopped by the limit, not the timeout")
        text = str(failed.exception)
        self.assertIn("more than 1 MB of output", text)
        self.assertIn("ERROR: again", text, "the end of the output is reported")
        self.assertLess(len(text), shell.TAIL_BYTES + 200, "and only its end")

    def test_a_run_that_never_ends_times_out(self) -> None:
        with self.assertRaises(shell.StepFailed) as failed:
            shell.run(SLEEPER, 1)
        self.assertIn("timed out after 1s", str(failed.exception))

    def test_a_command_is_stopped_when_its_runner_fails(self) -> None:
        started: list[object] = []
        real_popen = shell.subprocess.Popen

        def popen(*args: object, **options: object) -> object:
            started.append(real_popen(*args, **options))
            return started[-1]

        with (
            mock.patch.object(shell.subprocess, "Popen", popen),
            mock.patch.object(shell.os, "fstat", side_effect=KeyboardInterrupt),
            self.assertRaises(KeyboardInterrupt),
        ):
            shell.run(SLEEPER, 300)
        # A killed process is gone only once it is reaped: poll() at once can still say None.
        self.assertTrue(shell.ended_within(started[0], 10), "the command is not left running")


class AtOnce(unittest.TestCase):
    def test_results_and_failures_come_in_order(self) -> None:
        def fails() -> int:
            raise shell.StepFailed("broke")

        first, second, third = shell.at_once([lambda: 1, fails, lambda: 3], 3)
        self.assertEqual((first, third), (1, 3), "one that fails does not stop the rest")
        self.assertIsInstance(second, shell.StepFailed)
        self.assertEqual(shell.at_once([], 4), [])

    def setUp(self) -> None:
        self.begun: list[float] = []
        self.ended: list[float] = []

    def sleep(self) -> object:
        """A work that sleeps two minutes unless stopped, noting when it began and ended."""
        self.begun.append(time.monotonic())
        try:
            return shell.run(SLEEPER, 300)
        finally:
            self.ended.append(time.monotonic())

    def test_a_failure_can_stop_the_rest(self) -> None:
        def fails() -> int:
            while len(self.begun) < 2:
                time.sleep(0.01)
            raise shell.StepFailed("timed out after 1s")

        never_begun: list[int] = []
        works = [self.sleep, fails, self.sleep, lambda: never_begun.append(1)]
        started = time.monotonic()
        ends = shell.at_once(works, 3, stop_on_failure=True)
        self.assertLess(time.monotonic() - started, 60, "nobody waited for the sleepers")
        self.assertEqual(len(self.ended), 2)
        said = [str(end).splitlines()[0] for end in ends]
        self.assertEqual(said, [shell.STOPPED, "timed out after 1s", shell.STOPPED, shell.STOPPED])
        self.assertEqual(never_begun, [], "one whose turn had not come is not begun")
        self.assertFalse(shell.STOP_RUNS.is_set(), "and the next run is not stopped by this one")

    def test_an_interrupt_stops_them_all(self) -> None:
        real_wait = shell.concurrent.futures.wait
        calls: list[int] = []

        def wait(futures: object, **options: object) -> object:
            calls.append(1)
            if len(calls) == 1:
                time.sleep(1.0)  # the processes are running
                raise KeyboardInterrupt
            return real_wait(futures, **options)

        started = time.monotonic()
        with mock.patch.object(shell.concurrent.futures, "wait", wait):
            with self.assertRaises(KeyboardInterrupt):
                shell.at_once([self.sleep] * 3, 3)
        self.assertLess(time.monotonic() - started, 60)
        self.assertEqual(len(self.ended), 3, "all three were stopped before the run let go")
        self.assertFalse(shell.STOP_RUNS.is_set())


class Tail(unittest.TestCase):
    def test_a_long_output_is_cut_to_its_end(self) -> None:
        text = "\n".join(str(number) for number in range(200))
        self.assertEqual(shell.tail(text, 200), text)
        lines = shell.tail(text, 10).splitlines()
        self.assertEqual(lines[1:], [str(number) for number in range(190, 200)])
        self.assertIn("190 earlier lines", lines[0])
