"""`perf`: the main scene played headless, and where each frame's script time went."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from . import godot, shell

# How long a run may go past its --seconds: Godot's start, the import check and the report.
SPARE_SECONDS = 180
EXIT_LEAK = "resources still in use at exit"


def perf_args(args: argparse.Namespace) -> list[str]:
    """What Godot is told for a perf run."""
    options = [f"--{name}={getattr(args, name)}" for name in ("seconds", "slow", "seed", "level")]
    if args.save:
        options.append(f"--save={Path(args.save).resolve().as_posix()}")
    return ["-s", "res://tools/godot/perf.gd", "--", *options]


def without_exit_leak(output: str) -> tuple[str, list[str]]:
    """A Godot run's output without the engine's count of resources it had not let go of as it
    quit, and those lines. On Linux a perf run now and then ends with one, after the measure
    is printed: it says nothing about a frame's cost, and the `boot` step holds the game itself
    to a clean exit."""
    lines = output.splitlines()
    leaks = [line.strip() for line in lines if EXIT_LEAK in line]
    return "\n".join(line for line in lines if EXIT_LEAK not in line), leaks


def table(summary: dict, top: int) -> str:
    """The [top] largest parts of a perf summary, by their average a frame, as lines a person
    reads: a heading (with the blows and heals numbered and those shown in no number, when the
    run counted them), then one row a part."""
    parts = sorted(summary["parts"].items(), key=lambda item: -item[1]["avg_ms"])[:top]
    width = max([len("part"), *(len(name) for name, _ in parts)])
    lines = [
        f"{summary['frames']} frames, script {summary['script_ms']:.3f} ms a frame"
        f" (worst {summary['worst_script_ms']:.2f} ms){numbers_line(summary)}",
        f"{'part':<{width}}  {'avg ms':>8}  {'worst ms':>8}  {'calls':>6}",
    ]
    for name, row in parts:
        calls = f"{row['calls']:.2f}" if "calls" in row else ""
        lines.append(
            f"{name:<{width}}  {row['avg_ms']:>8.3f}  {row['worst_ms']:>8.2f}  {calls:>6}"
        )
    return "\n".join(lines)


def numbers_line(summary: dict) -> str:
    """The end of the table's heading that says how many blows and heals the run asked to be
    numbered and the share of them shown in no number, or nothing when the run did not count."""
    numbers = summary.get("numbers")
    if not numbers:
        return ""
    asked, lost = numbers["asked"], numbers["lost"]
    share = 100.0 * lost / asked if asked else 0.0
    return f", numbers {asked} asked, {lost} lost ({share:.1f}%)"


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `perf` command."""
    perf = commands.add_parser(
        "perf", help="play the game headless and print where each frame's script time goes"
    )
    perf.add_argument("--save", help="a save file to start from (read, never written)")
    perf.add_argument("--seed", type=int, default=7, help="a new game's seed (without --save)")
    perf.add_argument(
        "--level", type=int, default=60, help="a new game's party level, every node taken"
    )
    perf.add_argument("--seconds", type=float, default=60.0, help="real time to play")
    perf.add_argument(
        "--slow", type=float, default=8.0, help="list frames whose script time is over this (ms)"
    )
    perf.add_argument(
        "--top", type=int, metavar="N", help="print the N largest parts as a table, not JSON"
    )
    perf.set_defaults(handler=command)


def command(args: argparse.Namespace) -> None:
    godot.ensure_imported()
    code, output = godot.headless(perf_args(args), args.seconds + SPARE_SECONDS)
    output, leaks = without_exit_leak(output)
    said = [f"at exit: {leak}" for leak in leaks]
    godot.require_clean(code, output, "perf")
    lines = godot.said(output, "[perf] ")
    if lines[-1].startswith("FAIL"):
        raise shell.StepFailed(f"the run printed no measure\n{shell.tail(output)}")
    said += [line for line in lines if line.startswith("stale:")]
    for line in said:
        print(f"[perf] {line}", file=sys.stderr)
    summary = json.loads(lines[-1])
    print(table(summary, args.top) if args.top else json.dumps(summary))
