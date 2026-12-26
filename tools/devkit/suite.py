"""What the GUT test scripts are held to: files cleaned up, one base, no helper copied about."""

from __future__ import annotations

import collections
import json
import re
from pathlib import Path

from .tree import Tree

TESTS = "tests/"
# The shared test base, the one test script that may name a user:// path, and its class.
BASE = "tests/colony_test.gd"
BASE_CLASS = "ColonyTest"
# The folders of the tests themselves, and that of what several of them share.
TEST_FOLDERS = ("tests/unit/", "tests/acceptance/")
FIXTURES = "tests/support/"

# A helper defined in more test scripts than this belongs in a fixture or the base.
MOST_COPIES = 2
# The helper names allowed in more test scripts than that: {name: {"reason", "scripts"}}.
LOCAL_HELPERS = "tools/local_test_helpers.json"
# Functions every test script may define: GUT's hooks.
HOOKS = ("before_all", "after_all", "before_each", "after_each")
# The functions of a node that the engine calls.
BUILT_IN = ("_init", "_ready", "_enter_tree", "_exit_tree", "_process", "_draw", "_input")


def own_path_problems(tree: Tree) -> list[str]:
    """Each line of a test script that names a user:// path of its own, but in an assertion about
    a game class's DEFAULT_PATH: ColonyTest.save_path hands them out and deletes them."""
    found: list[str] = []
    for script in tree.scripts_under(TESTS):
        if script == BASE or "user://" not in tree.text(script):
            continue
        for number, line in enumerate(tree.text(script).splitlines(), 1):
            literals = re.findall(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', line)
            if not any("user://" in literal for literal in literals):
                continue
            if re.match(r"\s*assert_\w+\(", line) and "DEFAULT_PATH" in line:
                continue
            found.append(
                f"{script}:{number}: a user:// path of its own; take one from"
                f" {BASE_CLASS}.save_path(), which deletes it"
            )
    return found


def clean_up_problems(tree: Tree) -> list[str]:
    """Each test script that mentions user:// and cleans up in no after_all, its own or a base's
    (a Main freed by GUT saves again after after_each)."""
    after_all = re.compile(r"^func after_all\(", re.MULTILINE)
    return [
        f"{script}: mentions user:// but neither it nor a base it extends defines after_all"
        for script in tree.scripts_under(TESTS)
        if "user://" in tree.text(script)
        and not any(after_all.search(tree.text(each)) for each in tree.lineage(script))
    ]


def reaches_base(tree: Tree, script: str) -> bool:
    """Whether [script] extends the base, itself or through its bases."""
    extends = re.compile(rf"^extends\s+{BASE_CLASS}\b", re.MULTILINE)
    return any(each == BASE or extends.search(tree.text(each)) for each in tree.lineage(script))


def base_problems(tree: Tree) -> list[str]:
    """Each script of TEST_FOLDERS that is no test, or does not reach the base."""
    found: list[str] = []
    for script in tree.scripts_under(*TEST_FOLDERS):
        if not Path(script).name.startswith("test_"):
            found.append(f"{script}: is no test; what several tests share goes under {FIXTURES}")
        elif not reaches_base(tree, script):
            extends = re.search(r"^extends", tree.text(script), re.MULTILINE)
            line = tree.text(script).count("\n", 0, extends.start()) + 1 if extends else 1
            found.append(
                f"{script}:{line}: does not extend {BASE_CLASS}; extend it, or a fixture under"
                f" {FIXTURES}"
            )
    return found


def functions_of(tree: Tree, script: str) -> list[str]:
    """The names of the functions [script] itself defines."""
    return re.findall(r"^(?:static\s+)?func\s+(\w+)", tree.text(script), re.MULTILINE)


def helper_problems(tree: Tree) -> list[str]:
    """Each helper defined in more than MOST_COPIES test scripts, unless LOCAL_HELPERS lists its
    name with every script that defines it: a script the entry does not name is a copy like any
    other. GUT's hooks and test_ functions are every script's own, one that a script's own base
    defines is that one, overridden, and a class that is no test's base hands none of its own on."""
    defined: dict[str, set[str]] = {}
    for script in tree.scripts_under(TESTS):
        if not reaches_base(tree, script):
            continue
        bases = list(tree.lineage(script))[1:]
        inherited = {name for base in bases for name in functions_of(tree, base)}
        for name in functions_of(tree, script):
            if name not in inherited and name not in HOOKS and not name.startswith("test_"):
                defined.setdefault(name, set()).add(script)
    allowed: dict[str, dict] = json.loads(tree.text(LOCAL_HELPERS)) if tree.has(LOCAL_HELPERS) else {}
    found: list[str] = []
    for name, scripts in sorted(defined.items()):
        if len(scripts) <= MOST_COPIES:
            continue
        if name not in allowed:
            found.append(
                f"{name} is defined in {len(scripts)} test scripts ({', '.join(sorted(scripts))});"
                f" share it from a fixture under {FIXTURES} or {BASE_CLASS}, or list it with its"
                f" reason and scripts in {LOCAL_HELPERS}"
            )
            continue
        unlisted = sorted(scripts - set(allowed[name]["scripts"]))
        if unlisted:
            found.append(
                f"{name} is also defined in {', '.join(unlisted)}, which {LOCAL_HELPERS} does not"
                " list for it; share it, or add the script to its entry if it is another helper"
                " again"
            )
    return found


def unused_problems(tree: Tree) -> list[str]:
    """Each member of a test script that nothing uses, left behind when the last test that did
    went. A test's own is named by the test or, where it overrides one, by a base of it; a
    fixture's or a base's by any script of the tests and the tools."""
    word = re.compile(r"[A-Za-z_]\w*")
    named = {
        script: collections.Counter(word.findall(tree.code(script)))
        for script in tree.scripts_under(TESTS, "tools/")
    }
    everywhere = sum(named.values(), collections.Counter())
    member = re.compile(r"^(?:static\s+)?(func|const|var|class|enum|signal)\s+(\w+)", re.MULTILINE)
    found: list[str] = []
    for script in tree.scripts_under(TESTS):
        is_test = Path(script).name.startswith("test_")
        bases = [named[base] for base in list(tree.lineage(script))[1:] if base in named]
        code = tree.code(script)
        for match in member.finditer(code):
            kind, name = match.groups()
            if name.startswith("test_") or name in HOOKS or name in BUILT_IN:
                continue
            used = sum(bases, named[script])[name] if is_test else everywhere[name]
            if used < 2:
                line = code.count("\n", 0, match.start()) + 1
                found.append(f"{script}:{line}: nothing uses {kind} {name}; delete it")
    return found


def allowed_helper_problems(tree: Tree) -> list[str]:
    """Each entry of LOCAL_HELPERS that allows more than there is: a name few scripts define, or a
    script that does not define it."""
    if not tree.has(LOCAL_HELPERS):
        return []
    found: list[str] = []
    for name, entry in json.loads(tree.text(LOCAL_HELPERS)).items():
        defines = re.compile(rf"^(?:static\s+)?func\s+{re.escape(name)}\(", re.MULTILINE)
        gone = [
            script
            for script in entry["scripts"]
            if not tree.has(script) or not defines.search(tree.text(script))
        ]
        if gone:
            found.append(f"{LOCAL_HELPERS}: {name} is not defined in {', '.join(gone)}; take it off")
        elif len(entry["scripts"]) <= MOST_COPIES or not entry["reason"].strip():
            found.append(
                f"{LOCAL_HELPERS}: {name} needs a reason and more than {MOST_COPIES} scripts, or"
                " no entry"
            )
    return found
