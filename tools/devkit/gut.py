"""The GUT tests: which there are, running them in several Godots at once, and their seconds."""

from __future__ import annotations

import argparse
import dataclasses
import functools
import re
import tempfile
import time
from pathlib import Path

from . import godot, gut_output, shares, shell

# Where GUT finds the test scripts, as .gutconfig.json says (its dirs with subfolders, prefix,
# suffix): a part of the suite is listed by name, and must be of the scripts a whole run finds.
FOLDER = "tests"
PREFIX = "test_"
SUFFIX = ".gd"

# Every test script's seconds.
TIMES_FILE = "tests/test_times.json"
TIMES = shares.Times(shell.ROOT / TIMES_FILE)

# Where all that a failed part printed is kept: git ignores it.
LOGS = shell.ROOT / ".shots"

# The longest a part can be is the whole suite in one Godot (--jobs=1): 15 to 18 minutes on a quiet
# machine, and it has taken 30 beside another lane's.
PART_SECONDS = 2700
# A frame is a sixtieth of a second on every machine, and the next follows at once: without this a
# Godot with no window to draw sleeps 7 ms in each.
STEADY_FRAMES = ["--fixed-fps", "60"]
# How many rows each table of `test --times` shows.
TIMES_SHOWN = 30

# (script, test, seconds)
TestTime = tuple[str, str, float]


@dataclasses.dataclass(frozen=True)
class Part:
    """What one Godot runs of the suite: its scripts, and the name a failure of it goes by."""

    # None for every script there is, found by GUT from its config.
    scripts: list[str] | None
    name: str = ""


@dataclasses.dataclass(frozen=True)
class Passed:
    """A finished run in which every test passed."""

    # What ran and how many passed, for the step's line.
    summary: str
    # Each test's seconds, when the run was asked for times.
    times: list[TestTime]
    # From the first Godot's start to the last one's end.
    seconds: float


def scripts_under(root: Path = shell.ROOT) -> list[str]:
    """Every GUT test script, as a path relative to [root], found as .gutconfig.json finds them."""
    found = (root / FOLDER).rglob(f"{PREFIX}*{SUFFIX}")
    return sorted(path.relative_to(root).as_posix() for path in found)


def parts_of(
    only: str | None,
    shard: shares.Shard | None,
    jobs: int | None,
    scripts: list[str] | None = None,
) -> list[Part]:
    """The suite, or the scripts whose name holds [only], or those of [shard] (both: those of
    [shard] that [only] names), or [scripts] themselves, in as many parts as run at once: [jobs],
    or this machine's number of them. A shard is one part unless [jobs] says otherwise, so it runs
    the same on every machine. None at all when other shards hold what [only] names."""
    every = scripts_under()
    named = bool(only or scripts)
    matching = scripts or [script for script in every if not only or only in Path(script).name]
    if not matching:
        raise shell.StepFailed(f"--only={only} matches no test script")
    if shard:
        index, count = shard
        held = TIMES.split(every, count)[index - 1]
        if not held:
            raise shell.StepFailed(f"shard {index}/{count} holds no script: there are {len(every)}")
        chosen = [script for script in held if script in matching]
        split = min(jobs or 1, len(chosen))
        if split < 2:
            return [Part(chosen)] if chosen else []
        parts = TIMES.split(chosen, split)
        return [Part(p, f"[shard {index}/{count}, process {i}/{split}] ") for i, p in enumerate(parts, 1)]
    split = min(jobs or shares.machine_jobs(), len(matching))
    if split < 2:
        return [Part(matching if named else None)]
    # With every script, a part is the shard of that number: say how to run it alone.
    alone = "" if named else " (alone: `test --shard={0}/{1}`)"
    parts = TIMES.split(matching, split)
    return [Part(p, f"[process {i}/{split}{alone.format(i, split)}] ") for i, p in enumerate(parts, 1)]


def run(
    only: str | None = None,
    shard: shares.Shard | None = None,
    jobs: int | None = None,
    times: bool = False,
    scripts: list[str] | None = None,
) -> Passed:
    """Run the GUT tests [parts_of] says, each part in a Godot of its own, all at the same time;
    raise StepFailed, with what each part that failed says under its name, unless all passed.

    A part whose tests fail lets the others finish. One that cannot (it ran out of time, flooded
    its output, or there is no Godot) stops them, and so does Ctrl-C.
    """
    parts = parts_of(only, shard, jobs, scripts)
    if not parts:
        assert shard is not None
        said = f"no script in shard {shard[0]}/{shard[1]} matches {only!r}; other shards hold them"
        return Passed(said, [], 0.0)
    godot.ensure_imported()
    with tempfile.TemporaryDirectory() as folder:
        started = time.monotonic()
        works = [
            functools.partial(
                godot.headless,
                gut_args(part, Path(folder) / f"{number}.xml" if times else None),
                PART_SECONDS,
            )
            for number, part in enumerate(parts)
        ]
        ends = shell.at_once(works, len(parts), stop_on_failure=True)
        seconds = time.monotonic() - started
        rows = [row for path in sorted(Path(folder).glob("*.xml")) for row in read_times(path)]
    passed = stopped = 0
    failures: list[str] = []
    for number, (part, end) in enumerate(zip(parts, ends), 1):
        if isinstance(end, shell.StepFailed):
            if str(end).startswith(shell.STOPPED):
                stopped += 1
            else:
                failures.append(f"{part.name}{end}")
            continue
        try:
            passed += gut_output.passing_tests(*end)
        except shell.StepFailed as failure:
            failures.append(f"{part.name}{failure}\nall it printed: {keep(number, end[1])}")
    if stopped:
        failures.append(f"{stopped} other process{'es were' if stopped > 1 else ' was'} stopped")
    if failures:
        raise shell.StepFailed("\n\n".join(failures))
    return Passed(f"{passed} passing{what_ran(parts, shard)}", rows, seconds)


def keep(number: int, output: str) -> Path:
    """Write all the [output] of a run's part [number] to its log; return the log's path."""
    log = LOGS / f"tests_{number}.log"
    log.parent.mkdir(exist_ok=True)
    log.write_text(output, encoding="utf-8", newline="\n")
    return log


def gut_args(part: Part, times_file: Path | None) -> list[str]:
    """What Godot is told to run [part], and to write its tests' seconds into [times_file]."""
    args = [*STEADY_FRAMES, "-s", "res://addons/gut/gut_cmdln.gd", "-gexit"]
    if part.scripts is not None:
        # Without the config file, whose folder would add every script back.
        listed = ",".join(f"res://{script}" for script in part.scripts)
        args += ["-gconfig=", "-glog=1", f"-gtest={listed}"]
    if times_file is not None:
        args.append(f"-gjunit_xml_file={times_file.as_posix()}")
    return args


def what_ran(parts: list[Part], shard: shares.Shard | None) -> str:
    """How a run of [parts] is told after its count: the shard, its scripts, the processes."""
    told = ""
    if shard:
        count = sum(len(part.scripts or []) for part in parts)
        told = f", shard {shard[0]}/{shard[1]}: {count} script{'' if count == 1 else 's'}"
    return told + (f", in {len(parts)} processes" if len(parts) > 1 else "")


def read_times(path: Path) -> list[TestTime]:
    """Each test's seconds from the JUnit file GUT wrote at [path], in its order.

    Read by its tags, not as XML: a failure's text may hold anything, and sits in CDATA.
    """
    plain = re.sub(r"<!\[CDATA\[.*?\]\]>", "", path.read_text(encoding="utf-8"), flags=re.DOTALL)
    case = r'<testcase name="([^"]*)"[^>]*? classname="([^"]*)" time="([^"]*)" >'
    return [(script, test, float(taken)) for test, script, taken in re.findall(case, plain)]


def script_seconds(rows: list[TestTime]) -> dict[str, float]:
    """Each script's seconds: the sum of its tests' in [rows]."""
    scripts: dict[str, float] = {}
    for script, _test, seconds in rows:
        scripts[script] = scripts.get(script, 0.0) + seconds
    return scripts


def times_table(rows: list[TestTime], wall_seconds: float) -> str:
    """The slowest TIMES_SHOWN scripts and tests of [rows] with their seconds, then the total.

    A script's seconds are those of its tests (GUT times each test with its before_each and
    after_each): loading it and its before_all are in the wall time only.
    """
    scripts = script_seconds(rows)
    slowest_scripts = sorted(scripts.items(), key=lambda item: (-item[1], item[0]))
    slowest_tests = sorted(rows, key=lambda row: (-row[2], row[0], row[1]))
    return "\n".join(
        [
            "slowest test scripts (seconds in their tests)",
            *(f"{taken:8.1f}  {script}" for script, taken in slowest_scripts[:TIMES_SHOWN]),
            "slowest tests",
            *(f"{taken:8.1f}  {script}::{name}" for script, name, taken in slowest_tests[:TIMES_SHOWN]),
            f"total: {len(rows)} tests in {len(scripts)} scripts,"
            f" {sum(scripts.values()):.1f}s in tests, {wall_seconds:.1f}s wall",
        ]
    )


def step() -> str:
    """The `tests` step: the whole suite."""
    return run().summary


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `test` command."""
    test = commands.add_parser("test", help="run the GUT tests")
    test.add_argument("--only", metavar="NAME", help="only the scripts whose name contains this")
    test.add_argument(
        "--shard",
        type=shares.parse_shard,
        metavar="I/N",
        help="only the I-th of N parts of the scripts (with --only: of those it names)",
    )
    test.add_argument(
        "--jobs",
        type=shares.parse_jobs,
        metavar="N",
        help="split the scripts over N Godot processes at once (left out: a number from the"
        " machine's cores and free memory, and one for a --shard)",
    )
    test.add_argument(
        "--times",
        action="store_true",
        help=f"then list the slowest {TIMES_SHOWN} scripts and tests with their seconds",
    )
    test.add_argument(
        "--record-times",
        action="store_true",
        help=f"the whole suite, then write each script's seconds into {TIMES_FILE}",
    )
    test.set_defaults(handler=command)


def command(args: argparse.Namespace) -> None:
    if args.record_times and (args.only or args.shard):
        raise shell.StepFailed("--record-times writes what ran and nothing else: use it on the whole suite")
    print(f"[tree] {shell.tree_state()}")
    try:
        done = run(args.only, args.shard, args.jobs, args.times or args.record_times)
    except shell.StepFailed as failure:
        raise shell.StepFailed(f"[tests] FAIL\n{failure}") from failure
    if args.times:
        print(times_table(done.times, done.seconds))
    if args.record_times:
        seconds = script_seconds(done.times)
        TIMES.write(seconds)
        print(f"{len(seconds)} scripts' seconds written to {TIMES_FILE}")
    print(f"[tests] ok ({done.summary}, {done.seconds:.1f}s)")
