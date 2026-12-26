"""gdformat and gdlint over every script that is ours."""

from __future__ import annotations

import argparse
import functools
import shutil
import subprocess
import tempfile
from pathlib import Path

from . import shares, shell

# Pinned so a formatter release cannot change what "formatted" means.
GDTOOLKIT = "gdtoolkit==4.5.0"
# The longest command its tools are given. Windows stops at 32,767 characters, and a launcher
# such as uvx starts a longer one than it was given.
COMMAND_CHARS = 16_000
# The longest one batch may take, uvx fetching the tools first.
BATCH_SECONDS = 300

# Folders whose .gd files are ours to format and lint (never addons/).
SOURCE_FOLDERS = ("sim", "game", "data", "tests", "tools")


def source_files() -> list[str]:
    """Every script of SOURCE_FOLDERS, as a path from the root."""
    found = (path for folder in SOURCE_FOLDERS for path in (shell.ROOT / folder).rglob("*.gd"))
    return sorted(path.relative_to(shell.ROOT).as_posix() for path in found)


def gdtool(tool: str, options: list[str], files: list[str]) -> tuple[int, str]:
    """Run gdformat or gdlint on [files]: from PATH if installed, else through uvx.

    The files go in batches run side by side. Every batch is run; return the first exit code that
    is not 0 (0 if all are) and the output of each batch that failed, or of every one if none did.
    """
    if shutil.which(tool):
        command = [tool, *options]
    elif shutil.which("uvx"):
        command = ["uvx", "--from", GDTOOLKIT, tool, *options]
    else:
        raise shell.StepFailed(f"{tool} not found: `pip install {GDTOOLKIT}` or install uv")
    _run_alone(command)
    parts = batches(command, files, shares.cores())
    works = [functools.partial(shell.run, [*command, *part], BATCH_SECONDS) for part in parts]
    code, outputs, complaints = 0, [], []
    for end in shell.at_once(works, shares.cores()):
        if isinstance(end, shell.StepFailed):
            raise end
        code = code or end[0]
        (complaints if end[0] else outputs).append(end[1].strip())
    return code, "\n".join(filter(None, complaints or outputs))


def _run_alone(command: list[str]) -> None:
    """Run [command] on a script of one line, before the batches.

    gdtoolkit looks for its cache folder and then makes it: on a machine that has none, of several
    started together all but one fail at that.
    """
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "one_line.gd"
        script.write_text("extends Node\n", encoding="utf-8")
        shell.run([*command, str(script)], BATCH_SECONDS)


def batches(command: list[str], files: list[str], count: int) -> list[list[str]]:
    """[files] in [count] batches of about the same length to read, or in as many more as keep
    [command] with a batch after it within COMMAND_CHARS."""
    sizes = {file: float((shell.ROOT / file).stat().st_size) for file in files}
    for number in range(max(1, min(count, len(files))), len(files) + 1):
        parts = shares.split_evenly(files, sizes, number)
        if all(len(subprocess.list2cmdline([*command, *part])) <= COMMAND_CHARS for part in parts):
            return parts
    return [[file] for file in files]


def step() -> str:
    """The `format` step: every script is as gdformat writes it, and gdlint finds nothing."""
    files = source_files()
    code, output = gdtool("gdformat", ["--check"], files)
    if code != 0:
        raise shell.StepFailed(f"gdformat: run `python tools/dev.py format`\n{output}")
    code, output = gdtool("gdlint", [], files)
    if code != 0:
        raise shell.StepFailed(f"gdlint\n{output}")
    return f"{len(files)} scripts"


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `format` command."""
    commands.add_parser("format", help="format scripts in place").set_defaults(handler=command)


def keep_lf(files: list[str]) -> None:
    """Give each of [files] the LF line ends the repository keeps: on Windows gdformat writes CRLF."""
    for file in files:
        held = (shell.ROOT / file).read_bytes()
        if b"\r\n" in held:
            (shell.ROOT / file).write_bytes(held.replace(b"\r\n", b"\n"))


def command(_args: argparse.Namespace) -> None:
    files = source_files()
    code, output = gdtool("gdformat", [], files)
    keep_lf(files)
    if code != 0:
        raise shell.StepFailed(output)
    print(output)
