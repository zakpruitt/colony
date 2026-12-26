"""Running dev.py for real, for the modules beside this one."""

from __future__ import annotations

import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from typing import Callable, Iterable, TypeVar

from devkit import godot, shell

Job = TypeVar("Job")
End = TypeVar("End")

AREAS = ["mossy_hollow", "claypits", "old_crypt", "ember_deep"]
# A player who buys and spends, on the stages the game has. A real hour is 90 game minutes.
PLAYER = ("--winding", "--buy-upgrades", "--spend-talents")
HOUR = 90


def dev(*arguments: str, timeout: float = 900, **env: str) -> subprocess.CompletedProcess[str]:
    """`python tools/dev.py` with [arguments] and [env], once the project is imported."""
    godot.ensure_imported()
    return subprocess.run(
        [sys.executable, str(shell.ROOT / "tools" / "dev.py"), *arguments],
        cwd=shell.ROOT,
        env={**os.environ, **env},
        capture_output=True,
        encoding="utf-8",
        errors="replace",
        timeout=timeout,
        check=False,
    )


def sim(*options: str) -> dict:
    """The summary of a `sim` run with [options]: all that it prints, on one line."""
    done = dev("sim", *options)
    lines = done.stdout.strip().splitlines()
    if done.returncode != 0 or len(lines) != 1:
        raise AssertionError(f"sim {' '.join(options)}: exit {done.returncode}\n{done.stdout}")
    return json.loads(lines[0])


def refused(*options: str) -> str:
    """What `sim` says as it refuses to run with [options]."""
    done = dev("sim", "--minutes=0.1", *options)
    if done.returncode == 0:
        raise AssertionError(f"sim {' '.join(options)} was not refused")
    return done.stdout + done.stderr


def side_by_side(play: Callable[[Job], End], jobs: Iterable[Job], workers: int = 4) -> list[End]:
    """What [play] gives for each of [jobs], in their order, [workers] at a time."""
    godot.ensure_imported()
    with ThreadPoolExecutor(workers) as pool:
        return list(pool.map(play, jobs))


def mean(values: Iterable[float]) -> float:
    held = list(values)
    return sum(held) / len(held)
