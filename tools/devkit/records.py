"""`record`: the numbers the tests took from the game, taken again.

ColonyTest.assert_as_recorded holds the game to them (tests/support/recorded.gd): a file of FOLDER
for each script that asks it, which the script writes itself when WRITING is set.
"""

from __future__ import annotations

import argparse
import json
import os
import re
from pathlib import Path

from . import gut, shell
from .tree import Tree

FOLDER = "tests/recorded/"
WRITING = "COLONY_RECORD"
ASKS = re.compile(r"\bassert_as_recorded\(")
# Windows and Linux print a number exactly half way (0.125 to two places) differently.
DECIMAL = re.compile(r"%[+-]?\d*\.\d+f")


def record_of(script: str) -> str:
    """The file of what is on record for the test at [script]."""
    return f"{FOLDER}{Path(script).stem}.json"


def scripts_of(tree: Tree) -> list[str]:
    """The test scripts of [tree] that hold the game to what is on record."""
    tests = (s for s in tree.scripts_under(f"{gut.FOLDER}/") if Path(s).name.startswith(gut.PREFIX))
    return [script for script in tests if ASKS.search(tree.code(script))]


def problems(tree: Tree) -> list[str]:
    """Each script of [tree] that asks for a record it has not or prints a decimal as the machine it
    runs on does, and each record none asks for."""
    asked = {record_of(script): script for script in scripts_of(tree)}
    kept = [path for path in tree.files if path.startswith(FOLDER)]
    return (
        [
            f"{script}: nothing is on record for it; `python tools/dev.py record"
            f" --only={Path(script).stem}` writes {record}"
            for record, script in asked.items()
            if record not in kept
        ]
        + [
            f"{script}:{number}: a decimal goes on record through Recorded.decimal(value, places):"
            f" {found[0]} rounds a half one way on Windows and another on Linux"
            for script in asked.values()
            for number, line in enumerate(tree.code(script).splitlines(), 1)
            for found in DECIMAL.finditer(line)
        ]
        + [f"{path}: no test asks for this record; delete it" for path in kept if path not in asked]
    )


def take(scripts: list[str], root: Path = shell.ROOT) -> list[str]:
    """Run [scripts] so that each writes what it finds over what was on record for it; return a
    line for each that says what moved. One that got to write nothing keeps what it had."""
    files = {script: root / record_of(script) for script in scripts}
    before = {s: file.read_text(encoding="utf-8") for s, file in files.items() if file.exists()}
    for script in before:
        # So that nothing stays that no test asks for any more.
        files[script].unlink()
    os.environ[WRITING] = "1"
    try:
        gut.run(scripts=scripts)
    finally:
        del os.environ[WRITING]
        for script, text in before.items():
            if not files[script].exists():
                files[script].write_text(text, encoding="utf-8", newline="\n")
    return [
        told(script, before.get(script, "{}"), file.read_text(encoding="utf-8"))
        for script, file in files.items()
    ]


def told(script: str, before: str, after: str) -> str:
    """What is on record for [script] now against what was."""
    was, now = json.loads(before), json.loads(after)
    changes = {
        "moved": [name for name in now if name in was and now[name] != was[name]],
        "new": [name for name in now if name not in was],
        "gone": [name for name in was if name not in now],
    }
    said = [f"{change}: {', '.join(names)}" for change, names in changes.items() if names]
    return f"{Path(script).stem}: {'; '.join(said) or 'as recorded'} ({len(now)} on record)"


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `record` command."""
    record = commands.add_parser(
        "record",
        help="for a change meant to move them: take the numbers the tests hold the game to again"
        f" ({FOLDER}) and say which moved",
    )
    record.add_argument("--only", metavar="NAME", help="only the scripts whose name contains this")
    record.set_defaults(handler=command)


def command(args: argparse.Namespace) -> None:
    every = scripts_of(Tree.at(shell.ROOT))
    asked = [script for script in every if (args.only or "") in Path(script).name]
    if not asked:
        raise shell.StepFailed(f"--only={args.only} matches no script that holds a record")
    print("\n".join(take(asked)))
