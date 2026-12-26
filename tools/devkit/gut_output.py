"""What GUT prints of a run: how many tests passed, which did not, and why."""

from __future__ import annotations

import dataclasses
import itertools
import re

from . import godot, shell

# How much of a failed run is shown: so many tests, of each its first asserts, of each of those and
# of a script error the first lines, and of a line its first letters (an assert on a long text
# prints all of it). The whole output is in the run's log.
TESTS_SHOWN = 60
ASSERTS_SHOWN = 3
ERRORS_SHOWN = 10
LINES_SHOWN = 6
LETTERS_SHOWN = 300

# The lines GUT's summary lies between, and how the ones in it begin: a script, a test of it, what
# is said of the test, and what is said of a script's before_all and after_all (not indented).
SUMMARY = "= Run Summary"
TOTALS = "Totals"
SCRIPT = re.compile(r"res://")
TEST = re.compile(r"res://|- |\[")
SAID = re.compile(r"\s*\[(Failed|Risky|Pending)\]")
UNASSERTED = re.compile(r"\s*\[(Risky|Pending)\]")
ERROR = re.compile(f".*({'|'.join(godot.SCRIPT_ERRORS)})")


@dataclasses.dataclass(frozen=True)
class Told:
    """A test that did not pass, as the summary tells of it."""

    # "<script>::<test>", or the script alone for its before_all and after_all.
    name: str
    # Each thing said of it, in lines: a failed assert, that it is pending or asserted nothing.
    said: list[list[str]]


def passing_tests(code: int, output: str) -> int:
    """How many tests one Godot's GUT [output] reports passing; raise StepFailed, with which did
    not and why, unless every test passed and asserted something."""
    told = not_passing(output)
    errors = script_errors(output)
    if code != 0 or errors:
        # Without a summary GUT did not get to its end, so its last lines are the best there is.
        shown = failures(told, errors) if told or errors else shell.tail(output, 400)
        raise shell.StepFailed(f"tests failed (exit {code})\n{shown}")
    unasserted = [test.name for test in told if any(UNASSERTED.match(said[0]) for said in test.said)]
    if unasserted:
        raise shell.StepFailed(
            "these tests asserted nothing (GUT's risky) or are pending: give each an assert that"
            " always runs, or delete it\n" + "\n".join(unasserted)
        )
    passing = re.search(r"^\s*Passing(?: Tests)?\s+(\d+)", output, re.MULTILINE)
    if not passing or int(passing[1]) == 0:
        raise shell.StepFailed(f"no passing tests were reported\n{shell.tail(output, 400)}")
    return int(passing[1])


def not_passing(output: str) -> list[Told]:
    """The tests [output]'s summary tells of: it names each that did not pass."""
    lines = lines_of(output)
    if SUMMARY not in lines:
        return []
    summary = lines[lines.index(SUMMARY) + 1 :]
    if TOTALS in summary:
        summary = summary[: summary.index(TOTALS)]
    told: list[Told] = []
    script = ""
    for test in groups(summary, TEST):
        if SCRIPT.match(test[0]):
            script = test[0]
        said = groups(test, SAID)
        if said:
            name = f"{script}::{test[0][2:]}" if test[0].startswith("- ") else script
            told.append(Told(name, said))
    return told


def script_errors(output: str) -> list[list[str]]:
    """Each script error in [output] with where it was (the indented lines after it), once however
    often it was printed."""
    found: dict[tuple[str, ...], None] = {}
    for error, *after in groups(lines_of(output), ERROR):
        where = itertools.takewhile(lambda line: line.startswith(" ") and not SAID.match(line), after)
        found[tuple(cut([error, *where]))] = None
    return [list(error) for error in found]


def failures(told: list[Told], errors: list[list[str]]) -> str:
    """The tests that did not pass, each with the first things said of it, then the errors."""
    shown: list[str] = []
    for test in told[:TESTS_SHOWN]:
        shown.append(test.name)
        for said in test.said[:ASSERTS_SHOWN]:
            shown += cut(said)
        shown += more(test.said, ASSERTS_SHOWN, "    and {} more")
    shown += more(told, TESTS_SHOWN, "and {} more tests")
    for error in errors[:ERRORS_SHOWN]:
        shown += error
    return "\n".join(shown + more(errors, ERRORS_SHOWN, "and {} more script errors"))


def more(every: list, shown: int, words: str) -> list[str]:
    """How many of [every] are past the first [shown], in [words]; no line for none."""
    return [words.format(len(every) - shown)] if len(every) > shown else []


def lines_of(output: str) -> list[str]:
    """[output]'s lines without their colours."""
    return re.sub(r"\x1b\[[0-9;]*m", "", output).splitlines()


def groups(lines: list[str], begins: re.Pattern[str]) -> list[list[str]]:
    """[lines] in groups, each from a line that [begins] matches to the one before the next; what
    comes before the first is left out."""
    found: list[list[str]] = []
    for line in lines:
        if begins.match(line):
            found.append([line])
        elif found:
            found[-1].append(line)
    return found


def cut(lines: list[str]) -> list[str]:
    """The first of [lines], and the start of each."""
    return [line[:LETTERS_SHOWN].rstrip() for line in lines[:LINES_SHOWN] if line.strip()]
