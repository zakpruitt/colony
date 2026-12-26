"""The scripts of a tree as the rules read them: each read once, with its comments apart."""

from __future__ import annotations

import io
import re
import tokenize
from functools import cached_property
from pathlib import Path
from typing import Iterator

from . import shell

SCRIPT = ".gd"
RESOURCE = ".tres"
# Vendored, so held to no rule of ours.
VENDORED = "addons/"


class Tree:
    """The files git lists under a folder, by path from it: those tracked, and new ones it does
    not ignore, so a mistake is told before it is committed.

    A test makes one of its own from texts, with no folder: `Tree({"game/a.gd": "extends Node"})`.
    """

    def __init__(self, texts: dict[str, str], tracked: set[str] | None = None) -> None:
        self._texts = dict(texts)
        self.root: Path | None = None
        self.files: list[str] = sorted(texts)
        self.tracked: set[str] = set(texts) if tracked is None else tracked
        self._code: dict[str, str] = {}

    @classmethod
    def at(cls, root: Path) -> Tree:
        """The tree git keeps at [root]."""
        tracked = listed(root, "--cached")
        tree = cls({}, set(tracked))
        tree.root = root
        found = {*tracked, *listed(root, "--others", "--exclude-standard")}
        tree.files = sorted(path for path in found if (root / path).is_file())
        return tree

    def text(self, path: str) -> str:
        """The whole of the file at [path]."""
        if path not in self._texts:
            assert self.root is not None, f"{path} is not in this tree"
            self._texts[path] = (self.root / path).read_text(encoding="utf-8")
        return self._texts[path]

    def has(self, path: str) -> bool:
        return path in self._present

    @cached_property
    def _present(self) -> set[str]:
        return set(self.files)

    @cached_property
    def scripts(self) -> list[str]:
        """Every GDScript that is ours."""
        ours = (path for path in self.files if path.endswith(SCRIPT))
        return [path for path in ours if not path.startswith(VENDORED)]

    def scripts_under(self, *folders: str) -> list[str]:
        """The scripts whose path starts with one of [folders] (a script's own path is one)."""
        return [script for script in self.scripts if script.startswith(folders)]

    def content_under(self, *folders: str) -> list[str]:
        """The resources whose path starts with one of [folders]."""
        return [path for path in self.files if path.endswith(RESOURCE) and path.startswith(folders)]

    def code(self, script: str) -> str:
        """GDScript [script] without its comments, line for line as it is written."""
        if script not in self._code:
            lines = self.text(script).splitlines()
            kept = (line[: len(line) - len(gd_comment(line))] for line in lines)
            self._code[script] = "\n".join(kept)
        return self._code[script]

    @cached_property
    def _class_homes(self) -> dict[str, str]:
        """The script of each `class_name`."""
        homes: dict[str, str] = {}
        for script in self.scripts:
            named = re.search(r"^class_name\s+(\w+)", self.text(script), re.MULTILINE)
            if named:
                homes[named[1]] = script
        return homes

    def lineage(self, script: str) -> Iterator[str]:
        """[script], then the script it extends, named by its class or its file, and on up while
        they are scripts of the tree."""
        seen: set[str] = set()
        while script not in seen and self.has(script):
            seen.add(script)
            yield script
            extends = re.search(r"^extends\s+(\S+)", self.text(script), re.MULTILINE)
            if not extends:
                return
            parent = extends[1].strip('"')
            script = self._class_homes.get(parent, parent.removeprefix("res://"))


def listed(root: Path, *options: str) -> list[str]:
    """The files git lists under [root] with [options]."""
    code, output = shell.git(root, "ls-files", *options)
    if code != 0:
        raise shell.StepFailed(f"git ls-files failed (exit {code})\n{shell.tail(output)}")
    return [line for line in output.splitlines() if line]


def gd_comment(line: str) -> str:
    """The comment on one GDScript line, from its # to the end, or "" if it has none."""
    if "#" not in line:
        return ""
    quote = ""
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                i += 1
            elif c == quote:
                quote = ""
        elif c in "\"'":
            quote = c
        elif c == "#":
            return line[i:]
        i += 1
    return ""


def without_strings(code: str) -> str:
    """[code] with every string literal emptied."""
    return re.sub(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'', '""', code)


def words_in(code: str) -> str:
    """What the strings of [code] say to a player, line for line. A StringName, a node path, a path
    or a key ("stage/3") is not read by one, nor is the line that gives a thing its name or tells an
    error."""
    said: list[str] = []
    for line in code.splitlines():
        literals = re.findall(r'([&^]?)"((?:\\.|[^"\\])*)"', line)
        unread = "name = " in line or "push_error" in line
        kept = (text for prefix, text in literals if not prefix and (" " in text or "/" not in text))
        said.append("" if unread else " | ".join(kept))
    return "\n".join(said)


def comments(path: str, text: str) -> list[tuple[int, str]]:
    """The comments in a script as (first line, words): a run of whole-line comments joined into
    one, so a reference wrapped over two lines is read whole, and a comment after code alone.

    Raises tokenize.TokenError or SyntaxError on Python that does not tokenize.
    """
    each = py_comments(text) if path.endswith(".py") else gd_comments(text)
    found: list[tuple[int, str]] = []
    run_ends = -1
    for number, comment, whole in each:
        words = comment.lstrip("#").strip()
        if whole and number == run_ends + 1:
            start, before = found.pop()
            found.append((start, f"{before} {words}"))
        else:
            found.append((number, words))
        run_ends = number if whole else -1
    return found


def gd_comments(text: str) -> list[tuple[int, str, bool]]:
    """Each comment in GDScript as (line, text, whether it stands on a line of its own)."""
    each = ((number, line, gd_comment(line)) for number, line in enumerate(text.splitlines(), 1))
    return [(number, said, line.lstrip().startswith("#")) for number, line, said in each if said]


def py_comments(text: str) -> list[tuple[int, str, bool]]:
    """Each comment in Python source, as gd_comments gives them."""
    tokens = tokenize.generate_tokens(io.StringIO(text).readline)
    return [
        (token.start[0], token.string, token.line.lstrip().startswith("#"))
        for token in tokens
        if token.type == tokenize.COMMENT
    ]
