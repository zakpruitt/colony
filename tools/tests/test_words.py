"""devkit/words.py: no history in a comment, and no attribution in a commit."""

from __future__ import annotations

import unittest

from devkit import words
from devkit.tree import Tree
from tests.support import TempRepo

ATTRIBUTED = (
    "Co-Authored-By: Someone <someone@example.com>",
    "\N{ROBOT FACE} Generated with [a tool](https://example.com)",
    "https://claude.ai/code/session_0123",
)


class Comments(unittest.TestCase):
    def test_one_that_tells_history_is_named(self) -> None:
        told = {
            "sim/said.gd": "extends Node\n\nvar a: int = 1  # as spec 12 says\n",
            "game/wrapped.gd": "extends Node\n## Held to what the spec\n## asks for.\n",
            "tools/history.py": "X = 1\n# since the old way\n",
            "tools/several.py": "X = 1\n# specs 12 and 13\n",
            "tests/colony_test.gd": "extends GutTest\n# R14: a rule\n",
            "tests/support/a_fixture.gd": "extends ColonyTest\n# The bar, as it was.\n",
        }
        problems = words.comment_problems(Tree(told))
        where = [problem.split(": ")[0] for problem in problems]
        self.assertEqual(
            where,
            [
                "game/wrapped.gd:2",
                "sim/said.gd:3",
                "tests/colony_test.gd:2",
                "tests/support/a_fixture.gd:2",
                "tools/history.py:2",
                "tools/several.py:2",
            ],
        )

    def test_the_rest_may_say_it(self) -> None:
        free = {
            "sim/clean.gd": 'extends Node\n## The events since the last call.\nvar a: String = "# spec 12"\n',
            "sim/pointed.gd": "extends Node\n## What the spec asks for: game/ alone is held to this.\n",
            "tools/clean.py": '"""A tool."""\n\n# Spaces, not tabs.\nX = "# spec 9"\n',
            # A test names the requirement it proves.
            "tools/tests/test_made_up.py": "# Spec 12 R3\n",
            "tests/unit/test_made_up.gd": "extends ColonyTest\n# Spec 12 R3\n",
        }
        self.assertEqual(words.comment_problems(Tree(free)), [])

    def test_a_script_that_does_not_tokenize_is_named(self) -> None:
        problems = words.comment_problems(Tree({"tools/broken.py": 'X = """never closed\n# spec 12\n'}))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("tools/broken.py", problems[0])
        self.assertIn("tokenize", problems[0])


class Commits(TempRepo):
    def test_an_attribution_line_is_named(self) -> None:
        self.assertEqual(words.commit_problems(self.root), [], "no commit, no problem")
        self.commit("feat: a clean change\n\nWhy it was made.")
        self.assertEqual(words.commit_problems(self.root), [], "HEAD alone, clean")
        self.git("update-ref", "refs/remotes/origin/dev", "HEAD")
        for line in ATTRIBUTED:
            with self.subTest(line=line):
                commit = self.commit(f"feat: a change\n\nWhy.\n\n{line}")
                self.commit("fix: a later clean change")
                problems = words.commit_problems(self.root)
                self.assertEqual(len(problems), 1, problems)
                self.assertIn(commit, problems[0])
                # Once on dev, it is no longer this branch's to answer for.
                self.git("update-ref", "refs/remotes/origin/dev", "HEAD")
                self.assertEqual(words.commit_problems(self.root), [])

    def test_with_no_dev_to_compare_with_the_last_one_is_read(self) -> None:
        self.commit(f"feat: first\n\n{ATTRIBUTED[0]}")
        commit = self.commit(f"feat: last\n\n{ATTRIBUTED[0]}")
        problems = words.commit_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(commit, problems[0])
