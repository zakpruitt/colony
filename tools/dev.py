#!/usr/bin/env python3
"""Colony's one entry point for checks, tests and the tools around the game.

    python tools/dev.py --help              every command
    python tools/dev.py COMMAND --help      what one takes
    python tools/dev.py check               everything CI runs

What it is made of, and where a new command, step, rule or cap goes, is in tools/devkit/__init__.py.
Standard library only. Godot is found through the GODOT environment variable, else on PATH, and
every run of it has a timeout.
"""

from __future__ import annotations

import argparse
import sys

from devkit import (
    formatting,
    godot,
    gut,
    parties,
    perf,
    records,
    shell,
    shots,
    sim,
    steps,
    tool_tests,
)

# What adds each command, in the order --help lists them.
COMMANDS = (
    steps.add_to,
    gut.add_to,
    records.add_to,
    tool_tests.add_to,
    formatting.add_to,
    godot.add_to,
    shots.add_to,
    sim.add_to,
    parties.add_to,
    perf.add_to,
)


def build_parser() -> argparse.ArgumentParser:
    """The command line. Each command's `handler` does it, or raises StepFailed."""
    parser = argparse.ArgumentParser(description="Colony's checks, tests and tools.")
    commands = parser.add_subparsers(dest="command", required=True)
    for add_to in COMMANDS:
        add_to(commands)
    return parser


def main(arguments: list[str] | None = None) -> int:
    """Do the command [arguments] name (this process's own if None); 0 when it did its work."""
    # Godot's output can hold characters a Windows console cannot encode. A line at a time, so a log
    # tells how far a long run has come.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace", line_buffering=True)
    args = build_parser().parse_args(arguments)
    try:
        args.handler(args)
    except shell.StepFailed as failure:
        print(failure)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
