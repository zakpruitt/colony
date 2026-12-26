"""Running commands: each from the project's root, with a timeout and a limit on its output."""

from __future__ import annotations

import concurrent.futures
import os
import subprocess
import tempfile
import threading
import time
from pathlib import Path
from typing import Callable, TypeVar

ROOT = Path(__file__).resolve().parents[2]

# A run that prints more than this is stopped (a test that errors every frame never ends by
# itself), and a stopped run reports only this much of its end.
MAX_OUTPUT_BYTES = 64 * 1024 * 1024
TAIL_BYTES = 20_000

# Set to stop every command this process is running: each run() sees it and stops its own.
STOP_RUNS = threading.Event()
# How a command stopped that way says so.
STOPPED = "stopped with the run it was part of"

Result = TypeVar("Result")


class StepFailed(Exception):
    """A step or a command did not do its work; the message says why."""


def run(
    command: list[str],
    timeout: float,
    env: dict[str, str] | None = None,
    max_bytes: int = MAX_OUTPUT_BYTES,
) -> tuple[int, str]:
    """Run [command] with [env] set over this process's environment; return its exit code and its
    output. Raise StepFailed, with the end of the output, if it is still running after [timeout]
    seconds or prints more than [max_bytes].

    The output goes to disk: a test that printed an error every frame once wrote gigabytes into
    this process's memory and starved everything else on the machine.
    """
    with tempfile.TemporaryFile() as sink:
        process = subprocess.Popen(
            command,
            cwd=ROOT,
            stdout=sink,
            stderr=subprocess.STDOUT,
            env={**os.environ, **env} if env else None,
        )
        deadline = time.monotonic() + timeout
        problem = ""
        try:
            while not problem and not ended_within(process, 0.2):
                if os.fstat(sink.fileno()).st_size > max_bytes:
                    problem = f"stopped: more than {max_bytes // (1024 * 1024)} MB of output"
                elif time.monotonic() > deadline:
                    problem = f"timed out after {timeout:.0f}s"
                elif STOP_RUNS.is_set():
                    problem = STOPPED
        finally:
            # Also on Ctrl-C or any error here: the command is never left running.
            if process.poll() is None:
                stop_tree(process)
        size = os.fstat(sink.fileno()).st_size
        sink.seek(max(0, size - TAIL_BYTES) if problem else 0)
        output = sink.read().decode("utf-8", errors="replace").replace("\r\n", "\n")
    if problem:
        raise StepFailed(f"{problem}\n{output}")
    return process.returncode, output


def ended_within(process: subprocess.Popen, seconds: float) -> bool:
    """Wait for [process] to end, [seconds] at most; whether it has."""
    try:
        process.wait(timeout=seconds)
    except subprocess.TimeoutExpired:
        return False
    return True


def stop_tree(process: subprocess.Popen) -> None:
    """Stop this one process and the children it started (Godot's console build starts another)."""
    if os.name == "nt":
        subprocess.run(
            ["taskkill", "/PID", str(process.pid), "/T", "/F"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
    else:
        process.kill()
    if not ended_within(process, 10):
        process.kill()


def at_once(
    works: list[Callable[[], Result]], workers: int, stop_on_failure: bool = False
) -> list[Result | StepFailed]:
    """Do [works], [workers] at a time; return what each returned, or the StepFailed it raised, in
    their order.

    Ctrl-C, or any other error in one of them, stops the commands the rest are running before it is
    raised, and so does a StepFailed with [stop_on_failure]. A work that was stopped, or whose turn
    had not come, failed with STOPPED.
    """

    def do(work: Callable[[], Result]) -> Result:
        if STOP_RUNS.is_set():
            raise StepFailed(STOPPED)
        try:
            return work()
        except BaseException as error:
            if stop_on_failure or not isinstance(error, StepFailed):
                STOP_RUNS.set()
            raise

    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, workers)) as pool:
        futures = [pool.submit(do, work) for work in works]
        try:
            # A wait with no end cannot be interrupted on Windows.
            while concurrent.futures.wait(futures, timeout=1.0).not_done:
                pass
        except BaseException:
            STOP_RUNS.set()
            raise
        finally:
            concurrent.futures.wait(futures)
            STOP_RUNS.clear()
    results: list[Result | StepFailed] = []
    for future in futures:
        try:
            results.append(future.result())
        except StepFailed as failure:
            results.append(failure)
    return results


def git(root: Path, *args: str) -> tuple[int, str]:
    """Run git on the repository at [root]."""
    return run(["git", "-C", str(root), *args], timeout=60)


def tree_state() -> str:
    """The commit a run is on and whether the tree differs from it, for the run's first line."""
    code, head = git(ROOT, "rev-parse", "--short", "HEAD")
    if code != 0:
        return "not in a git repository"
    code, status = git(ROOT, "status", "--porcelain")
    changed = "with uncommitted changes" if code != 0 or status.strip() else "clean"
    return f"on {head.strip()}, {changed}"


def tail(output: str, limit: int = 150) -> str:
    """The end of a long output, so a failure never floods the terminal."""
    lines = output.splitlines()
    if len(lines) <= limit:
        return output
    return f"... ({len(lines) - limit} earlier lines not shown)\n" + "\n".join(lines[-limit:])
