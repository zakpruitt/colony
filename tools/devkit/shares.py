"""Sharing work out: over the parts a machine runs at once, and over the jobs CI runs side by side."""

from __future__ import annotations

import argparse
import ctypes
import dataclasses
import json
import os
import re
import statistics
from pathlib import Path

# The most Godot processes a run starts unasked: a machine other lanes share has cores left.
MOST_JOBS = 8
# What one Godot running a part of the GUT tests is reckoned to need, so a machine short of memory
# (other lanes run theirs on it too) starts few unasked. Of eight, the largest reaches 1.6 GB by
# its end.
JOB_MEMORY_BYTES = 3 * 1024**3 // 2

# One part of a number of them: (2, 4) is the second of four.
Shard = tuple[int, int]


@dataclasses.dataclass(frozen=True)
class Times:
    """A file of how many seconds each thing takes, by name, to share them out evenly by."""

    path: Path

    def read(self) -> dict[str, float]:
        return json.loads(self.path.read_text(encoding="utf-8"))

    def write(self, seconds: dict[str, float]) -> None:
        """Write [seconds] by name, to a tenth and never 0: what they hold and no more."""
        listed = {name: max(0.1, round(seconds[name], 1)) for name in sorted(seconds)}
        text = json.dumps(listed, indent=1) + "\n"
        self.path.write_text(text, encoding="utf-8", newline="\n")

    def split(self, names: list[str], count: int) -> list[list[str]]:
        """[names] in [count] parts that take about the same time."""
        return split_evenly(names, self.read(), count)


def split_evenly(names: list[str], seconds: dict[str, float], count: int) -> list[list[str]]:
    """[names] in [count] parts of about the same time, the same whatever order they come in.

    The slowest go first, each to the part with the least time so far (the lower part on a tie), by
    [seconds]; a name it does not list counts as the middle one of those it lists.
    """
    usual = statistics.median_low(seconds.values()) if seconds else 1.0
    parts: list[list[str]] = [[] for _ in range(count)]
    loads = [0.0] * count
    for name in sorted(names, key=lambda n: (-seconds.get(n, usual), n)):
        lightest = loads.index(min(loads))
        parts[lightest].append(name)
        loads[lightest] += seconds.get(name, usual)
    return [sorted(part) for part in parts]


def parse_shard(text: str) -> Shard:
    """`I/N` as (I, N), refusing anything but 1 <= I <= N."""
    match = re.fullmatch(r"(\d+)/(\d+)", text.strip())
    if not match or not 1 <= int(match[1]) <= int(match[2]):
        raise argparse.ArgumentTypeError(f"a shard is I/N with 1 <= I <= N, not {text!r}")
    return int(match[1]), int(match[2])


def parse_jobs(text: str) -> int:
    """`N` as a count of processes, refusing anything under 1."""
    if not re.fullmatch(r"\d+", text.strip()) or int(text) < 1:
        raise argparse.ArgumentTypeError(f"--jobs is a count of processes, 1 or more, not {text!r}")
    return int(text)


def cores() -> int:
    return os.cpu_count() or 1


def default_jobs(cores: int, free_bytes: int | None) -> int:
    """How many Godot processes a run starts when --jobs does not say, on a machine of [cores] with
    [free_bytes] of memory free (None: unknown): one for every two cores (each Godot keeps threads
    of its own busy), no more than the memory holds, MOST_JOBS at most and one at least."""
    jobs = min(MOST_JOBS, cores // 2)
    if free_bytes is not None:
        jobs = min(jobs, free_bytes // JOB_MEMORY_BYTES)
    return max(1, jobs)


def machine_jobs() -> int:
    """default_jobs() for this machine, as it is now."""
    return default_jobs(cores(), free_memory_bytes())


def free_memory_bytes() -> int | None:
    """The memory free for new processes, or None where this cannot tell."""
    if os.name == "nt":

        class MemoryStatus(ctypes.Structure):
            _fields_ = [("length", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [
                (name, ctypes.c_ulonglong)
                for name in ("total", "free", "page", "free_page", "virtual", "free_virtual", "x")
            ]

        status = MemoryStatus()
        status.length = ctypes.sizeof(status)
        if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
            return int(status.free)
        return None
    try:
        text = Path("/proc/meminfo").read_text(encoding="utf-8")
    except OSError:
        return None
    found = re.search(r"^MemAvailable:\s+(\d+) kB", text, re.MULTILINE)
    return int(found[1]) * 1024 if found else None
