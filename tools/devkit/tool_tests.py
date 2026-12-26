"""The tools' own tests, in Python: those that need no Godot, side by side, and those that run it.

Each module is run by a Python of its own, from tools/ as any other (`python -m unittest
tests.test_rules`).
"""

from __future__ import annotations

import argparse
import functools
import re
import sys
import time
from pathlib import Path

from . import godot, shares, shell

TOOLS = "tools"
# The packages of tests under it: those that need no Godot, and those that start it.
TESTS = "tests"
RUNS = "tests.runs"
# How long each module of RUNS takes, so its shards come out even.
RUN_TIMES_FILE = "tools/tests/runs/times.json"
RUN_TIMES = shares.Times(shell.ROOT / RUN_TIMES_FILE)

# The longest one module of TESTS may take, and all those of RUNS between them: of one shard, less
# than its CI job's 25 minutes, so the run still says where the time went.
MODULE_SECONDS = 300
RUNS_SECONDS = 2500
RUNS_SHARD_SECONDS = 1200


def python() -> str:
    return sys.executable or "python"


def modules(package: str) -> list[str]:
    """Each module of tests in [package], not in the packages under it."""
    folder = shell.ROOT / TOOLS / Path(*package.split("."))
    return sorted(f"{package}.{path.stem}" for path in folder.glob("test_*.py"))


def tests_in(module: str, timeout: float, env: dict[str, str] | None = None) -> int:
    """Run the tests of [module] with [env] set, and return how many there were."""
    told = {"PYTHONPATH": str(shell.ROOT / TOOLS), **(env or {})}
    code, output = shell.run([python(), "-m", "unittest", module], timeout, told)
    if code != 0:
        raise shell.StepFailed(f"exit {code}\n{shell.tail(output)}")
    ran = re.search(r"^Ran (\d+) tests?", output, re.MULTILINE)
    return int(ran[1]) if ran else 0


def step() -> str:
    """The `tools` step: the modules of TESTS, side by side."""
    # GODOT is Python here, which exits with an error on Godot's arguments: a test that starts
    # Godot belongs in RUNS, and one left here fails instead.
    env = {"GODOT": python()}
    found = modules(TESTS)
    works = [functools.partial(tests_in, module, MODULE_SECONDS, env) for module in found]
    ends = shell.at_once(works, shares.cores())
    failures = [f"{m}: {end}" for m, end in zip(found, ends) if isinstance(end, shell.StepFailed)]
    if failures:
        raise shell.StepFailed("\n\n".join(failures))
    return f"{sum(end for end in ends if isinstance(end, int))} tests in {len(found)} modules"


def step_runs() -> str:
    """The `runs` step: every module of RUNS."""
    return run()


def run(
    only: str | None = None, shard: shares.Shard | None = None, record_times: bool = False
) -> str:
    """Run the modules of RUNS whose name holds [only], or those of [shard], and print what each
    took; return a line that tells it.

    One runs after another, so its seconds are all it cost: the long ones fill the machine by
    themselves. One that fails does not stop the rest.
    """
    every = modules(RUNS)
    chosen = RUN_TIMES.split(every, shard[1])[shard[0] - 1] if shard else every
    chosen = [module for module in chosen if not only or only in module]
    if not chosen:
        raise shell.StepFailed(f"no module to run: there are {', '.join(every)}")
    godot.ensure_imported()
    seconds: dict[str, float] = {}
    failures: list[str] = []
    ran = 0
    deadline = time.monotonic() + (RUNS_SHARD_SECONDS if shard else RUNS_SECONDS)
    for module in chosen:
        started = time.monotonic()
        try:
            ran += tests_in(module, max(1.0, deadline - started))
        except shell.StepFailed as failure:
            failures.append(f"{module}: {failure}")
        seconds[module] = time.monotonic() - started
    print(times_table(seconds))
    if failures:
        raise shell.StepFailed("\n\n".join(failures))
    if record_times:
        RUN_TIMES.write(seconds)
    which = f", shard {shard[0]}/{shard[1]}" if shard else ""
    return f"{ran} tests in {len(chosen)} of {len(every)} modules{which}"


def times_table(seconds: dict[str, float]) -> str:
    """Each module's [seconds], slowest first, then their sum."""
    slowest = sorted(seconds.items(), key=lambda item: (-item[1], item[0]))
    rows = [f"{taken:8.1f}  {module}" for module, taken in slowest]
    total = f"{sum(seconds.values()):8.1f}  in all, {len(seconds)} modules"
    return "\n".join(["tool test modules (seconds, class set-up included)", *rows, total])


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `runs` command."""
    runs = commands.add_parser("runs", help="run the tools' tests that start Godot")
    runs.add_argument("--only", metavar="NAME", help="only the modules whose name contains this")
    runs.add_argument(
        "--shard",
        type=shares.parse_shard,
        metavar="I/N",
        help="only the I-th of N parts of the modules",
    )
    runs.add_argument(
        "--record-times",
        action="store_true",
        help=f"every module, then write each one's seconds into {RUN_TIMES_FILE}",
    )
    runs.set_defaults(handler=command)


def command(args: argparse.Namespace) -> None:
    if args.record_times and (args.only or args.shard):
        raise shell.StepFailed("--record-times writes what ran and nothing else: use it on every module")
    print(f"[tree] {shell.tree_state()}")
    try:
        print(f"[runs] ok ({run(args.only, args.shard, args.record_times)})")
    except shell.StepFailed as failure:
        raise shell.StepFailed(f"[runs] FAIL\n{failure}") from failure
