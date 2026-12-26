"""`check`: the steps in their order, each a function that returns a line of what it did or raises
StepFailed."""

from __future__ import annotations

import argparse
import time
from typing import Callable

from . import formatting, game_steps, gut, harness, shell, tool_tests

STEPS: dict[str, Callable[[], str]] = {
    "format": formatting.step,
    "boundary": harness.step_boundary,
    "harness": harness.step,
    "art": game_steps.step_art,
    "tools": tool_tests.step,
    "compile": game_steps.step_compile,
    "runs": tool_tests.step_runs,
    "tests": gut.step,
    "data": game_steps.step_data,
    "boot": game_steps.step_boot,
}


def check(names: list[str]) -> None:
    """Run the steps [names] in order until one fails, telling each."""
    print(f"[tree] {shell.tree_state()}")
    for name in names:
        started = time.monotonic()
        try:
            done = STEPS[name]()
        except shell.StepFailed as failure:
            told = f"[{name}] FAIL\n{failure}\n\ncheck: FAIL at `{name}`"
            raise shell.StepFailed(told) from failure
        print(f"[{name}] ok ({done}, {time.monotonic() - started:.1f}s)")
    print("\ncheck: PASS")


def step_names(text: str) -> list[str]:
    """The steps named in a comma-separated list, refusing any there is not."""
    names = [name.strip() for name in text.split(",") if name.strip()]
    unknown = [name for name in names if name not in STEPS]
    if unknown:
        raise argparse.ArgumentTypeError(
            f"unknown step(s): {', '.join(unknown)}; steps are {', '.join(STEPS)}"
        )
    return names


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `check` command."""
    listed = ", ".join(STEPS)
    parser = commands.add_parser("check", help="run every step, in order (what CI runs)")
    parser.add_argument(
        "--only", type=step_names, metavar="STEPS", help=f"these alone, comma-separated: {listed}"
    )
    parser.add_argument(
        "--skip", type=step_names, metavar="STEPS", default=[], help="every step but these"
    )
    parser.set_defaults(handler=command)


def command(args: argparse.Namespace) -> None:
    check([name for name in args.only or STEPS if name not in args.skip])
