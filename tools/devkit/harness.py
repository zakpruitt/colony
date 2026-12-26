"""The `harness` step: the written rules that a script can check, on the whole tree at once."""

from __future__ import annotations

import re
from pathlib import Path
from typing import Callable

from . import caps, records, rules, shell, suite, words
from .tree import Tree

MONSTER_DATA = "data/monsters/"
ARCHITECTURE = "docs/architecture.md"


def uid_problems(tree: Tree) -> list[str]:
    """Each script git tracks whose .uid it does not."""
    return [
        f"{script}: no {Path(script).name}.uid beside it; commit the one Godot made"
        for script in tree.scripts
        if script in tree.tracked and f"{script}.uid" not in tree.tracked
    ]


def monster_problems(tree: Tree) -> list[str]:
    """Each monster under MONSTER_DATA with no script of its own to move it."""
    found: list[str] = []
    for path in tree.files:
        if not path.startswith(MONSTER_DATA) or not path.endswith(".tres"):
            continue
        named = re.search(r'^id = &"([^"]+)"', tree.text(path), re.MULTILINE)
        monster = named[1] if named else Path(path).stem
        script = f"{rules.MONSTERS}{monster}_moves.gd"
        if not tree.has(script):
            found.append(f"{path}: monster {monster} has no script: write {script}")
    return found


def doc_problems(tree: Tree) -> list[str]:
    """Each constant of a class of sim/ that ARCHITECTURE names and a reader cannot look up: a
    private one, or one that is not there."""
    if not tree.has(ARCHITECTURE):
        return []
    constants: dict[str, set[str]] = {}
    for script in tree.scripts_under("sim/"):
        text = tree.text(script)
        named = re.search(r"^class_name\s+(\w+)", text, re.MULTILINE)
        if named:
            constants[named[1]] = set(re.findall(r"^const (\w+)", text, re.MULTILINE))
    found: list[str] = []
    for number, line in enumerate(tree.text(ARCHITECTURE).splitlines(), 1):
        for whose, constant in re.findall(r"\b([A-Z]\w*)\.(_?[A-Z][A-Z0-9_]*)\b", line):
            if whose in constants and (constant[0] == "_" or constant not in constants[whose]):
                found.append(
                    f"{ARCHITECTURE}:{number}: names {whose}.{constant}, which is private or not"
                    " there; name one a reader can look up"
                )
    return found


def home_problems(tree: Tree) -> list[str]:
    """Each home a rule names that is not there, and each helper that is not in its home: the rule
    would then point nobody to it."""
    homes = {home for rule in rules.RULES.values() for home in rule.homes}
    found = [
        f"{home}: a home named in tools/devkit/rules.py and not there; name where it went"
        for home in sorted(homes)
        if not tree.has(home)
    ]
    for script, names in rules.DRAWER_HELPERS.items():
        home = rules.DRAWERS + script
        text = tree.text(home) if tree.has(home) else ""
        declared = set(re.findall(rules.declares(names), text, re.MULTILINE))
        found += [
            f"{home}: declares no {name}, whose home it is in tools/devkit/rules.py; name where"
            " it went"
            for name in names
            if text and name not in declared
        ]
    return found


# Every check of the step: what each finds wrong in a tree, a line for each problem.
CHECKS: tuple[Callable[[Tree], list[str]], ...] = (
    uid_problems,
    suite.own_path_problems,
    suite.clean_up_problems,
    suite.base_problems,
    suite.helper_problems,
    suite.allowed_helper_problems,
    suite.unused_problems,
    records.problems,
    monster_problems,
    rules.text_problems,
    home_problems,
    doc_problems,
    words.comment_problems,
    caps.problems,
)


def step(root: Path = shell.ROOT) -> str:
    """Every one of CHECKS on the tree at [root], and its branch's commit messages."""
    commits = " ".join(words.commit_range(root)).replace("-1 HEAD", "HEAD alone (no origin/dev)")
    print(f"[harness] commits read for attribution lines: {commits or 'none'}")
    tree = Tree.at(root)
    found = [problem for check in CHECKS for problem in check(tree)]
    found += words.commit_problems(root)
    if found:
        raise shell.StepFailed("\n".join(found))
    near = caps.warnings(tree)
    for warning in near:
        print(f"[harness] near a cap: {warning}")
    return (
        f"{len(tree.scripts)} scripts: {len(rules.RULES)} text rules and {len(caps.CAPS)} caps"
        f" hold, comments and commits are clean, {len(near)} near a lint cap"
    )


def step_boundary() -> str:
    """The rules that keep the simulation apart from the engine."""
    tree = Tree.at(shell.ROOT)
    found = rules.problems(tree, rules.SIM_RULES)
    if found:
        raise shell.StepFailed("\n".join(found))
    return f"{len(tree.scripts_under('sim/'))} sim scripts"
