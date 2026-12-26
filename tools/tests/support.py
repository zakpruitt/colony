"""What several of the test modules stand on."""

from __future__ import annotations

import contextlib
import io
import os
import subprocess
import tempfile
import threading
import unittest
from pathlib import Path
from typing import Iterator
from unittest import mock

import dev
from devkit import godot, gut

# A test script and a base, as the smallest there can be.
BASE = "class_name ColonyTest\nextends GutTest\n"
A_TEST = "extends ColonyTest\n\n\nfunc test_one() -> void:\n\tassert_true(true)\n"


def command(*arguments: str) -> tuple[int, str]:
    """Run a dev.py command in this process; return its exit code and what it printed."""
    printed = io.StringIO()
    with contextlib.redirect_stdout(printed), contextlib.redirect_stderr(printed):
        try:
            code = dev.main(list(arguments))
        except SystemExit as stopped:
            code = int(stopped.code or 0)
    return code, printed.getvalue()


def png_size(path: Path) -> tuple[int, int]:
    """A PNG's width and height, from its header."""
    header = path.read_bytes()[:24]
    if header[12:16] != b"IHDR":
        raise AssertionError(f"{path} is no PNG")
    return int.from_bytes(header[16:20], "big"), int.from_bytes(header[20:24], "big")


class TempFolder(unittest.TestCase):
    """A test with a folder of its own, `root`, deleted after it."""

    def setUp(self) -> None:
        super().setUp()
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)

    def write(self, path: str, text: str = "") -> Path:
        target = self.root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8", newline="\n")
        return target


class TempRepo(TempFolder):
    """A test whose folder is a git repository."""

    def setUp(self) -> None:
        super().setUp()
        self.git("init", "-q")
        self.git("config", "core.autocrlf", "false")

    def git(self, *args: str) -> str:
        done = subprocess.run(
            ["git", "-C", str(self.root), "-c", "user.name=t", "-c", "user.email=t@t", *args],
            capture_output=True,
            text=True,
            check=True,
        )
        return done.stdout.strip()

    def track(self, path: str, text: str, uid: bool = True) -> None:
        """Write and track a file, a script with its .uid unless [uid] is false."""
        self.write(path, text)
        added = [path]
        if path.endswith(".gd") and uid:
            self.write(f"{path}.uid", "uid://made_up\n")
            added.append(f"{path}.uid")
        self.git("add", *added)

    def commit(self, message: str) -> str:
        """Commit what is tracked; return the commit's short name."""
        self.git("commit", "-q", "--allow-empty", "-m", message)
        return self.git("rev-parse", "--short", "HEAD")


class FakeGodot:
    """Stands in for godot.headless: records each run and what GUT would say of it, failing one
    that is given the script [failing]."""

    def __init__(self, failing: str = "") -> None:
        self.calls: list[list[str]] = []
        self.failing = failing
        self._lock = threading.Lock()

    def __call__(self, args: list[str], timeout: float) -> tuple[int, str]:
        with self._lock:
            self.calls.append(list(args))
        scripts = self.scripts(args)
        for arg in args:
            if arg.startswith("-gjunit_xml_file="):
                self._write_times(Path(arg.partition("=")[2]), scripts)
        if self.failing and self.failing in scripts:
            return 1, f"res://{self.failing}\n* test_it\n[Failed]: it broke\nFailing Tests 1\n"
        return 0, f"[compile] 3 scripts\n[data] 3 resources\nPassing Tests {max(1, len(scripts))}\n"

    @staticmethod
    def _write_times(path: Path, scripts: list[str]) -> None:
        """What GUT writes for one test of the first of [scripts] that took two seconds."""
        script = scripts[0] if scripts else "tests/unit/test_whole.gd"
        case = f'<testcase name="test_it" assertions="1" status="pass" classname="{script}"'
        path.write_text(f'{case} time="2.0" >\n</testcase>\n', encoding="utf-8")

    @staticmethod
    def scripts(args: list[str]) -> list[str]:
        """The test scripts a run was given by name."""
        listed = [arg.partition("=")[2] for arg in args if arg.startswith("-gtest=")]
        return [name.removeprefix("res://") for name in listed[0].split(",")] if listed else []

    def every_script(self) -> list[str]:
        """The scripts of all the runs, sorted."""
        return sorted(script for call in self.calls for script in self.scripts(call))

    def imports(self) -> int:
        """How many of the runs imported the project."""
        return sum("--import" in call for call in self.calls)


@contextlib.contextmanager
def fake_godot(failing: str = "", imported: bool = True) -> Iterator[FakeGodot]:
    """A FakeGodot in Godot's place, the project [imported] already or not."""
    fake = FakeGodot(failing)
    with (
        tempfile.TemporaryDirectory() as logs,
        mock.patch.dict(os.environ),
        mock.patch.object(godot, "headless", fake),
        mock.patch.object(gut, "LOGS", Path(logs)),
    ):
        os.environ.pop(godot.IMPORTED, None)
        if imported:
            os.environ[godot.IMPORTED] = "1"
        yield fake
