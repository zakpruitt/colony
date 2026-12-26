"""What comments and commit messages may not say: a comment states a contract or a why, and the
history is git's; a commit names nobody but its author."""

from __future__ import annotations

import re
import tokenize
from pathlib import Path

from . import shell
from .tree import Tree, comments

# Comment text that names a spec or a requirement, or tells history.
HISTORY = r"(?i:\bspecs? \d|\bsince spec|\bthe old\b|\bas it was\b|\bas it did before\b)|\bR\d+\b"
# game/ is held to more: a comment pointing at "the spec" tells a reader no more than its number.
GAME_HISTORY = HISTORY + r"|(?i:\bspecs?\b)"

# The scripts held to it. A test names the requirement it proves, but for the base and the
# fixtures every test stands on.
HELD = ("sim/", "game/", "tools/", "tests/colony_test.gd", "tests/support/")
NOT_HELD = ("tools/tests/",)

# A commit carries none of these: Zak's rule in CLAUDE.md.
ATTRIBUTION = (
    (r"(?im)^\s*co-authored-by:", "a Co-Authored-By line"),
    (r"(?m)^\W*Generated with\b", 'a "Generated with" line'),
    (r"claude\.ai/code/session", "a session link"),
)


def comment_problems(tree: Tree) -> list[str]:
    """Every comment of [tree] that names a spec or requirement or tells history."""
    found: list[str] = []
    for path in tree.files:
        held = path.startswith(HELD) and not path.startswith(NOT_HELD)
        if not held or not path.endswith((".gd", ".py")):
            continue
        history = re.compile(GAME_HISTORY if path.startswith("game/") else HISTORY)
        try:
            said = comments(path, tree.text(path))
        except (tokenize.TokenError, SyntaxError) as failure:
            found.append(f"{path}: its comments cannot be read, as it does not tokenize: {failure}")
            continue
        found += [
            f"{path}:{line}: a comment that names a spec or tells history: {words}"
            for line, words in said
            if history.search(words)
        ]
    return found


def commit_range(root: Path) -> list[str]:
    """The commits on this branch as `git log` arguments: origin/dev..HEAD, or HEAD alone with no
    origin/dev to compare with (a shallow checkout), or none in a repository with no commit.
    """
    if shell.git(root, "rev-parse", "--verify", "-q", "HEAD")[0] != 0:
        return []
    if shell.git(root, "rev-parse", "--verify", "-q", "origin/dev")[0] != 0:
        return ["-1", "HEAD"]
    return ["origin/dev..HEAD"]


def commit_problems(root: Path) -> list[str]:
    """Each commit in commit_range whose message carries an attribution line or a session link."""
    commits = commit_range(root)
    if not commits:
        return []
    code, output = shell.git(root, "log", "--format=%h %s%x00%B%x1e", *commits)
    if code != 0:
        raise shell.StepFailed(f"git log failed (exit {code})\n{shell.tail(output)}")
    entries = (entry.strip("\n").split("\x00", 1) for entry in output.split("\x1e") if "\x00" in entry)
    return [
        f"commit {name}: {what}; reword it out (CLAUDE.md, Commits)"
        for name, message in entries
        for pattern, what in ATTRIBUTION
        if re.search(pattern, message)
    ]
