"""devkit/shares.py: work shared out evenly, and how much of it a machine is given."""

from __future__ import annotations

import argparse
import json
import statistics
import unittest

from devkit import shares
from tests.support import TempFolder


class Splitting(unittest.TestCase):
    def test_the_slowest_goes_first_to_the_lightest(self) -> None:
        times = {"a": 9.0, "b": 5.0, "c": 4.0, "d": 3.0}
        self.assertEqual(shares.split_evenly(["d", "c", "b", "a"], times, 2), [["a", "d"], ["b", "c"]])

    def test_an_unlisted_name_counts_as_the_middle_one(self) -> None:
        # As 10, "new" follows b and leaves c the lighter tie; as 100 it would follow a, and as
        # less than 1 it would come last and join b's part.
        times = {"a": 100.0, "b": 10.0, "c": 1.0}
        parts = shares.split_evenly(["a", "b", "c", "new"], times, 3)
        self.assertEqual(parts, [["a"], ["b", "c"], ["new"]])

    def test_every_name_is_in_one_part_and_the_parts_are_even(self) -> None:
        names = [f"test_{number:02}" for number in range(40)]
        times = {name: float(number * number % 17) + 0.5 for number, name in enumerate(names)}
        times.pop("test_07")
        middle = statistics.median_low(times.values())
        for count in (1, 3, 4, 7):
            parts = shares.split_evenly(names, times, count)
            self.assertEqual(sorted(name for part in parts for name in part), names, count)
            self.assertEqual(parts, shares.split_evenly(names[::-1], times, count), "in any order")
            loads = [sum(times.get(name, middle) for name in part) for part in parts]
            self.assertLessEqual(max(loads), min(loads) + max(times.values()), f"{count}: {loads}")


class TimesFile(TempFolder):
    def test_it_writes_what_it_reads(self) -> None:
        path = self.write("times.json", '{"gone": 5.0}')
        times = shares.Times(path)
        times.write({"b": 200.25, "a": 0.01})
        written = json.loads(path.read_text(encoding="utf-8"))
        self.assertEqual(written, {"a": 0.1, "b": 200.2}, "to a tenth, never 0, and no more")
        self.assertEqual(list(written), ["a", "b"])
        self.assertEqual(times.read(), written)
        self.assertEqual(times.split(["a", "b"], 2), [["b"], ["a"]])


class Options(unittest.TestCase):
    def test_a_shard(self) -> None:
        self.assertEqual(shares.parse_shard("2/4"), (2, 4))
        for text in ("0/4", "5/4", "x", "1/0", "1"):
            with self.assertRaises(argparse.ArgumentTypeError, msg=text):
                shares.parse_shard(text)

    def test_jobs(self) -> None:
        self.assertEqual(shares.parse_jobs("3"), 3)
        for text in ("0", "-2", "x"):
            with self.assertRaises(argparse.ArgumentTypeError, msg=text):
                shares.parse_jobs(text)


class AMachine(unittest.TestCase):
    def test_the_jobs_come_from_cores_and_free_memory(self) -> None:
        gb = 1024**3
        for cores, free_gb, jobs, why in (
            (1, 64, 1, "one at least"),
            (4, 64, 2, "half the cores"),
            (8, 64, 4, "half the cores"),
            (64, 64, shares.MOST_JOBS, "and no more than the most"),
            (16, 6, 4, "1.5 GB a process"),
            (16, 0, 1, "never none"),
        ):
            self.assertEqual(shares.default_jobs(cores, free_gb * gb), jobs, why)
        self.assertEqual(shares.default_jobs(16, None), 8, "memory unknown")

    def test_this_machine_says_what_it_has(self) -> None:
        free = shares.free_memory_bytes()
        self.assertTrue(free is None or free > 0, free)
        self.assertGreaterEqual(shares.machine_jobs(), 1)
