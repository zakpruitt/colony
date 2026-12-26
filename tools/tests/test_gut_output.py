"""devkit/gut_output.py: what is made of what GUT prints."""

from __future__ import annotations

import unittest

from devkit import gut_output, shell

ESC = "\x1b"

# What a real run printed, shorter: one test that fails for every seed, one with a script error,
# one that asserts nothing, one that is pending, and an after_all that fails.
RUN = f"""res://tests/unit/test_seeds.gd
{ESC}[0m* test_every_seed
{ESC}[31m    [Failed]:  {ESC}[0m[0] expected to equal [-1]:  seed 0
      at line 6
* test_calls_nothing
SCRIPT ERROR: Cannot call method 'get_name' on a null value.
   at: test_calls_nothing (res://tests/unit/test_seeds.gd:12)
SCRIPT ERROR: Cannot call method 'get_name' on a null value.
   at: test_calls_nothing (res://tests/unit/test_seeds.gd:12)
* test_passes
{ESC}[1m1/5 passed.
"""
SEEDS = "".join(
    f"{ESC}[31m    [Failed]:  {ESC}[0m[{i}] expected to equal [-1]:  seed {i}\n          at line 6\n"
    for i in range(30)
)
FAILED = f"""
{ESC}[4m
res://tests/unit/test_seeds.gd
{ESC}[0m- test_every_seed
{SEEDS}- test_calls_nothing
{ESC}[31m    [Failed]:  {ESC}[0mUnexpected Errors:
    [1] <engine-2>Cannot call method 'get_name' on a null value.
          at line -1
"""
IDLE = f"""- test_asserts_nothing
{ESC}[33m    [Risky]:  {ESC}[0mDid not assert
- test_waits
{ESC}[33m    [Pending]:  {ESC}[0mnot yet
"""
AFTER = f"""{ESC}[4m
res://tests/unit/test_after.gd
{ESC}[31m[Failed]:  {ESC}[0mbefore_all/after_all assert failed
"""


def printed(*summary: str, run: str = "", passing: int = 2) -> str:
    """GUT's output: what it says as it goes, its [summary] and its totals."""
    return (
        f"{run}{ESC}[33m=====\n{ESC}[0m{ESC}[33m= Run Summary\n{ESC}[0m{ESC}[33m=====\n"
        + "".join(summary)
        + f"\nTotals\n------\nScripts               2\nPassing Tests         {passing}\n"
    )


class WhatGutPrints(unittest.TestCase):
    def refused(self, code: int, output: str) -> list[str]:
        """The lines a run is refused with."""
        with self.assertRaises(shell.StepFailed) as failed:
            gut_output.passing_tests(code, output)
        return str(failed.exception).splitlines()

    def test_a_clean_run_counts(self) -> None:
        self.assertEqual(gut_output.passing_tests(0, printed()), 2)

    def test_each_failed_test_is_named_with_its_first_asserts(self) -> None:
        told = self.refused(1, printed(FAILED, AFTER))
        self.assertEqual(
            [line for line in told if "::" in line or line.startswith("res://")],
            [
                "res://tests/unit/test_seeds.gd::test_every_seed",
                "res://tests/unit/test_seeds.gd::test_calls_nothing",
                "res://tests/unit/test_after.gd",
            ],
        )
        self.assertEqual(sum("seed " in line for line in told), 3)
        self.assertIn("    and 27 more", told)
        self.assertLess(len(told), 20)

    def test_a_script_error_fails_a_run_and_is_told_once(self) -> None:
        told = self.refused(0, printed(run=RUN))
        self.assertEqual(
            told[1:3],
            [
                "SCRIPT ERROR: Cannot call method 'get_name' on a null value.",
                "   at: test_calls_nothing (res://tests/unit/test_seeds.gd:12)",
            ],
        )
        self.assertEqual(sum("SCRIPT ERROR" in line for line in told), 1)
        self.assertIn("Parse Error", self.refused(0, printed(run="ERROR: x: Parse Error: y\n"))[1])

    def test_one_that_asserts_nothing_or_waits_fails_it_by_name(self) -> None:
        told = self.refused(0, printed("res://tests/unit/test_seeds.gd\n", IDLE))
        names = ["test_asserts_nothing", "test_waits"]
        self.assertEqual(told[1:], [f"res://tests/unit/test_seeds.gd::{name}" for name in names])

    def test_a_long_text_is_cut(self) -> None:
        said = "- test_words\n    [Failed]:  Expected '" + "word " * 500 + "\n    more" * 80 + "\n"
        told = self.refused(1, printed("res://tests/unit/test_seeds.gd\n", said))
        self.assertLess(len("\n".join(told)), 500)

    def test_a_run_that_never_got_to_its_end_shows_its_last_lines(self) -> None:
        told = self.refused(1, "a line\n" * 500 + "the crash\n")
        self.assertEqual(told[-1], "the crash")
        self.assertIn("no passing tests", self.refused(0, "nothing\n")[0])
        self.assertIn("no passing tests", self.refused(0, printed(passing=0))[0])
